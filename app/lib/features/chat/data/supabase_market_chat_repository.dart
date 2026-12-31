import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;
import 'package:wts/core/supabase/failure.dart';
import 'package:wts/features/chat/data/chat_image_upload.dart';
import 'package:wts/features/chat/domain/chat_models.dart';
import 'package:wts/features/chat/domain/market_chat.dart';
import 'package:wts/features/chat/domain/market_chat_repository.dart';
import 'package:wts/shared/models/app_user.dart';

/// Chat market (COD) online. Membaca `market_chats`, `messages`, `offers`,
/// `ratings` (dibatasi RLS: hanya pembeli & penjual) dan menulis lewat RPC
/// (open_market_chat, send_offer, respond_offer, set_meetup, set_chat_progress,
/// mark_sold, cancel_market_chat, rate_deal, mark_read). Pesan biasa (teks,
/// tautan, lokasi, kontak) langsung insert ke `messages`; pesan tawaran dan
/// pesan sistem hanya dibuat server.
///
/// Pesan sistem dari server membawa `meta.event`; di sini diterjemahkan ke
/// `meta.kind` / `meta.actor` / `meta.meetAt` yang dibaca UI.
class SupabaseMarketChatRepository implements MarketChatRepository {
  SupabaseMarketChatRepository(
    this._client, {
    required String meId,
    this.onProductChanged,
  }) : _me = meId;

  final sb.SupabaseClient _client;
  final String _me;

  /// Dipanggil setelah aksi yang mengubah status produk (sepakat, terjual,
  /// batal) agar cache Market disegarkan.
  final void Function(String productId)? onProductChanged;

  static const _pollEvery = Duration(seconds: 20);
  static const _chatCols =
      'id, product_id, buyer_id, seller_id, status, agreed_price, sold_at, '
      'cancelled_at, last_activity_at, delete_at, meet_at, meet_place_id';
  static const _msgCols =
      'id, market_chat_id, sender_id, type, body, meta, read_at, created_at';
  static const _offerCols =
      'id, market_chat_id, from_user, price, status, expires_at, created_at, '
      'meet_at, meet_place_id';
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
          .channel('market-chat-$_me')
          .onPostgresChanges(
            event: sb.PostgresChangeEvent.all,
            schema: 'public',
            table: 'messages',
            callback: (_) => _poke(),
          )
          .onPostgresChanges(
            event: sb.PostgresChangeEvent.all,
            schema: 'public',
            table: 'market_chats',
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
        if (!out.isClosed) out.addError(e is Failure ? e : mapError(e), s);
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

  Future<T> _guard<T>(Future<T> Function() body) async {
    try {
      return await body();
    } on Failure {
      rethrow;
    } catch (e) {
      throw mapError(e);
    }
  }

  // ------------------------------------------------------------ titik temu

  Map<int, String>? _placeById;
  Map<String, int>? _placeByName;

  Future<void> _ensurePlaces() async {
    if (_placeById != null) return;
    final rows = await _client.from('meeting_points').select('id, name');
    _placeById = {for (final r in rows) (r['id'] as num).toInt(): r['name'] as String};
    _placeByName = {for (final r in rows) r['name'] as String: (r['id'] as num).toInt()};
  }

  int? _placeId(String? name) => name == null ? null : _placeByName?[name];

  String? _placeName(Object? id) =>
      id == null ? null : _placeById?[(id as num).toInt()];

  // ------------------------------------------------------------ pengguna

  AppUser _userFrom(Map<String, dynamic> r) => AppUser(
    id: r['id'] as String,
    name: r['username'] as String,
    username: r['username'] as String,
    major: r['prodi_name'] as String?,
    avatarPath: r['avatar_path'] as String?,
    isOfficial: (r['is_official'] as bool?) ?? false,
  );

  Future<void> _loadUsers(Iterable<String> ids) async {
    final missing = ids.where((id) => AppUserRegistry.byId(id) == null).toList();
    if (missing.isEmpty) return;
    final rows = await _client
        .from('profiles_public')
        .select(_userCols)
        .inFilter('id', missing);
    for (final r in rows) {
      AppUserRegistry.remember(_userFrom(r));
    }
  }

  // ------------------------------------------------------------ pemetaan

  DateTime _t(Object? v) => DateTime.parse(v as String).toLocal();
  DateTime? _tn(Object? v) => v == null ? null : _t(v);

  MarketChatStatus _statusOf(String? s) {
    switch (s) {
      case 'agreed':
        return MarketChatStatus.agreed;
      case 'on_the_way':
        return MarketChatStatus.onTheWay;
      case 'arrived':
        return MarketChatStatus.arrived;
      case 'sold':
        return MarketChatStatus.sold;
      case 'cancelled':
        return MarketChatStatus.cancelled;
      case 'closed':
        return MarketChatStatus.closed;
      default:
        return MarketChatStatus.negotiating;
    }
  }

  OfferStatus _offerStatusOf(String? s) {
    switch (s) {
      case 'accepted':
        return OfferStatus.accepted;
      case 'rejected':
        return OfferStatus.rejected;
      case 'countered':
        return OfferStatus.countered;
      case 'expired':
        return OfferStatus.expired;
      default:
        return OfferStatus.pending;
    }
  }

  MessageType _typeOf(String? s) {
    for (final t in MessageType.values) {
      if (t.name == s) return t;
    }
    return MessageType.text;
  }

  int? _ms(Object? iso) =>
      iso == null ? null : DateTime.parse(iso as String).millisecondsSinceEpoch;

  /// Terjemahkan meta server -> meta yang dibaca UI.
  Map<String, Object?> _metaFor(MessageType type, Map<String, dynamic> raw) {
    final meta = Map<String, Object?>.from(raw);
    if (type == MessageType.offer) {
      meta['offerId'] = raw['offer_id'];
      return meta;
    }
    if (type != MessageType.system) return meta;
    final event = raw['event'] as String?;
    switch (event) {
      case 'agreed':
        meta['kind'] = 'agreed';
        meta['meetAt'] = _ms(raw['meet_at']);
      case 'departed':
      case 'arrived':
        meta['kind'] = event;
        meta['actor'] = raw['by'];
      case 'sold':
        meta['kind'] = 'sold';
      case 'meetup':
        meta['kind'] = 'rescheduled';
        meta['meetAt'] = _ms(raw['meet_at']);
        meta['place'] = _placeName(raw['place_id']);
      case 'offer_rejected':
        meta['kind'] = 'rejected';
      case 'product_sold':
        meta['kind'] = 'closed';
      default:
        if (event != null) meta['kind'] = event;
    }
    return meta;
  }

  ChatMessage _messageFrom(Map<String, dynamic> r) {
    final sender = r['sender_id'] as String?;
    final type = _typeOf(r['type'] as String?);
    final raw = r['meta'];
    return ChatMessage(
      id: r['id'] as String,
      senderId: sender,
      type: type,
      body: r['body'] as String?,
      meta: _metaFor(type, raw is Map ? Map<String, dynamic>.from(raw) : const {}),
      createdAt: _t(r['created_at']),
      readByOther: sender == _me && r['read_at'] != null,
    );
  }

  Offer _offerFrom(Map<String, dynamic> r) => Offer(
    id: r['id'] as String,
    fromUser: r['from_user'] as String,
    price: (r['price'] as num).toInt(),
    status: _offerStatusOf(r['status'] as String?),
    createdAt: _t(r['created_at']),
    expiresAt: _t(r['expires_at']),
    meetAt: _tn(r['meet_at']),
    place: _placeName(r['meet_place_id']),
  );

  final Map<String, String> _productOfChat = {};

  Future<List<MarketChat>> _fetch({String? onlyId}) async {
    await _ensurePlaces();
    final chatQuery = _client.from('market_chats').select(_chatCols);
    final chatRows = onlyId == null
        ? await chatQuery.order('last_activity_at', ascending: false).limit(100)
        : await chatQuery.eq('id', onlyId);
    if (chatRows.isEmpty) return const [];

    final ids = [for (final c in chatRows) c['id'] as String];
    for (final c in chatRows) {
      _productOfChat[c['id'] as String] = c['product_id'] as String;
    }
    String otherOf(Map<String, dynamic> c) =>
        (c['buyer_id'] == _me ? c['seller_id'] : c['buyer_id']) as String;

    final results = await Future.wait([
      _loadUsers([for (final c in chatRows) otherOf(c)]),
      _client
          .from('messages')
          .select(_msgCols)
          .inFilter('market_chat_id', ids)
          .order('created_at', ascending: false)
          .limit(onlyId == null ? 500 : 400),
      _client
          .from('offers')
          .select(_offerCols)
          .inFilter('market_chat_id', ids)
          .order('created_at', ascending: true),
      _client
          .from('ratings')
          .select('market_chat_id')
          .eq('rater_id', _me)
          .inFilter('market_chat_id', ids),
    ]);
    final msgRows = List<Map<String, dynamic>>.from(results[1] as List);
    final offerRows = List<Map<String, dynamic>>.from(results[2] as List);
    final ratedRows = List<Map<String, dynamic>>.from(results[3] as List);

    final messages = <String, List<ChatMessage>>{};
    final unread = <String, int>{};
    final departed = <String, Map<String, DateTime>>{};
    final arrived = <String, Map<String, DateTime>>{};
    for (final r in msgRows.reversed) {
      final cid = r['market_chat_id'] as String;
      final m = _messageFrom(r);
      (messages[cid] ??= []).add(m);
      if (m.senderId != null && m.senderId != _me && r['read_at'] == null) {
        unread[cid] = (unread[cid] ?? 0) + 1;
      }
      if (m.isSystem) {
        final actor = m.meta['actor'] as String?;
        if (actor != null && m.meta['kind'] == 'departed') {
          (departed[cid] ??= {}).putIfAbsent(actor, () => m.createdAt);
        } else if (actor != null && m.meta['kind'] == 'arrived') {
          (arrived[cid] ??= {}).putIfAbsent(actor, () => m.createdAt);
        }
      }
    }
    final offers = <String, List<Offer>>{};
    for (final r in offerRows) {
      (offers[r['market_chat_id'] as String] ??= []).add(_offerFrom(r));
    }
    final rated = {for (final r in ratedRows) r['market_chat_id'] as String};

    return [
      for (final c in chatRows)
        MarketChat(
          id: c['id'] as String,
          productId: c['product_id'] as String,
          buyerId: c['buyer_id'] as String,
          sellerId: c['seller_id'] as String,
          status: _statusOf(c['status'] as String?),
          lastActivityAt: _t(c['last_activity_at']),
          messages: messages[c['id']] ?? const [],
          offers: offers[c['id']] ?? const [],
          agreedPrice: (c['agreed_price'] as num?)?.toInt(),
          soldAt: _tn(c['sold_at']),
          cancelledAt: _tn(c['cancelled_at']),
          deleteAt: _tn(c['delete_at']),
          unread: unread[c['id']] ?? 0,
          ratedByMe: rated.contains(c['id']),
          meetAt: _tn(c['meet_at']),
          place: _placeName(c['meet_place_id']),
          departed: departed[c['id']] ?? const {},
          arrived: arrived[c['id']] ?? const {},
        ),
    ];
  }

  @override
  Stream<List<MarketChat>> watchChats() => _live(() => _fetch());

  @override
  Stream<MarketChat?> watchChat(String id) => _live(() async {
    final list = await _fetch(onlyId: id);
    return list.isEmpty ? null : list.first;
  }, realtime: true);

  // ------------------------------------------------------------ aksi

  Future<String> _productOf(String chatId) async {
    final known = _productOfChat[chatId];
    if (known != null) return known;
    final row = await _client
        .from('market_chats')
        .select('product_id')
        .eq('id', chatId)
        .maybeSingle();
    if (row == null) {
      throw const Failure('not_found', 'Chat tidak ditemukan.');
    }
    return _productOfChat[chatId] = row['product_id'] as String;
  }

  void _productChanged(String productId) => onProductChanged?.call(productId);

  @override
  Future<String> openChat(String productId) => _guard(() async {
    final id = await _client.rpc(
      'open_market_chat',
      params: {'p_product': productId},
    );
    _productOfChat[id as String] = productId;
    _poke();
    return id;
  });

  @override
  Future<void> sendMessage(
    String chatId,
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
        kind: 'market',
        chatId: chatId,
        me: _me,
        meta: meta,
      );
      payload = up.meta;
      uploaded = up.path;
    }
    try {
      await _client.from('messages').insert({
        'market_chat_id': chatId,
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
  Future<void> deleteMessage(String chatId, String messageId) => _guard(() async {
    final rows = await _client
        .from('messages')
        .delete()
        .eq('id', messageId)
        .eq('market_chat_id', chatId)
        .select('id');
    if (rows.isEmpty) {
      throw const Failure(
        'forbidden',
        'Pesan hanya bisa dihapus dalam 15 menit oleh pengirim.',
      );
    }
    _poke();
  });

  /// Jadwal dikirim sebagai satu paket (waktu + titik temu) atau tidak sama
  /// sekali. Nama titik temu dipetakan ke id tabel `meeting_points`.
  Future<Map<String, Object?>> _meetParams(DateTime? meetAt, String? place) async {
    if (meetAt == null || place == null) {
      return {'p_meet_at': null, 'p_place': null};
    }
    await _ensurePlaces();
    final id = _placeId(place);
    if (id == null) {
      throw const Failure(
        'invalid_meetup_place',
        'Titik temu tidak tersedia. Pilih titik temu lain.',
      );
    }
    return {'p_meet_at': meetAt.toUtc().toIso8601String(), 'p_place': id};
  }

  @override
  Future<void> sendOffer(
    String chatId,
    int price, {
    DateTime? meetAt,
    String? place,
  }) => _guard(() async {
    final meet = await _meetParams(meetAt, place);
    await _client.rpc(
      'send_offer',
      params: {'p_chat': chatId, 'p_price': price, ...meet},
    );
    _poke();
  });

  @override
  Future<void> respondOffer(
    String chatId,
    String offerId,
    OfferAction action, {
    int? counterPrice,
    DateTime? meetAt,
    String? place,
    String? reason,
  }) => _guard(() async {
    final params = <String, Object?>{
      'p_offer': offerId,
      'p_action': action.name,
    };
    if (action == OfferAction.counter) {
      params['p_counter'] = counterPrice;
      params.addAll(await _meetParams(meetAt, place));
    }
    await _client.rpc('respond_offer', params: params);
    if (action == OfferAction.reject && (reason ?? '').trim().isNotEmpty) {
      // Server tidak menyimpan alasan; disampaikan sebagai pesan biasa.
      try {
        await _client.from('messages').insert({
          'market_chat_id': chatId,
          'sender_id': _me,
          'type': 'text',
          'body': 'Alasan menolak: ${reason!.trim()}',
          'meta': <String, Object?>{},
        });
      } catch (_) {
        // alasan hanya tambahan; penolakan sudah tersimpan
      }
    }
    if (action == OfferAction.accept) {
      _productChanged(await _productOf(chatId));
    }
    _poke();
  });

  @override
  Future<void> updateSchedule(
    String chatId, {
    DateTime? meetAt,
    String? place,
  }) => _guard(() async {
    await _ensurePlaces();
    final placeId = _placeId(place);
    if (place != null && placeId == null) {
      throw const Failure(
        'invalid_meetup_place',
        'Titik temu tidak tersedia. Pilih titik temu lain.',
      );
    }
    await _client.rpc(
      'set_meetup',
      params: {
        'p_chat': chatId,
        'p_meet_at': meetAt?.toUtc().toIso8601String(),
        'p_place': placeId,
        'p_note': null,
      },
    );
    _poke();
  });

  @override
  Future<void> setProgress(String chatId, ChatProgress step) => _guard(() async {
    await _client.rpc(
      'set_chat_progress',
      params: {'p_chat': chatId, 'p_step': step.name},
    );
    _poke();
  });

  @override
  Future<void> markSold(String chatId) => _guard(() async {
    final productId = await _productOf(chatId);
    await _client.rpc(
      'mark_sold',
      params: {'p_product': productId, 'p_chat': chatId},
    );
    _productChanged(productId);
    _poke();
  });

  @override
  Future<void> cancel(String chatId, String reason) => _guard(() async {
    await _client.rpc(
      'cancel_market_chat',
      params: {'p_chat': chatId, 'p_reason': reason},
    );
    _productChanged(await _productOf(chatId));
    _poke();
  });

  @override
  Future<void> rate(String chatId, int stars, String? comment) => _guard(() async {
    final text = (comment ?? '').trim();
    try {
      await _client.rpc(
        'rate_deal',
        params: {
          'p_chat': chatId,
          'p_stars': stars,
          'p_comment': text.isEmpty ? null : text,
        },
      );
    } on sb.PostgrestException catch (e) {
      if (e.code == '23505') {
        throw const Failure('already_rated', 'Kamu sudah memberi penilaian.');
      }
      rethrow;
    }
    _poke();
  });

  final Set<String> _marking = {};

  /// Gagal menandai terbaca bukan masalah besar; tidak dilempar ke UI.
  @override
  Future<void> markRead(String chatId) async {
    if (!_marking.add(chatId)) return;
    try {
      await _client.rpc(
        'mark_read',
        params: {'p_kind': 'market', 'p_chat': chatId},
      );
      _poke();
    } catch (_) {
      // abaikan
    } finally {
      _marking.remove(chatId);
    }
  }
}
