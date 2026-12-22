import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;
import 'package:wts/core/supabase/failure.dart';
import 'package:wts/features/chat/data/chat_image_upload.dart';
import 'package:wts/features/chat/domain/chat_models.dart';
import 'package:wts/features/chat/domain/dm.dart';
import 'package:wts/shared/models/app_user.dart';

/// DM online. Membaca tabel `conversations` / `messages` (dibatasi RLS: hanya
/// dua peserta) dan menulis lewat RPC (start_dm, accept_dm, ignore_dm,
/// mark_read) atau insert ke `messages` (kebijakan `messages_insert` + trigger
/// memeriksa isi, batas kirim, dan blokir). Data lawan bicara diambil dari
/// view `profiles_public` dan dititipkan ke [AppUserRegistry.remember].
///
/// Pembaruan: realtime pada tabel `messages` + cek ulang berkala (tabel
/// `conversations` tidak ada di realtime, jadi status "diterima" lewat cek
/// berkala). Tidak ada indikator "sedang mengetik" pada versi ini.
class SupabaseDmRepository implements DmRepository {
  SupabaseDmRepository(this._client, {required String meId}) : _me = meId;

  final sb.SupabaseClient _client;
  final String _me;

  static const _retention = Duration(days: 3);
  static const _pollEvery = Duration(seconds: 20);
  static const _msgCols =
      'id, dm_conversation_id, sender_id, type, body, meta, read_at, created_at';
  static const _convCols =
      'id, user_a, user_b, requester_id, status, last_message_at';
  static const _userCols = 'id, username, avatar_path, prodi_name, is_official';

  // ------------------------------------------------------------ pembaruan

  final StreamController<void> _tick = StreamController<void>.broadcast();
  sb.RealtimeChannel? _channel;
  Timer? _timer;
  int _listeners = 0;

  void _poke() {
    if (!_tick.isClosed) _tick.add(null);
  }

  int _rtListeners = 0;

  /// Realtime hanya dipasang saat ruang chat terbuka ([realtime] = true);
  /// daftar chat cukup cek ulang berkala + setelah aksi sendiri (hemat koneksi).
  void _attach({required bool realtime}) {
    _listeners++;
    if (_listeners == 1) {
      _timer = Timer.periodic(_pollEvery, (_) => _poke());
    }
    if (!realtime) return;
    _rtListeners++;
    if (_rtListeners > 1) return;
    try {
      _channel = _client
          .channel('dm-$_me')
          .onPostgresChanges(
            event: sb.PostgresChangeEvent.all,
            schema: 'public',
            table: 'messages',
            callback: (_) => _poke(),
          )
          .subscribe();
    } catch (_) {
      // Realtime gagal: cek ulang berkala tetap jalan.
    }
  }

  void _detach({required bool realtime}) {
    _listeners--;
    if (_listeners <= 0) {
      _timer?.cancel();
      _timer = null;
    }
    if (!realtime) return;
    _rtListeners--;
    if (_rtListeners > 0) return;
    final ch = _channel;
    _channel = null;
    if (ch != null) {
      unawaited(_client.removeChannel(ch).catchError((_) => 'error'));
    }
  }

  /// Stream yang memuat saat ada pendengar, lalu memuat ulang tiap ada
  /// perubahan (realtime / berkala / aksi sendiri).
  Stream<T> _live<T>(Future<T> Function() load, {bool realtime = false}) {
    late StreamController<T> out;
    StreamSubscription<void>? sub;
    var busy = false;
    var again = false;

    Future<void> run() async {
      if (busy) {
        again = true;
        return;
      }
      busy = true;
      try {
        do {
          again = false;
          final v = await load();
          if (!out.isClosed) out.add(v);
        } while (again && !out.isClosed);
      } catch (e, s) {
        if (kDebugMode) debugPrint('[WTS] stream error: $e\n$s');
        if (!out.isClosed) out.addError(_asFailure(e), s);
      } finally {
        busy = false;
      }
    }

    out = StreamController<T>(
      onListen: () {
        _attach(realtime: realtime);
        sub = _tick.stream.listen((_) => run());
        run();
      },
      onCancel: () async {
        await sub?.cancel();
        _detach(realtime: realtime);
      },
    );
    return out.stream;
  }

  Failure _asFailure(Object e) => e is Failure ? e : mapError(e);

  Future<T> _guard<T>(Future<T> Function() body) async {
    try {
      return await body();
    } on Failure {
      rethrow;
    } catch (e) {
      throw mapError(e);
    }
  }

  // ------------------------------------------------------------ memuat

  Future<void> _loadUsers(Iterable<String> ids) async {
    final missing = ids.where((id) => AppUserRegistry.byId(id) == null).toList();
    if (missing.isEmpty) return;
    final rows =
        await _client.from('profiles_public').select(_userCols).inFilter('id', missing);
    for (final r in rows) {
      AppUserRegistry.remember(_userFrom(r));
    }
  }

  AppUser _userFrom(Map<String, dynamic> r) => AppUser(
    id: r['id'] as String,
    name: r['username'] as String,
    username: r['username'] as String,
    major: r['prodi_name'] as String?,
    avatarPath: r['avatar_path'] as String?,
    isOfficial: (r['is_official'] as bool?) ?? false,
  );

  MessageType _typeOf(String? s) {
    for (final t in MessageType.values) {
      if (t.name == s) return t;
    }
    return MessageType.text;
  }

  ChatMessage _messageFrom(Map<String, dynamic> r) {
    final sender = r['sender_id'] as String?;
    final meta = r['meta'];
    return ChatMessage(
      id: r['id'] as String,
      senderId: sender,
      type: _typeOf(r['type'] as String?),
      body: r['body'] as String?,
      meta: meta is Map ? Map<String, Object?>.from(meta) : const {},
      createdAt: DateTime.parse(r['created_at'] as String).toLocal(),
      readByOther: sender == _me && r['read_at'] != null,
    );
  }

  /// Satu percakapan ([onlyId]) atau semuanya. Percakapan dengan orang yang
  /// saya blokir disembunyikan.
  Future<List<DmConversation>> _fetch({String? onlyId}) async {
    final convQuery = _client.from('conversations').select(_convCols);
    final convRows = onlyId == null
        ? await convQuery.order('last_message_at', ascending: false).limit(100)
        : await convQuery.eq('id', onlyId);
    if (convRows.isEmpty) return const [];

    final blockRows =
        await _client.from('blocks').select('blocked_id').eq('blocker_id', _me);
    final blocked = {for (final b in blockRows) b['blocked_id'] as String};

    String otherOf(Map<String, dynamic> c) =>
        (c['user_a'] == _me ? c['user_b'] : c['user_a']) as String;

    final visible = [
      for (final c in convRows)
        if (!blocked.contains(otherOf(c))) c,
    ];
    if (visible.isEmpty) return const [];
    final ids = [for (final c in visible) c['id'] as String];
    await _loadUsers([for (final c in visible) otherOf(c)]);

    final since =
        DateTime.now().toUtc().subtract(_retention).toIso8601String();
    final base = _client
        .from('messages')
        .select(_msgCols)
        .inFilter('dm_conversation_id', ids)
        .gt('created_at', since);
    final msgRows =
        await base.order('created_at', ascending: false).limit(onlyId == null ? 400 : 300);

    final byConv = <String, List<ChatMessage>>{};
    final unread = <String, int>{};
    for (final r in msgRows.reversed) {
      final cid = r['dm_conversation_id'] as String;
      final m = _messageFrom(r);
      (byConv[cid] ??= []).add(m);
      if (m.senderId != null && m.senderId != _me && r['read_at'] == null) {
        unread[cid] = (unread[cid] ?? 0) + 1;
      }
    }

    return [
      for (final c in visible)
        DmConversation(
          id: c['id'] as String,
          otherId: otherOf(c),
          requesterId: c['requester_id'] as String,
          status: c['status'] == 'accepted'
              ? DmStatus.accepted
              : DmStatus.request,
          messages: byConv[c['id']] ?? const [],
          lastMessageAt:
              DateTime.parse(c['last_message_at'] as String).toLocal(),
          unread: unread[c['id']] ?? 0,
        ),
    ];
  }

  @override
  Stream<List<DmConversation>> watchConversations() =>
      _live(() => _fetch());

  @override
  Stream<DmConversation?> watchConversation(String id) => _live(() async {
    final list = await _fetch(onlyId: id);
    return list.isEmpty ? null : list.first;
  }, realtime: true);

  // ------------------------------------------------------------ aksi

  @override
  Future<String> startDm(String userId) => _guard(() async {
    final id = await _client.rpc('start_dm', params: {'p_user': userId});
    _poke();
    return id as String;
  });

  @override
  Future<void> accept(String id) => _guard(() async {
    await _client.rpc('accept_dm', params: {'p_conv': id});
    _poke();
  });

  @override
  Future<void> ignore(String id) => _guard(() async {
    await _client.rpc('ignore_dm', params: {'p_conv': id, 'p_block': false});
    _poke();
  });

  @override
  Future<void> block(String id) => _guard(() async {
    final row = await _client
        .from('conversations')
        .select(_convCols)
        .eq('id', id)
        .maybeSingle();
    if (row == null) {
      throw const Failure('not_found', 'Percakapan tidak ditemukan.');
    }
    final isIncomingRequest =
        row['status'] == 'request' && row['requester_id'] != _me;
    if (isIncomingRequest) {
      // Permintaan masuk: percakapan dihapus sekaligus pengirim diblokir.
      await _client.rpc('ignore_dm', params: {'p_conv': id, 'p_block': true});
    } else {
      final other = (row['user_a'] == _me ? row['user_b'] : row['user_a']) as String;
      try {
        await _client
            .from('blocks')
            .insert({'blocker_id': _me, 'blocked_id': other});
      } on sb.PostgrestException catch (e) {
        if (e.code != '23505') rethrow; // sudah diblokir
      }
    }
    _poke();
  });

  @override
  Future<void> send(
    String id,
    MessageType type, {
    String? body,
    Map<String, Object?> meta = const {},
  }) => _guard(() async {
    if (type == MessageType.offer || type == MessageType.system) {
      throw const Failure(
        'invalid_state',
        'Aksi tidak valid pada status saat ini.',
      );
    }
    var payload = meta;
    String? uploaded;
    if (type == MessageType.image) {
      final up = await ChatImageUpload.upload(
        _client,
        kind: 'dm',
        chatId: id,
        me: _me,
        meta: meta,
      );
      payload = up.meta;
      uploaded = up.path;
    }
    try {
      await _client.from('messages').insert({
        'dm_conversation_id': id,
        'sender_id': _me,
        'type': type.name,
        'body': body,
        'meta': payload,
      });
    } catch (_) {
      if (uploaded != null) await ChatImageUpload.discard(_client, uploaded);
      rethrow;
    }
    _poke();
  });

  @override
  Future<void> deleteMessage(String id, String messageId) => _guard(() async {
    final rows = await _client
        .from('messages')
        .delete()
        .eq('id', messageId)
        .eq('dm_conversation_id', id)
        .select('id');
    if (rows.isEmpty) {
      throw const Failure(
        'forbidden',
        'Pesan hanya bisa dihapus dalam 15 menit oleh pengirim.',
      );
    }
    _poke();
  });

  final Set<String> _marking = {};

  /// Gagal menandai terbaca bukan masalah besar (dicoba lagi saat ruang
  /// dibuka lagi), jadi galatnya tidak dilempar ke UI.
  @override
  Future<void> markRead(String id) async {
    if (!_marking.add(id)) return;
    try {
      await _client.rpc('mark_read', params: {'p_kind': 'dm', 'p_chat': id});
      _poke();
    } catch (_) {
      // abaikan
    } finally {
      _marking.remove(id);
    }
  }

  // ------------------------------------------------------------ pengguna

  @override
  Future<String?> findUserId(String username) => _guard(() async {
    final row = await _client
        .from('profiles_public')
        .select(_userCols)
        .eq('username', username)
        .maybeSingle();
    if (row == null) return null;
    final user = _userFrom(row);
    AppUserRegistry.remember(user);
    return user.id;
  });

  @override
  Future<List<AppUser>> searchUsers(String query) => _guard(() async {
    // Hanya huruf/angka/_/. agar aman dipakai pada pola ilike.
    final q = query.trim().replaceFirst('@', '').replaceAll(RegExp(r'[^A-Za-z0-9_.]'), '');
    var req = _client.from('profiles_public').select(_userCols).neq('id', _me);
    if (q.isNotEmpty) req = req.ilike('username', '%$q%');
    final rows = await req.order('created_at', ascending: false).limit(30);
    final users = [for (final r in rows) _userFrom(r)];
    users.forEach(AppUserRegistry.remember);
    return users;
  });

  @override
  Future<bool> loadDmEnabled() => _guard(() async {
    final row = await _client
        .from('profiles')
        .select('dm_privacy')
        .eq('id', _me)
        .maybeSingle();
    return (row?['dm_privacy'] as String? ?? 'all') != 'none';
  });

  @override
  Future<void> setDmEnabled(bool enabled) => _guard(() async {
    await _client
        .from('profiles')
        .update({'dm_privacy': enabled ? 'all' : 'none'})
        .eq('id', _me);
  });
}
