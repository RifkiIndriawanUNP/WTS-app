import 'dart:typed_data';

import 'package:wts/core/utils/format.dart';

enum ListingType { sell, rent, free }

enum ItemCondition { brandNew, used }

enum ProductStatus { available, booked, sold }

/// Kategori = tag produk di database (tabel `tags`, scope 'product', lihat
/// supabase/seed.sql). Nama harus sama persis; repo Supabase memetakannya ke id.
const kProductCategories = <String>[
  'Buku/Modul',
  'Alat Praktikum',
  'IoT',
  'Laptop & Aksesoris',
  'Elektronik',
  'ATK',
  'Perlengkapan Kos',
  'Pakaian/Almamater',
  'Jasa',
  'Lainnya',
];

const kRentUnits = <String>['hari', 'minggu', 'bulan', 'semester'];

/// Titik temu COD = tabel `meeting_points` (supabase/seed.sql, sudah final).
const kMeetingPoints = <String>[
  'Lobby Gedung Utama',
  'Perpustakaan',
  'Kantin',
  'Dekat Pos Satpam',
  'Luar Kampus',
];

class Product {
  const Product({
    required this.id,
    required this.title,
    required this.description,
    required this.price,
    required this.listingType,
    required this.condition,
    required this.category,
    required this.meetingPoint,
    required this.sellerId,
    required this.createdAt,
    required this.expiresAt,
    this.rentUnit,
    this.deposit,
    this.defectNote,
    this.usageNote,
    this.negotiable = true,
    this.imageCount = 1,
    this.imageUrls = const [],
    this.thumbUrls = const [],
    this.photoBytesList = const [],
    this.status = ProductStatus.available,
    this.extensionCount = 0,
    this.hidden = false,
    this.saveCount = 0,
    this.savedByMe = false,
  });

  final String id;
  final String title;
  final String description;
  final int price;
  final ListingType listingType;
  final ItemCondition condition;
  final String category;
  final String meetingPoint;
  final String sellerId;
  final DateTime createdAt;
  final DateTime expiresAt;
  final String? rentUnit;
  final int? deposit;
  final String? defectNote;

  /// Catatan pemakaian (opsional, maks 100 karakter), mis. "Dipakai 1 semester".
  final String? usageNote;
  final bool negotiable;
  final int imageCount;
  final List<String> imageUrls;

  /// Thumbnail untuk grid (sejajar dengan [imageUrls]; kosong = pakai gambar penuh).
  final List<String> thumbUrls;
  final List<Uint8List> photoBytesList;
  final ProductStatus status;
  final int extensionCount;

  /// Diturunkan (takedown) moderator: tidak tampil di Market sampai
  /// dipulihkan lewat antrean moderasi.
  final bool hidden;

  /// Jumlah pengguna yang menyimpan (love), dari server.
  final int saveCount;

  /// Apakah love-ku sudah terhitung di [saveCount] saat data dimuat.
  final bool savedByMe;

  /// Jumlah love yang ditampilkan; [savedNow] = status love-ku saat ini.
  int loveCount(bool savedNow) {
    final n = saveCount - (savedByMe ? 1 : 0) + (savedNow ? 1 : 0);
    return n < 0 ? 0 : n;
  }

  bool get isRent => listingType == ListingType.rent;
  bool get isFree => listingType == ListingType.free;

  /// Label jenis di kartu: Dijual / Disewakan / Gratis.
  String get kindLabel => isRent ? 'Disewakan' : (isFree ? 'Gratis' : 'Dijual');

  /// Kategori yang ditampilkan (sama dengan tag di database).
  String get categoryLabel => category;
  bool get isUsed => condition == ItemCondition.used;
  bool get isSold => status == ProductStatus.sold;

  String get priceLabel => isFree
      ? 'Gratis'
      : (isRent ? '${formatRp(price)} /$rentUnit' : formatRp(price));

  String get statusLabel {
    switch (status) {
      case ProductStatus.available:
        return 'Tersedia';
      case ProductStatus.booked:
        return 'Dipesan';
      case ProductStatus.sold:
        return isRent ? 'Disewa' : 'Terjual';
    }
  }

  int get seed => id.codeUnits.fold<int>(0, (a, b) => a + b);

  Product copyWith({
    ProductStatus? status,
    DateTime? expiresAt,
    int? extensionCount,
    List<String>? imageUrls,
    List<Uint8List>? photoBytesList,
    bool? hidden,
  }) {
    return Product(
      id: id,
      title: title,
      description: description,
      price: price,
      listingType: listingType,
      condition: condition,
      category: category,
      meetingPoint: meetingPoint,
      sellerId: sellerId,
      createdAt: createdAt,
      expiresAt: expiresAt ?? this.expiresAt,
      rentUnit: rentUnit,
      deposit: deposit,
      defectNote: defectNote,
      usageNote: usageNote,
      negotiable: negotiable,
      imageCount: imageCount,
      thumbUrls: thumbUrls,
      imageUrls: imageUrls ?? this.imageUrls,
      photoBytesList: photoBytesList ?? this.photoBytesList,
      status: status ?? this.status,
      extensionCount: extensionCount ?? this.extensionCount,
      hidden: hidden ?? this.hidden,
      saveCount: saveCount,
      savedByMe: savedByMe,
    );
  }
}

/// Isi formulir "Tambah Barang".
class NewProductInput {
  const NewProductInput({
    required this.title,
    required this.description,
    required this.price,
    required this.listingType,
    required this.condition,
    required this.category,
    required this.meetingPoint,
    required this.imageCount,
    this.imageUrls = const [],
    this.photoBytesList = const [],
    this.rentUnit,
    this.deposit,
    this.defectNote,
    this.usageNote,
    this.negotiable = true,
  });

  final String title;
  final String description;
  final int price;
  final ListingType listingType;
  final ItemCondition condition;
  final String category;
  final String meetingPoint;
  final int imageCount;
  final List<String> imageUrls;
  final List<Uint8List> photoBytesList;
  final String? rentUnit;
  final int? deposit;
  final String? defectNote;
  final String? usageNote;
  final bool negotiable;
}