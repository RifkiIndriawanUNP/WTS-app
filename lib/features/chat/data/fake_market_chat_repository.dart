import 'package:wts/core/supabase/failure.dart';
import 'package:wts/core/utils/fake_store.dart';
import 'package:wts/core/utils/format.dart';
import 'package:wts/dummy/dummy.dart';
import 'package:wts/features/auth/domain/user_profile.dart';
import 'package:wts/features/chat/domain/chat_models.dart';
import 'package:wts/features/chat/domain/market_chat.dart';
import 'package:wts/features/chat/domain/market_chat_repository.dart';
import 'package:wts/features/market/domain/market_repository.dart';
import 'package:wts/features/market/domain/product.dart';
import 'package:wts/features/notifications/domain/app_notification.dart';
import 'package:wts/shared/models/app_user.dart';

typedef NotifyFn = void Function(
  NotifType type,
  NotifCategory category,
  String title,
  String body,
  String? actorId,
  String? route,
);

/// Aksi "lawan bicara" untuk simulasi di mode preview (menu titik tiga).
enum PeerAction {
  reply,
  sendOffer,
  acceptOffer,
  rejectOffer,
  counterOffer,
  depart,
  arrive,
  markSold,
}

/// Repository chat market palsu (memori). Aturan meniru backend:
/// satu tawaran aktif, hanya satu chat SEPAKAT per produk, terjual menutup
/// chat lain, retensi 3/7 hari, batas 30 pesan/menit, plus balasan otomatis.
class FakeMarketChatRepository implements MarketChatRepository {
  FakeMarketChatRepository({
    required this._market,
    required String meId,
    this.onNotify,
    DummyDirectory? directory,
  })  : _me = meId,
        _dir = directory ?? DummyDirectory.instance {
    _chats.addAll(_seed());
  }

  final MarketRepository _market;

  /// Akun yang sedang masuk; isi awal chat tiap akun dari
  /// `lib/dummy/dummy_chats.dart` (repo dibangun ulang saat akun berganti).
  final String _me;
  final DummyDirectory _dir;
  final NotifyFn? onNotify;
  final List<MarketChat> _chats = [];
  final FakeStore _store = FakeStore();
  final RateLimiter _limit = RateLimiter(30, const Duration(minutes: 1));
  int _seq = 100;

  String _id(String prefix) => '$prefix${_seq++}';

  // ---------------------------------------------------------------- helpers

  MarketChat? _find(String id) {
    for (final c in _chats) {
      if (c.id == id) return c;
    }
    return null;
  }

  MarketChat _get(String id) {
    final c = _find(id);
    if (c == null) {
      throw const Failure('not_found', 'Chat tidak ditemukan.');
    }
    return c;
  }

  void _save(MarketChat c) {
    final i = _chats.indexWhere((x) => x.id == c.id);
    if (i >= 0) _chats[i] = c;
    _store.notify();
  }

  ChatMessage _msg(
    String? sender,
    MessageType type, {
    String? body,
    Map<String, Object?> meta = const {},
    bool read = false,
  }) {
    return ChatMessage(
      id: _id('m'),
      senderId: sender,
      type: type,
      body: body,
      meta: meta,
      createdAt: DateTime.now(),
      readByOther: read,
    );
  }

  ChatMessage _system(String text, {Map<String, Object?> meta = const {}}) =>
      _msg(null, MessageType.system, body: text, meta: meta);

  String _name(String id) => id == _me ? 'Kamu' : userById(id).name;

  /// Besok 10.00 (default jadwal COD).
  DateTime _defaultMeetAt() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day + 1, 10);
  }

  /// Tambah pesan ke chat. [by] = pelaku; jika bukan saya, kirim notifikasi.
  MarketChat _post(MarketChat c, ChatMessage m, {String? by}) {
    final fromPeer = by != null && by != _me;
    if (fromPeer) _emit(c, m, by);
    return c.copyWith(
      messages: [...c.messages, m],
      lastActivityAt: m.createdAt,
      unread: fromPeer ? c.unread + 1 : c.unread,
      deleteAt: c.status == MarketChatStatus.negotiating
          ? m.createdAt.add(const Duration(days: 3))
          : c.deleteAt,
    );
  }

  /// Simulasi pengingat COD (H-1 dan 1 jam sebelum) sebagai notifikasi palsu.
  void _remind(MarketChat c) {
    final notify = onNotify;
    final at = c.meetAt;
    if (notify == null || at == null) return;
    final p = _market.findById(c.productId);
    final peer = userById(c.otherId(_me));
    final what = '${p?.title ?? 'barang'} dengan ${peer.name} '
        'di ${c.place ?? p?.meetingPoint ?? 'titik temu'}';
    final route = '/chat/market/${c.id}';
    notify(
      NotifType.status,
      NotifCategory.market,
      'Pengingat COD · H-1',
      'Besok ${clock(at)}: COD $what.',
      null,
      route,
    );
    notify(
      NotifType.status,
      NotifCategory.market,
      'Pengingat COD · 1 jam lagi',
      'Segera berangkat, ${clock(at)}: COD $what.',
      null,
      route,
    );
  }

  void _emit(MarketChat c, ChatMessage m, String by) {
    final notify = onNotify;
    if (notify == null) return;
    final productTitle = _market.findById(c.productId)?.title ?? 'produk';
    String body;
    NotifType type;
    switch (m.type) {
      case MessageType.offer:
        body = 'mengirim tawaran ${m.body} untuk $productTitle';
        type = NotifType.offer;
      case MessageType.system:
        body = m.body ?? '';
        type = NotifType.status;
      case MessageType.text:
        body = m.body ?? '';
        type = NotifType.message;
      default:
        body = 'mengirim ${m.preview}';
        type = NotifType.message;
    }
    notify(
      type,
      NotifCategory.market,
      userById(by).name,
      body,
      by,
      '/chat/market/${c.id}',
    );
  }

  void _guardWrite(MarketChat c) {
    if (c.isReadOnly) {
      throw const Failure('chat_closed', 'Chat ini sudah ditutup.');
    }
    _requireCanWrite(c);
  }

  // --------------------------------------------------------- moderasi

  String? senderOfMessage(String messageId) {
    for (final c in _chats) {
      for (final m in c.messages) {
        if (m.id == messageId) return m.senderId;
      }
    }
    return null;
  }

  ChatMessage? messageById(String messageId) {
    for (final c in _chats) {
      for (final m in c.messages) {
        if (m.id == messageId) return m;
      }
    }
    return null;
  }

  void moderatorRemoveMessage(String messageId) {
    for (var i = 0; i < _chats.length; i++) {
      final c = _chats[i];
      if (!c.messages.any((m) => m.id == messageId)) continue;
      _chats[i] = c.copyWith(
        messages: [
          for (final m in c.messages)
            if (m.id == messageId)
              ChatMessage(
                id: m.id,
                type: MessageType.system,
                body: 'Pesan ini dihapus moderator.',
                createdAt: m.createdAt,
              )
            else
              m,
        ],
      );
    }
    _store.notify();
  }

  /// Akun dibisukan tidak bisa mengirim; lawan bicara yang dibatasi
  /// (suspend/blokir) juga menutup percakapan.
  void _requireCanWrite(MarketChat c) {
    final until = _dir.mutedUntilOf(_me);
    if (until != null) {
      throw Failure(
        'muted',
        'Akunmu dibisukan moderator hingga ${dateShort(until)}, jadi belum bisa mengirim pesan.',
      );
    }
    if (_dir.statusOf(c.otherId(_me)) != AccountStatus.active) {
      throw const Failure(
        'peer_restricted',
        'Akun lawan bicara sedang dibatasi moderator.',
      );
    }
  }

  static const _invalid =
      Failure('invalid_state', 'Aksi tidak valid pada status saat ini.');

  String _autoPeerText(MarketChat c, String? sentBody) {
    final lower = (sentBody ?? '').toLowerCase();
    final point = _market.findById(c.productId)?.meetingPoint ?? 'titik temu';
    if (lower.contains('cod') ||
        lower.contains('ketemu') ||
        lower.contains('lokasi') ||
        lower.contains('di mana')) {
      return 'Oke, bisa COD di $point ya. Kabarin kalau sudah mau jalan.';
    }
    if (lower.contains('minus') ||
        lower.contains('kondisi') ||
        lower.contains('lecet') ||
        lower.contains('baterai')) {
      return 'Sesuai deskripsi ya kak, masih aman dipakai dan bisa dicek langsung pas COD.';
    }
    if (lower.contains('harga') || lower.contains('nett') || lower.contains('nego')) {
      return 'Boleh kak, silakan ajukan tawaran harga yang cocok.';
    }
    const replies = [
      'Oke kak, siap.',
      'Baik, noted ya kak!',
      'Sip, ditunggu infonya.',
      'Oke, boleh banget.',
    ];
    return replies[_seq % replies.length];
  }

  void _scheduleAutoReply(String chatId, String? sentBody) {
    Future<void>.delayed(const Duration(milliseconds: 1200), () {
      final current = _find(chatId);
      if (current == null || current.isReadOnly) return;
      final peer = current.otherId(_me);
      _save(
        _post(
          current,
          _msg(peer, MessageType.text, body: _autoPeerText(current, sentBody)),
          by: peer,
        ),
      );
    });
  }

  // ------------------------------------------- lawan bicara otomatis (demo)

  /// Lawan bicara menjawab tawaran milikmu setelah beberapa detik, seperti
  /// orang sungguhan: harga dekat harga awal diterima, menengah ditawar
  /// balik, terlalu rendah ditolak. Bila kamu penjual, pembeli menerima.
  void _autoPeerAnswersOffer(String chatId) {
    Future<void>.delayed(const Duration(seconds: 4), () {
      try {
        final c = _find(chatId);
        if (c == null || c.status != MarketChatStatus.negotiating) return;
        final o = c.pendingOffer;
        if (o == null || o.fromUser != _me) return;
        final peer = c.otherId(_me);
        final listPrice = _market.findById(c.productId)?.price ?? o.price;
        final ratio = listPrice <= 0 ? 1.0 : o.price / listPrice;
        if (c.sellerId == _me || ratio >= 0.9) {
          _doRespond(chatId, peer, o.id, OfferAction.accept, null);
        } else if (ratio >= 0.7) {
          final mid = ((o.price + listPrice) / 2 / 1000).round() * 1000;
          _doRespond(chatId, peer, o.id, OfferAction.counter, mid);
        } else {
          _doRespond(
            chatId,
            peer,
            o.id,
            OfferAction.reject,
            null,
            reason: 'Harga terlalu rendah',
          );
        }
      } on Object {
        // Status berubah selama menunggu: abaikan.
      }
    });
  }

  /// Lawan bicara ikut berangkat / sampai setelah kamu, dan bila ia penjual,
  /// menandai terjual setelah kalian berdua sampai.
  void _autoPeerFollows(String chatId, ChatProgress step) {
    Future<void>.delayed(const Duration(seconds: 3), () {
      try {
        final c = _find(chatId);
        if (c == null || !c.isActiveDeal) return;
        final peer = c.otherId(_me);
        if (step == ChatProgress.departed) {
          if (!c.departed.containsKey(peer)) {
            _doProgress(chatId, peer, ChatProgress.departed);
          }
        } else if (!c.arrived.containsKey(peer)) {
          _doProgress(chatId, peer, ChatProgress.arrived);
        }
      } on Object {
        // Diabaikan.
      }
    });
    if (step == ChatProgress.arrived) {
      Future<void>.delayed(const Duration(seconds: 8), () {
        try {
          final c = _find(chatId);
          if (c == null || !c.isActiveDeal) return;
          if (c.sellerId != _me && c.arrived.length >= 2) {
            _doMarkSold(chatId, c.sellerId);
          }
        } on Object {
          // Diabaikan.
        }
      });
    }
  }

  // ----------------------------------------------------------------- streams

  List<MarketChat> _visible() {
    final now = DateTime.now();
    final list = _chats
        .where((c) => c.deleteAt == null || c.deleteAt!.isAfter(now))
        .toList()
      ..sort((a, b) => b.lastActivityAt.compareTo(a.lastActivityAt));
    return List.unmodifiable(list);
  }

  @override
  Stream<List<MarketChat>> watchChats() => _store.watch(
        _visible,
        initialDelay: const Duration(milliseconds: 400),
      );

  @override
  Stream<MarketChat?> watchChat(String id) => _store.watch<MarketChat?>(() {
        for (final c in _visible()) {
          if (c.id == id) return c;
        }
        return null;
      });

  // ------------------------------------------------------------- public API

  @override
  Future<String> openChat(String productId) async {
    final p = _market.findById(productId);
    if (p == null) {
      throw const Failure('not_found', 'Produk tidak ditemukan.');
    }
    if (p.sellerId == _me) {
      throw const Failure(
        'own_product',
        'Kamu tidak bisa chat produk sendiri.',
      );
    }
    if (p.status == ProductStatus.sold || p.hidden) {
      throw const Failure('product_unavailable', 'Produk tidak tersedia.');
    }
    final muted = _dir.mutedUntilOf(_me);
    if (muted != null) {
      throw Failure(
        'muted',
        'Akunmu dibisukan moderator hingga ${dateShort(muted)}, jadi belum bisa memulai chat.',
      );
    }
    for (final c in _chats) {
      if (c.productId == productId && c.buyerId == _me) return c.id;
    }
    final now = DateTime.now();
    final chat = MarketChat(
      id: _id('c'),
      productId: productId,
      buyerId: _me,
      sellerId: p.sellerId,
      status: MarketChatStatus.negotiating,
      lastActivityAt: now,
      messages: [_system('Chat dimulai. Kamu bisa menawar harga atau bertanya.')],
      offers: const [],
      deleteAt: now.add(const Duration(days: 3)),
    );
    _chats.add(chat);
    _store.notify();
    return chat.id;
  }

  @override
  Future<void> sendMessage(
    String chatId,
    MessageType type, {
    String? body,
    Map<String, Object?> meta = const {},
  }) async {
    final c = _get(chatId);
    _guardWrite(c);
    if (type == MessageType.offer || type == MessageType.system) {
      throw _invalid;
    }
    if (!_limit.tryHit()) {
      throw const Failure(
        'rate_limit_exceeded',
        'Terlalu sering. Coba lagi sebentar lagi.',
      );
    }
    final read = userById(c.otherId(_me)).online;
    _save(
      _post(
        c,
        _msg(_me, type, body: body, meta: meta, read: read),
        by: _me,
      ),
    );
    _scheduleAutoReply(chatId, body);
  }

  @override
  Future<void> deleteMessage(String chatId, String messageId) async {
    final c = _get(chatId);
    final m = c.messages.where((x) => x.id == messageId).firstOrNull;
    if (m == null) return;
    final age = DateTime.now().difference(m.createdAt);
    if (m.senderId != _me ||
        m.isSystem ||
        m.type == MessageType.offer ||
        age > const Duration(minutes: 15)) {
      throw const Failure(
        'forbidden',
        'Pesan hanya bisa dihapus dalam 15 menit oleh pengirim.',
      );
    }
    _save(
      c.copyWith(
        messages: c.messages.where((x) => x.id != messageId).toList(),
      ),
    );
  }

  @override
  Future<void> sendOffer(
    String chatId,
    int price, {
    DateTime? meetAt,
    String? place,
  }) async {
    _requireCanWrite(_get(chatId));
    _doSendOffer(chatId, _me, price, meetAt: meetAt, place: place);
    _autoPeerAnswersOffer(chatId);
  }

  @override
  Future<void> respondOffer(
    String chatId,
    String offerId,
    OfferAction action, {
    int? counterPrice,
    DateTime? meetAt,
    String? place,
    String? reason,
  }) async {
    _doRespond(
      chatId,
      _me,
      offerId,
      action,
      counterPrice,
      meetAt: meetAt,
      place: place,
      reason: reason,
    );
    if (action == OfferAction.counter) {
      _autoPeerAnswersOffer(chatId);
    }
  }

  @override
  Future<void> cancelOffer(String chatId, String offerId) async {
    final c = _get(chatId);
    final o = c.offers.where((x) => x.id == offerId).firstOrNull;
    if (o == null) {
      throw const Failure('not_found', 'Tawaran tidak ditemukan.');
    }
    if (o.fromUser != _me) {
      throw const Failure('forbidden', 'Kamu tidak punya akses.');
    }
    if (!o.isActivePending || c.status != MarketChatStatus.negotiating) {
      throw _invalid;
    }
    _save(
      c.copyWith(
        offers: [
          for (final x in c.offers)
            x.id == offerId ? x.copyWith(status: OfferStatus.expired) : x,
        ],
      ),
    );
  }

  @override
  Future<void> updateSchedule(
    String chatId, {
    required DateTime meetAt,
    required String place,
  }) async {
    final c = _get(chatId);
    if (c.status != MarketChatStatus.agreed &&
        c.status != MarketChatStatus.onTheWay) {
      throw _invalid;
    }
    _save(
      _post(
        c.copyWith(meetAt: meetAt, place: place),
        _system(
          'Jadwal diubah menjadi ${clock(meetAt)} di $place',
          meta: {
            'kind': 'rescheduled',
            'meetAt': meetAt.millisecondsSinceEpoch,
            'place': place,
          },
        ),
        by: _me,
      ),
    );
  }

  @override
  Future<void> setProgress(String chatId, ChatProgress step) async {
    _doProgress(chatId, _me, step);
    _autoPeerFollows(chatId, step);
  }

  @override
  Future<void> markSold(String chatId) async => _doMarkSold(chatId, _me);

  @override
  Future<void> cancel(String chatId, String reason) async =>
      _doCancel(chatId, _me, reason);

  @override
  Future<void> rate(String chatId, int stars, String? comment) async {
    final c = _get(chatId);
    if (c.status != MarketChatStatus.sold || c.ratedByMe) throw _invalid;
    if (stars < 1 || stars > 5) {
      throw const Failure('invalid_rating', 'Nilai harus 1 sampai 5.');
    }
    _save(c.copyWith(ratedByMe: true));
  }

  @override
  Future<void> markRead(String chatId) async {
    final c = _get(chatId);
    if (c.unread == 0) return;
    _save(c.copyWith(unread: 0));
  }

  // ------------------------------------------------- aturan (sinkron, by = pelaku)

  void _doSendOffer(
    String chatId,
    String by,
    int price, {
    DateTime? meetAt,
    String? place,
  }) {
    final c = _get(chatId);
    if (c.status != MarketChatStatus.negotiating) throw _invalid;
    final p = _market.findById(c.productId);
    if (p == null || p.status != ProductStatus.available) {
      throw const Failure('product_unavailable', 'Produk tidak tersedia.');
    }
    if (price <= 0 || price > 100000000) {
      throw const Failure('invalid_price', 'Harga tidak valid.');
    }
    if (c.pendingOffer != null) {
      throw const Failure(
        'invalid_state',
        'Masih ada tawaran yang menunggu respons.',
      );
    }
    if (by == _me && !_limit.tryHit()) {
      throw const Failure(
        'rate_limit_exceeded',
        'Terlalu sering. Coba lagi sebentar lagi.',
      );
    }
    final now = DateTime.now();
    final offer = Offer(
      id: _id('o'),
      fromUser: by,
      price: price,
      status: OfferStatus.pending,
      createdAt: now,
      expiresAt: now.add(const Duration(hours: 24)),
      meetAt: meetAt ?? _defaultMeetAt(),
      place: place ?? p.meetingPoint,
      priceOnly: meetAt == null && place == null,
    );
    final msg = _msg(
      by,
      MessageType.offer,
      body: formatRp(price),
      meta: {'offerId': offer.id},
    );
    _save(_post(c.copyWith(offers: [...c.offers, offer]), msg, by: by));
  }

  void _doRespond(
    String chatId,
    String by,
    String offerId,
    OfferAction action,
    int? counterPrice, {
    DateTime? meetAt,
    String? place,
    String? reason,
  }) {
    final c = _get(chatId);
    final o = c.offers.where((x) => x.id == offerId).firstOrNull;
    if (o == null) {
      throw const Failure('not_found', 'Tawaran tidak ditemukan.');
    }
    if (o.fromUser == by) {
      throw const Failure('forbidden', 'Kamu tidak punya akses.');
    }
    if (!o.isActivePending || c.status != MarketChatStatus.negotiating) {
      throw _invalid;
    }

    List<Offer> withStatus(OfferStatus s, {String? why}) => c.offers
        .map((x) => x.id == offerId ? x.copyWith(status: s, rejectReason: why) : x)
        .toList();

    switch (action) {
      case OfferAction.accept:
        final p = _market.findById(c.productId);
        if (p == null || p.status == ProductStatus.sold) {
          throw const Failure('product_unavailable', 'Produk tidak tersedia.');
        }
        if (p.status == ProductStatus.booked) {
          throw const Failure(
            'product_booked',
            'Produk sudah dipesan pembeli lain.',
          );
        }
        var next = c.copyWith(
          offers: withStatus(OfferStatus.accepted),
          status: MarketChatStatus.agreed,
          agreedPrice: o.price,
          meetAt: o.meetAt ?? _defaultMeetAt(),
          place: o.place ?? p.meetingPoint,
          deleteAt: null,
        );
        next = _post(
          next,
          _system(
            'Harga disepakati ${formatRp(o.price)}',
            meta: {
              'kind': 'agreed',
              'price': o.price,
              'meetAt': (o.meetAt ?? _defaultMeetAt()).millisecondsSinceEpoch,
            },
          ),
          by: by,
        );
        _save(next);
        _remind(next);
        _market.setStatus(c.productId, ProductStatus.booked);
      case OfferAction.reject:
        _save(
          _post(
            c.copyWith(offers: withStatus(OfferStatus.rejected, why: reason)),
            _system(
              'Tawaran ${formatRp(o.price)} ditolak',
              meta: {'kind': 'rejected'},
            ),
            by: by,
          ),
        );
      case OfferAction.counter:
        final price = counterPrice;
        if (price == null || price <= 0 || price > 100000000) {
          throw const Failure('invalid_price', 'Harga tidak valid.');
        }
        final now = DateTime.now();
        final counter = Offer(
          id: _id('o'),
          fromUser: by,
          price: price,
          status: OfferStatus.pending,
          createdAt: now,
          expiresAt: now.add(const Duration(hours: 24)),
          meetAt: meetAt ?? o.meetAt ?? _defaultMeetAt(),
          place: place ?? o.place,
          priceOnly: o.priceOnly && meetAt == null && place == null,
        );
        final msg = _msg(
          by,
          MessageType.offer,
          body: formatRp(price),
          meta: {'offerId': counter.id},
        );
        _save(
          _post(
            c.copyWith(
              offers: [...withStatus(OfferStatus.countered), counter],
            ),
            msg,
            by: by,
          ),
        );
    }
  }

  void _doProgress(String chatId, String by, ChatProgress step) {
    final c = _get(chatId);
    final now = DateTime.now();
    switch (step) {
      case ChatProgress.departed:
        if (c.status != MarketChatStatus.agreed &&
            c.status != MarketChatStatus.onTheWay) {
          throw _invalid;
        }
        if (c.departed.containsKey(by)) throw _invalid;
        _save(
          _post(
            c.copyWith(
              status: MarketChatStatus.onTheWay,
              departed: {...c.departed, by: now},
            ),
            _system(
              '${_name(by)} berangkat menuju titik temu',
              meta: {'kind': 'departed', 'actor': by},
            ),
            by: by,
          ),
        );
      case ChatProgress.arrived:
        if (!c.isActiveDeal) throw _invalid;
        if (c.arrived.containsKey(by)) throw _invalid;
        _save(
          _post(
            c.copyWith(
              status: MarketChatStatus.arrived,
              arrived: {...c.arrived, by: now},
            ),
            _system(
              '${_name(by)} sudah sampai di titik temu',
              meta: {'kind': 'arrived', 'actor': by},
            ),
            by: by,
          ),
        );
    }
  }

  void _doMarkSold(String chatId, String by) {
    final c = _get(chatId);
    if (by != c.sellerId) {
      throw const Failure(
        'forbidden',
        'Hanya penjual yang bisa menandai terjual.',
      );
    }
    if (!c.isActiveDeal) throw _invalid;
    final now = DateTime.now();
    final sold = _post(
      c.copyWith(
        status: MarketChatStatus.sold,
        soldAt: now,
        deleteAt: now.add(const Duration(days: 7)),
      ),
      _system(
        'Barang terjual seharga ${formatRp(c.agreedPrice ?? 0)}. Terima kasih!',
        meta: {'kind': 'sold'},
      ),
      by: by,
    );
    _save(sold);
    _market.setStatus(c.productId, ProductStatus.sold);

    // Pesan ke semua chat lain pada produk yang sama.
    final others = _chats
        .where(
          (x) =>
              x.productId == c.productId &&
              x.id != c.id &&
              x.status != MarketChatStatus.sold &&
              x.status != MarketChatStatus.cancelled &&
              x.status != MarketChatStatus.closed,
        )
        .map((x) => x.id)
        .toList();
    for (final id in others) {
      final o = _get(id);
      _save(
        _post(
          o.copyWith(
            status: MarketChatStatus.closed,
            deleteAt: now.add(const Duration(days: 3)),
          ),
          _system('Produk ini sudah terjual'),
          by: o.sellerId,
        ),
      );
    }
  }

  void _doCancel(String chatId, String by, String reason) {
    final c = _get(chatId);
    final cancellable = c.status == MarketChatStatus.negotiating || c.isActiveDeal;
    if (!cancellable) throw _invalid;
    final now = DateTime.now();
    final next = _post(
      c.copyWith(
        status: MarketChatStatus.cancelled,
        cancelledAt: now,
        deleteAt: now.add(const Duration(days: 3)),
        offers: c.offers
            .map(
              (o) => o.isActivePending
                  ? o.copyWith(status: OfferStatus.rejected)
                  : o,
            )
            .toList(),
      ),
      _system('Transaksi dibatalkan. Alasan: $reason'),
      by: by,
    );
    _save(next);
    if (c.isActiveDeal) {
      _market.setStatus(c.productId, ProductStatus.available);
    }
  }

  // ------------------------------------------------------ simulasi lawan bicara

  /// Membuat lawan bicara bertindak agar semua alur (terima/tolak tawaran,
  /// berangkat, sampai, terjual) bisa dicoba sendirian.
  Future<void> simulatePeer(String chatId, PeerAction action) async {
    final c = _get(chatId);
    final peer = c.otherId(_me);
    final product = _market.findById(c.productId);
    switch (action) {
      case PeerAction.reply:
        _guardWrite(c);
        _save(
          _post(
            c,
            _msg(peer, MessageType.text, body: 'Oke kak, siap.'),
            by: peer,
          ),
        );
      case PeerAction.sendOffer:
        final listPrice = product?.price ?? 100000;
        _doSendOffer(chatId, peer, (listPrice * 0.9 / 1000).round() * 1000);
      case PeerAction.acceptOffer:
        _doRespond(chatId, peer, _myPending(c).id, OfferAction.accept, null);
      case PeerAction.rejectOffer:
        _doRespond(
          chatId,
          peer,
          _myPending(c).id,
          OfferAction.reject,
          null,
          reason: 'Harga terlalu rendah',
        );
      case PeerAction.counterOffer:
        final o = _myPending(c);
        final base = product?.price ?? o.price;
        final mid = ((o.price + base) / 2 / 1000).round() * 1000;
        _doRespond(chatId, peer, o.id, OfferAction.counter, mid);
      case PeerAction.depart:
        _doProgress(chatId, peer, ChatProgress.departed);
      case PeerAction.arrive:
        _doProgress(chatId, peer, ChatProgress.arrived);
      case PeerAction.markSold:
        _doMarkSold(chatId, peer);
    }
  }

  Offer _myPending(MarketChat c) {
    final o = c.pendingOffer;
    if (o == null || o.fromUser != _me) {
      throw const Failure(
        'invalid_state',
        'Tidak ada tawaranmu yang sedang menunggu.',
      );
    }
    return o;
  }

  // -------------------------------------------------------------------- seed

  List<MarketChat> _seed() {
    final now = DateTime.now();
    final myName = _dir.usernameOf(_me);
    String? idOf(String? username) =>
        username == null ? null : _dir.byUsername(username)?.id;
    final out = <MarketChat>[];
    for (final d in kDummyMarketChats) {
      if (myName != d.buyer && myName != d.seller) continue;
      final buyerId = idOf(d.buyer);
      final sellerId = idOf(d.seller);
      if (buyerId == null || sellerId == null) continue;
      final meetAt = d.meetInHours == null
          ? null
          : now.add(Duration(hours: d.meetInHours!));

      var unread = 0;
      final messages = <ChatMessage>[];
      for (final m in d.messages) {
        final sender = idOf(m.from);
        if (sender != null && sender != _me && m.unread) unread++;
        final Map<String, Object?> meta;
        if (m.kind == 'agreed') {
          meta = {
            'kind': 'agreed',
            'price': d.agreedPrice,
            'meetAt': meetAt?.millisecondsSinceEpoch,
          };
        } else if (m.kind != null) {
          meta = {'kind': m.kind};
        } else if (m.offerId != null) {
          meta = {'offerId': m.offerId};
        } else {
          meta = const {};
        }
        messages.add(
          ChatMessage(
            id: m.id,
            senderId: sender,
            type: m.type,
            body: m.body,
            meta: meta,
            createdAt: now.subtract(m.ago),
            readByOther: !m.unread,
          ),
        );
      }

      final offers = <Offer>[
        for (final o in d.offers)
          if (idOf(o.from) != null)
            Offer(
              id: o.id,
              fromUser: idOf(o.from)!,
              price: o.price,
              status: o.status,
              createdAt: now.subtract(o.ago),
              expiresAt: now.add(Duration(hours: o.expiresInHours)),
              meetAt: now.add(Duration(hours: o.meetInHours)),
              place: o.place,
              rejectReason: o.rejectReason,
            ),
      ];

      final open = d.status == MarketChatStatus.negotiating;
      out.add(
        MarketChat(
          id: d.id,
          productId: d.productId,
          buyerId: buyerId,
          sellerId: sellerId,
          status: d.status,
          lastActivityAt: now.subtract(d.lastAgo),
          messages: messages,
          offers: offers,
          agreedPrice: d.agreedPrice,
          soldAt: d.status == MarketChatStatus.sold
              ? now.subtract(d.lastAgo)
              : null,
          deleteAt: open
              ? now.add(const Duration(days: 3))
              : (d.status == MarketChatStatus.sold
                    ? now.add(const Duration(days: 5))
                    : null),
          unread: unread,
          meetAt: meetAt,
          place: d.place,
        ),
      );
    }
    return out;
  }
}
