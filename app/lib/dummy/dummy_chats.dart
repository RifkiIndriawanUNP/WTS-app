import '../features/chat/domain/chat_models.dart';
import '../features/chat/domain/market_chat.dart';

/// Percakapan contoh. Peserta = `username` akun di [kDummyAccounts]; satu
/// percakapan terlihat dari kedua sisi (tiap akun melihat lawannya), dan
/// barang yang dibicarakan adalah barang di `dummy_market.dart`.

/// Satu pesan DM.
class DummyDmMessage {
  const DummyDmMessage(this.id, this.from, this.text, this.ago, {this.unread = false});

  final String id;
  final String from;
  final String text;
  final Duration ago;

  /// Belum dibaca penerimanya.
  final bool unread;
}

class DummyDmThread {
  const DummyDmThread({
    required this.id,
    required this.requester,
    required this.other,
    required this.messages,
    this.isRequest = false,
  });

  final String id;

  /// Username pemulai percakapan ("Permintaan Pesan" bila [isRequest]).
  final String requester;
  final String other;
  final bool isRequest;
  final List<DummyDmMessage> messages;
}

const List<DummyDmThread> kDummyDmThreads = [
  DummyDmThread(
    id: 'd1',
    requester: 'preview_user',
    other: 'rian_pratama',
    messages: [
      DummyDmMessage('a1', 'preview_user', 'Kak, ini rangkuman materi kuis kemarin.', Duration(days: 2)),
      DummyDmMessage('a2', 'rian_pratama', 'Wah makasih banyak!', Duration(hours: 6)),
      DummyDmMessage('a3', 'rian_pratama', 'Makasih rangkumannya, kak!', Duration(hours: 5), unread: true),
    ],
  ),
  DummyDmThread(
    id: 'd2',
    requester: 'budi_santoso',
    other: 'preview_user',
    messages: [
      DummyDmMessage('b1', 'budi_santoso', 'Besok jadi ketemu di perpustakaan?', Duration(days: 1, hours: 1)),
      DummyDmMessage('b2', 'preview_user', 'Oke, nanti aku kabarin ya.', Duration(days: 1)),
    ],
  ),
  DummyDmThread(
    id: 'd3',
    requester: 'preview_user',
    other: 'fajar_k',
    messages: [
      DummyDmMessage('c1', 'preview_user', 'Kak, info magang backend-nya masih buka?', Duration(days: 2, hours: 3)),
    ],
  ),
  DummyDmThread(
    id: 'd4',
    requester: 'maya_lestari',
    other: 'preview_user',
    isRequest: true,
    messages: [
      DummyDmMessage('e1', 'maya_lestari', 'Halo kak, boleh tanya soal almamater yang kamu jual?', Duration(minutes: 40), unread: true),
    ],
  ),
  DummyDmThread(
    id: 'd5',
    requester: 'nadia_putri',
    other: 'rina_putri',
    messages: [
      DummyDmMessage('f1', 'nadia_putri', 'Kak Rina, boleh minta rangkuman Akuntansi Biaya yang di postingan?', Duration(hours: 9)),
      DummyDmMessage('f2', 'rina_putri', 'Boleh, aku kirim PDF-nya sekarang ya.', Duration(hours: 8)),
      DummyDmMessage('f3', 'rina_putri', 'Sudah terkirim, cek ya!', Duration(hours: 8), unread: true),
    ],
  ),
  // Pesan yang dilaporkan (kasus moderasi `message:msg-88`).
  DummyDmThread(
    id: 'd6',
    requester: 'pengirim_dm',
    other: 'nadia_putri',
    messages: [
      DummyDmMessage('msg-85', 'pengirim_dm', 'Kak, modul basis datanya masih ada?', Duration(days: 1, hours: 5)),
      DummyDmMessage('msg-86', 'nadia_putri', 'Maaf, barangnya sudah terjual.', Duration(days: 1, hours: 4)),
      DummyDmMessage('msg-87', 'pengirim_dm', 'Bohong. Kamu pasti jual ke orang lain.', Duration(days: 1, hours: 3)),
      DummyDmMessage('msg-88', 'pengirim_dm', 'Balas dong, jangan sok jual mahal. Aku tahu kamu di mana.', Duration(days: 1, hours: 2), unread: true),
    ],
  ),
  DummyDmThread(
    id: 'd7',
    requester: 'dina_kamila',
    other: 'ilham_r',
    messages: [
      DummyDmMessage('g1', 'dina_kamila', 'Ilham, mau ikut tim lomba poster bareng aku?', Duration(hours: 20)),
      DummyDmMessage('g2', 'ilham_r', 'Boleh banget, kapan mulai diskusinya?', Duration(hours: 18), unread: true),
    ],
  ),
  // Percakapan staf (untuk mencoba alat moderasi dari dalam chat).
  DummyDmThread(
    id: 'd8',
    requester: 'promo_kilat',
    other: 'admin',
    isRequest: true,
    messages: [
      DummyDmMessage('h1', 'promo_kilat', 'Kak admin, tolong buka suspend akun saya ya. Saya tidak akan ulangi.', Duration(hours: 3), unread: true),
    ],
  ),
  DummyDmThread(
    id: 'd9',
    requester: 'komentator_x',
    other: 'mod_np',
    isRequest: true,
    messages: [
      DummyDmMessage('i1', 'komentator_x', 'Kenapa komentar saya dihapus? Padahal cuma bercanda.', Duration(hours: 7), unread: true),
    ],
  ),
];

// ---------------------------------------------------------------- chat market

class DummyChatMessage {
  const DummyChatMessage(
    this.id,
    this.from,
    this.type,
    this.ago, {
    this.body,
    this.kind,
    this.offerId,
    this.unread = false,
  });

  final String id;

  /// Username pengirim; null = pesan sistem.
  final String? from;
  final MessageType type;
  final Duration ago;
  final String? body;

  /// Untuk pesan sistem: `agreed` memuat harga & jadwal kesepakatan.
  final String? kind;
  final String? offerId;
  final bool unread;
}

class DummyOffer {
  const DummyOffer({
    required this.id,
    required this.from,
    required this.price,
    required this.status,
    required this.ago,
    this.expiresInHours = 22,
    this.meetInHours = 48,
    this.place = 'Perpustakaan',
    this.rejectReason,
  });

  final String id;
  final String from;
  final int price;
  final OfferStatus status;
  final Duration ago;
  final int expiresInHours;
  final int meetInHours;
  final String place;
  final String? rejectReason;
}

class DummyMarketChat {
  const DummyMarketChat({
    required this.id,
    required this.productId,
    required this.buyer,
    required this.seller,
    required this.status,
    required this.lastAgo,
    required this.messages,
    this.offers = const [],
    this.agreedPrice,
    this.meetInHours,
    this.place,
  });

  final String id;
  final String productId;
  final String buyer;
  final String seller;
  final MarketChatStatus status;
  final Duration lastAgo;
  final List<DummyChatMessage> messages;
  final List<DummyOffer> offers;
  final int? agreedPrice;

  /// Jam dari sekarang sampai jadwal COD (negatif = sudah lewat).
  final int? meetInHours;
  final String? place;
}

const String _start = 'Chat dimulai. Kamu bisa menawar harga atau bertanya.';

const List<DummyMarketChat> kDummyMarketChats = [
  // Nadia menawar kalkulator milik preview_user.
  DummyMarketChat(
    id: 'c1',
    productId: 'm4',
    buyer: 'nadia_putri',
    seller: 'preview_user',
    status: MarketChatStatus.negotiating,
    lastAgo: Duration(hours: 2),
    messages: [
      DummyChatMessage('s1', null, MessageType.system, Duration(hours: 3), body: _start),
      DummyChatMessage('s2', 'nadia_putri', MessageType.text, Duration(hours: 2, minutes: 30), body: 'Halo kak, kalkulatornya masih ada?'),
      DummyChatMessage('s3', 'preview_user', MessageType.text, Duration(hours: 2, minutes: 20), body: 'Masih ada, kondisi mulus dan semua tombol normal.'),
      DummyChatMessage('s4', 'nadia_putri', MessageType.offer, Duration(hours: 2), body: 'Rp160.000', offerId: 'o1', unread: true),
    ],
    offers: [
      DummyOffer(id: 'o1', from: 'nadia_putri', price: 160000, status: OfferStatus.pending, ago: Duration(hours: 2)),
    ],
  ),
  // preview_user sudah sepakat membeli ESP32 dari Budi.
  DummyMarketChat(
    id: 'c2',
    productId: 'm1',
    buyer: 'preview_user',
    seller: 'budi_santoso',
    status: MarketChatStatus.agreed,
    lastAgo: Duration(days: 1),
    agreedPrice: 130000,
    meetInHours: 1,
    place: 'Perpustakaan',
    messages: [
      DummyChatMessage('t1', null, MessageType.system, Duration(days: 1, hours: 3), body: _start),
      DummyChatMessage('t2', 'preview_user', MessageType.text, Duration(days: 1, hours: 2), body: 'Kak, boleh nego jadi 130 ribu?'),
      DummyChatMessage('t3', 'preview_user', MessageType.offer, Duration(days: 1, hours: 2), body: 'Rp130.000', offerId: 'o2'),
      DummyChatMessage('t4', 'budi_santoso', MessageType.text, Duration(days: 1, hours: 1), body: 'Boleh, deal. COD di perpustakaan ya.'),
      DummyChatMessage('t5', null, MessageType.system, Duration(days: 1, hours: 1), body: 'Harga disepakati Rp130.000', kind: 'agreed'),
    ],
    offers: [
      DummyOffer(id: 'o2', from: 'preview_user', price: 130000, status: OfferStatus.accepted, ago: Duration(days: 1, hours: 2), expiresInHours: -1, meetInHours: 1),
    ],
  ),
  DummyMarketChat(
    id: 'c3',
    productId: 'm3',
    buyer: 'maya_lestari',
    seller: 'rian_pratama',
    status: MarketChatStatus.negotiating,
    lastAgo: Duration(hours: 5),
    messages: [
      DummyChatMessage('u1', null, MessageType.system, Duration(hours: 6), body: _start),
      DummyChatMessage('u2', 'maya_lestari', MessageType.text, Duration(hours: 5), body: 'Bukunya masih segel, kak?', unread: true),
    ],
  ),
  DummyMarketChat(
    id: 'c4',
    productId: 'm5',
    buyer: 'ilham_r',
    seller: 'fajar_k',
    status: MarketChatStatus.negotiating,
    lastAgo: Duration(hours: 1),
    messages: [
      DummyChatMessage('v1', null, MessageType.system, Duration(hours: 4), body: _start),
      DummyChatMessage('v2', 'ilham_r', MessageType.text, Duration(hours: 3), body: 'Kak, bisa COD hari Jumat? Baterainya masih awet?'),
      DummyChatMessage('v3', 'fajar_k', MessageType.text, Duration(hours: 2), body: 'Bisa kak, baterai sekitar 3 jam pemakaian normal.'),
      DummyChatMessage('v4', 'ilham_r', MessageType.offer, Duration(hours: 1), body: 'Rp4.000.000', offerId: 'o4', unread: true),
    ],
    offers: [
      DummyOffer(id: 'o4', from: 'ilham_r', price: 4000000, status: OfferStatus.pending, ago: Duration(hours: 1), place: 'Lobby Gedung Utama'),
    ],
  ),
  // Admin menyelidiki penjual yang dilaporkan penipuan (barang m7).
  DummyMarketChat(
    id: 'c5',
    productId: 'm7',
    buyer: 'admin',
    seller: 'jualcepat88',
    status: MarketChatStatus.negotiating,
    lastAgo: Duration(hours: 4),
    messages: [
      DummyChatMessage('w1', null, MessageType.system, Duration(hours: 5), body: _start),
      DummyChatMessage('w2', 'admin', MessageType.text, Duration(hours: 4, minutes: 30), body: 'Halo, laptopnya masih ada? Bisa COD di kampus?'),
      DummyChatMessage('w3', 'jualcepat88', MessageType.text, Duration(hours: 4), body: 'Ada kak. DP transfer Rp500.000 dulu ya buat booking, nanti barang diantar.', unread: true),
    ],
  ),
  // Rina menanyakan buku akuntansi ke Dina? Tidak: ke dirinya sendiri tidak
  // mungkin, jadi Rina membeli kipas dari Ilham.
  DummyMarketChat(
    id: 'c6',
    productId: 'm15',
    buyer: 'rina_putri',
    seller: 'ilham_r',
    status: MarketChatStatus.sold,
    lastAgo: Duration(days: 2),
    agreedPrice: 40000,
    place: 'Kantin',
    messages: [
      DummyChatMessage('x1', null, MessageType.system, Duration(days: 4), body: _start),
      DummyChatMessage('x2', 'rina_putri', MessageType.text, Duration(days: 4), body: 'Kak, kipasnya boleh 40 ribu?'),
      DummyChatMessage('x3', 'ilham_r', MessageType.text, Duration(days: 3, hours: 20), body: 'Boleh, ketemu di kantin ya.'),
      DummyChatMessage('x4', null, MessageType.system, Duration(days: 2), body: 'Barang terjual seharga Rp40.000. Terima kasih!', kind: 'sold'),
    ],
    offers: [
      DummyOffer(id: 'o6', from: 'rina_putri', price: 40000, status: OfferStatus.accepted, ago: Duration(days: 4), expiresInHours: -1, meetInHours: -48, place: 'Kantin'),
    ],
  ),
];
