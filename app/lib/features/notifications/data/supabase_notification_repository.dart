import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;
import 'package:wts/core/supabase/failure.dart';
import 'package:wts/core/utils/format.dart';
import 'package:wts/features/notifications/domain/app_notification.dart';

/// Notifikasi online. Membaca tabel `notifications` (RLS: hanya milik sendiri)
/// dan menandai dibaca lewat kolom `is_read` (satu-satunya kolom yang boleh
/// diubah klien). Notifikasi dibuat oleh server (fungsi `notify` / pemicu),
/// bukan oleh aplikasi.
///
/// Pembaruan: realtime pada tabel `notifications` + cek ulang tiap 30 detik
/// sebagai cadangan kalau realtime putus.
class SupabaseNotificationRepository implements NotificationRepository {
  SupabaseNotificationRepository(this._client, {required String meId})
    : _me = meId;

  final sb.SupabaseClient _client;
  final String _me;

  static const _cols = 'id, user_id, type, payload, is_read, created_at';
  static const _window = Duration(days: 30);
  static const _limit = 100;
  static const _pollEvery = Duration(seconds: 30);

  final StreamController<void> _tick = StreamController<void>.broadcast();

  void _poke() {
    if (!_tick.isClosed) _tick.add(null);
  }

  Future<List<AppNotification>> _load() async {
    if (_me.isEmpty) return const [];
    final since = DateTime.now().subtract(_window).toUtc().toIso8601String();
    final rows = await _client
        .from('notifications')
        .select(_cols)
        .gte('created_at', since)
        .order('created_at', ascending: false)
        .limit(_limit);
    final list = <AppNotification>[];
    for (final r in List<Map<String, dynamic>>.from(rows as List)) {
      final n = notificationFromRow(r);
      if (n != null) list.add(n);
    }
    return list;
  }

  @override
  Stream<List<AppNotification>> watch() {
    late StreamController<List<AppNotification>> out;
    StreamSubscription<void>? sub;
    Timer? timer;
    sb.RealtimeChannel? channel;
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
          final v = await _load();
          if (!out.isClosed) out.add(v);
        } while (again && !out.isClosed);
      } catch (e, s) {
        if (kDebugMode) debugPrint('[WTS] notif stream error: $e\n$s');
        if (!out.isClosed) {
          out.addError(e is Failure ? e : mapError(e), s);
        }
      } finally {
        busy = false;
      }
    }

    out = StreamController<List<AppNotification>>(
      onListen: () {
        sub = _tick.stream.listen((_) => run());
        timer = Timer.periodic(_pollEvery, (_) => _poke());
        if (_me.isNotEmpty) {
          try {
            channel = _client
                .channel('notif-$_me')
                .onPostgresChanges(
                  event: sb.PostgresChangeEvent.all,
                  schema: 'public',
                  table: 'notifications',
                  callback: (_) => _poke(),
                )
                .subscribe();
          } catch (_) {
            // Realtime gagal: cek ulang berkala tetap jalan.
          }
        }
        run();
      },
      onCancel: () async {
        await sub?.cancel();
        timer?.cancel();
        final ch = channel;
        channel = null;
        if (ch != null) {
          unawaited(_client.removeChannel(ch).catchError((_) => 'error'));
        }
      },
    );
    return out.stream;
  }

  Future<void> _guard(Future<void> Function() body) async {
    try {
      await body();
    } on Failure {
      rethrow;
    } catch (e) {
      throw mapError(e);
    }
  }

  @override
  Future<void> markRead(String id) => _guard(() async {
    await _client.from('notifications').update({'is_read': true}).eq('id', id);
    _poke();
  });

  @override
  Future<void> markAllRead() => _guard(() async {
    if (_me.isEmpty) return;
    await _client
        .from('notifications')
        .update({'is_read': true})
        .eq('user_id', _me)
        .eq('is_read', false);
    _poke();
  });

  @override
  Future<Map<String, bool>> loadPrefs() async {
    try {
      return await _readPrefs();
    } on Failure {
      rethrow;
    } catch (e) {
      throw mapError(e);
    }
  }

  Future<Map<String, bool>> _readPrefs() async {
    if (_me.isEmpty) return {};
    final row = await _client
        .from('profiles')
        .select('notif_prefs')
        .eq('id', _me)
        .maybeSingle();
    final raw = row?['notif_prefs'];
    if (raw is! Map) return {};
    return {
      for (final e in raw.entries)
        if (e.value is bool) '${e.key}': e.value as bool,
    };
  }

  @override
  Future<void> savePrefs(Map<String, bool> prefs) => _guard(() async {
    if (_me.isEmpty) return;
    // Gabung dengan isi lama supaya kunci lain tidak hilang.
    final merged = {...await _readPrefs(), ...prefs};
    await _client.from('profiles').update({'notif_prefs': merged}).eq('id', _me);
  });

  /// Notifikasi online tidak punya tombol aksi yang menunggu keputusan
  /// (tombol "Lihat" hanya membuka tujuan), jadi cukup ditandai dibaca.
  @override
  Future<void> resolve(String id) => markRead(id);
}

/// Mengubah satu baris tabel `notifications` menjadi [AppNotification].
/// Pemberitahuan moderasi untuk pemilik konten memakai kategori umum (tab
/// Moderasi hanya untuk admin). Tipe yang tidak dikenal tetap ditampilkan sebagai notifikasi umum.
/// Mengembalikan null kalau baris rusak (tanpa id/waktu).
AppNotification? notificationFromRow(Map<String, dynamic> r) {
  final id = r['id'];
  final at = DateTime.tryParse('${r['created_at']}');
  if (id == null || at == null) return null;
  final type = '${r['type']}';
  final raw = r['payload'];
  final p = raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
  final chat = p['chat_id'] == null ? null : '${p['chat_id']}';
  final chatRoute = chat == null ? null : '/chat/market/$chat';

  AppNotification make({
    required NotifType t,
    required NotifCategory c,
    required String title,
    String body = '',
    String? route,
    String? tag,
    List<NotifAction> actions = const [],
  }) => AppNotification(
    id: '$id',
    type: t,
    category: c,
    title: title,
    body: body,
    createdAt: at.toLocal(),
    route: route,
    isRead: r['is_read'] == true,
    tag: tag,
    actions: actions,
    recipientId: r['user_id'] == null ? null : '${r['user_id']}',
  );

  final postId = p['post_id'] == null ? null : '${p['post_id']}';
  final productId = p['product_id'] == null ? null : '${p['product_id']}';

  switch (type) {
    case 'comment':
      return make(
        t: NotifType.comment,
        c: NotifCategory.mention,
        title: 'Komentar baru di postinganmu',
        route: postId == null ? null : '/home/post/$postId',
      );
    case 'reply':
      return make(
        t: NotifType.comment,
        c: NotifCategory.mention,
        title: 'Seseorang membalas komentarmu',
        route: postId == null ? null : '/home/post/$postId',
      );
    case 'message':
      final kind = p['chat_type'] == 'dm' ? 'dm' : 'market';
      return make(
        t: NotifType.message,
        c: kind == 'dm' ? NotifCategory.general : NotifCategory.market,
        title: 'Pesan baru',
        body: kind == 'dm' ? 'Ada pesan baru di chat.' : 'Ada pesan baru di chat jual-beli.',
        route: chat == null ? null : '/chat/$kind/$chat',
      );
    case 'market_new_chat':
      return make(
        t: NotifType.message,
        c: NotifCategory.market,
        title: 'Ada yang tertarik dengan barangmu',
        body: 'Seorang pembeli membuka chat untuk barangmu.',
        route: chatRoute,
      );
    case 'market_offer':
      final price = p['price'];
      return make(
        t: NotifType.offer,
        c: NotifCategory.market,
        title: 'Tawaran harga baru',
        body: price is num ? 'Penawaran ${formatRp(price)}' : 'Ada penawaran harga baru.',
        route: chatRoute,
        tag: 'Perlu tindakan',
        actions: const [NotifAction.view],
      );
    case 'market_offer_rejected':
      return make(
        t: NotifType.status,
        c: NotifCategory.market,
        title: 'Tawaranmu ditolak',
        route: chatRoute,
      );
    case 'market_agreed':
      final price = p['price'];
      return make(
        t: NotifType.status,
        c: NotifCategory.market,
        title: 'Sepakat!',
        body: price is num ? 'Harga disepakati ${formatRp(price)}. Atur jadwal COD-nya.' : 'Harga disepakati.',
        route: chatRoute,
      );
    case 'market_progress':
      final arrived = p['step'] == 'arrived';
      return make(
        t: NotifType.status,
        c: NotifCategory.market,
        title: arrived ? 'Lawan transaksi sudah sampai' : 'Lawan transaksi sudah berangkat',
        route: chatRoute,
      );
    case 'market_meetup':
      final when = DateTime.tryParse('${p['meet_at']}')?.toLocal();
      return make(
        t: NotifType.status,
        c: NotifCategory.market,
        title: 'Jadwal COD diperbarui',
        body: when == null ? '' : '${Fmt.date(when)} ${clock(when)}',
        route: chatRoute,
      );
    case 'market_sold':
      return make(
        t: NotifType.status,
        c: NotifCategory.market,
        title: 'Transaksi selesai',
        body: 'Barang ditandai terjual. Jangan lupa beri penilaian.',
        route: chatRoute,
      );
    case 'product_sold':
      return make(
        t: NotifType.status,
        c: NotifCategory.market,
        title: 'Barang sudah terjual',
        body: 'Barang yang kamu tanyakan sudah dibeli orang lain.',
        route: chatRoute ?? (productId == null ? null : '/market/product/$productId'),
      );
    case 'market_cancelled':
      return make(
        t: NotifType.status,
        c: NotifCategory.market,
        title: 'Transaksi dibatalkan',
        route: chatRoute,
      );
    case 'post_expiring':
      return make(
        t: NotifType.reminder,
        c: NotifCategory.general,
        title: 'Postinganmu segera dihapus',
        body: 'Postingan akan hilang dalam 1 hari.',
        route: postId == null ? null : '/home/post/$postId',
      );
    case 'product_expiring':
      return make(
        t: NotifType.reminder,
        c: NotifCategory.market,
        title: 'Barangmu segera dihapus',
        body: 'Perpanjang kalau masih dijual.',
        route: productId == null ? null : '/market/product/$productId',
      );
    case 'account_inactive_warning':
      return make(
        t: NotifType.system,
        c: NotifCategory.general,
        title: 'Akunmu tidak aktif',
        body: 'Masuk lagi supaya akunmu tidak dihapus.',
      );
    case 'moderation':
      final reason = p['reason'];
      return make(
        t: NotifType.report,
        c: NotifCategory.general,
        title: 'Tindakan moderasi pada kontenmu',
        body: reason == null ? '' : '$reason',
      );
    case 'report_new':
      // Hanya diterima staf (moderator/admin): buka antrean laporan.
      return make(
        t: NotifType.report,
        c: NotifCategory.general,
        title: 'Laporan baru perlu ditinjau',
        body: 'Ada laporan baru di antrean moderasi.',
        route: '/moderation',
      );
    case 'appeal_result':
      final ok = p['accepted'] == true;
      return make(
        t: NotifType.appeal,
        c: NotifCategory.general,
        title: ok ? 'Bandingmu diterima' : 'Bandingmu ditolak',
      );
    default:
      return make(
        t: NotifType.system,
        c: NotifCategory.general,
        title: 'Notifikasi baru',
      );
  }
}
