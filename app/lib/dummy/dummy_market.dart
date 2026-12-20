import '../features/market/domain/product.dart';
import 'dummy_market_extra.dart';

/// Barang Market contoh. Penjual = `username` akun di [kDummyAccounts], jadi
/// penjual di Market adalah orang yang sama dengan penulis di Home dan akun di
/// Profil. Id berawalan `m` (dipakai juga oleh laporan moderasi, mis. `m7`).
class DummyProduct {
  const DummyProduct({
    required this.id,
    required this.title,
    required this.price,
    required this.category,
    required this.seller,
    this.imageUrls = const [],
    this.condition = ItemCondition.used,
    this.type = ListingType.sell,
    this.rentUnit,
    this.deposit,
    this.defect,
    this.description,
    this.images = 3,
    this.ageHours = 5,
    this.negotiable = true,
    this.meetingPoint = 'Perpustakaan',
    this.status = ProductStatus.available,
    this.hidden = false,
  });

  final String id;
  final String title;
  final int price;
  final String category;

  /// Username penjual.
  final String seller;
  final List<String> imageUrls;
  final ItemCondition condition;
  final ListingType type;
  final String? rentUnit;
  final int? deposit;
  final String? defect;
  final String? description;
  final int images;
  final int ageHours;
  final bool negotiable;
  final String meetingPoint;
  final ProductStatus status;

  /// Sudah disembunyikan moderasi sejak awal (lihat kasus laporan `m7`).
  final bool hidden;
}

const String _u = '?auto=format&fit=crop&w=800&q=80';

const List<DummyProduct> kDummyProducts = [
  DummyProduct(
    id: 'm1',
    title: 'Paket ESP32 WiFi + Bluetooth Starter Kit IoT',
    price: 145000,
    category: 'IoT',
    seller: 'budi_santoso',
    imageUrls: ['https://images.unsplash.com/photo-1555664424-778a1e5e1b48$_u'],
    defect: 'Kabel jumper kurang 3 buah.',
    description:
        'Starter kit lengkap: ESP32 DevKit, breadboard, kabel jumper, LED, '
        'dan sensor suhu. Masih berfungsi normal, dipakai satu semester untuk '
        'tugas praktikum.',
    images: 4,
    ageHours: 3,
    status: ProductStatus.booked,
  ),
  DummyProduct(
    id: 'm2',
    title: 'Jas Lab Fakultas Teknik Ukuran L',
    price: 60000,
    category: 'Pakaian/Almamater',
    seller: 'maya_lestari',
    imageUrls: ['https://images.unsplash.com/photo-1584556812952-905ffd0c611a$_u'],
    defect: 'Ada noda kecil di lengan kiri.',
    meetingPoint: 'Lobby Gedung Utama',
    images: 2,
    ageHours: 8,
  ),
  DummyProduct(
    id: 'm3',
    title: 'Buku Struktur Data dan Algoritma (Baru)',
    price: 85000,
    category: 'Buku/Modul',
    seller: 'rian_pratama',
    imageUrls: ['https://images.unsplash.com/photo-1544716278-ca5e3f4abd8c$_u'],
    condition: ItemCondition.brandNew,
    images: 2,
    ageHours: 12,
    negotiable: false,
  ),
  DummyProduct(
    id: 'm4',
    title: 'Kalkulator Casio fx-991ID Plus',
    price: 195000,
    category: 'Alat Praktikum',
    seller: 'preview_user',
    imageUrls: ['https://images.unsplash.com/photo-1587145820266-a5951ee6f620$_u'],
    defect: 'Tutup belakang agak longgar.',
    description:
        'Kalkulator scientific, semua tombol normal dan layar jernih. '
        'Cocok untuk kuliah kalkulus dan fisika.',
    images: 3,
    ageHours: 20,
    meetingPoint: 'Kantin',
  ),
  DummyProduct(
    id: 'm5',
    title: 'Laptop ASUS Vivobook 14 Ryzen 5',
    price: 4200000,
    category: 'Laptop & Aksesoris',
    seller: 'fajar_k',
    imageUrls: ['https://images.unsplash.com/photo-1496181133206-80ce9b88a853$_u'],
    defect: 'Baterai tahan sekitar 3 jam.',
    images: 5,
    ageHours: 30,
  ),
  DummyProduct(
    id: 'm6',
    title: 'Proyektor Mini Portable (Sewa)',
    price: 25000,
    category: 'Elektronik',
    seller: 'siti_aisyah',
    imageUrls: ['https://images.unsplash.com/photo-1517694712202-14dd9538aa97$_u'],
    type: ListingType.rent,
    rentUnit: 'hari',
    deposit: 100000,
    defect: 'Remote tidak ada, kontrol lewat tombol di bodi.',
    description:
        'Cocok untuk presentasi kelompok atau nonton bareng acara kampus. '
        'Disewakan oleh panitia acara yang sering dipakai kegiatan.',
    images: 3,
    ageHours: 40,
    meetingPoint: 'Dekat Pos Satpam',
  ),
  // Barang yang dilaporkan penipuan (kasus moderasi `product:m7`): sudah
  // disembunyikan otomatis, tampil lagi bila laporan diabaikan.
  DummyProduct(
    id: 'm7',
    title: 'Laptop gaming bekas, bonus mouse',
    price: 3500000,
    category: 'Laptop & Aksesoris',
    seller: 'jualcepat88',
    imageUrls: [
      'https://picsum.photos/seed/wts-m7-1/800/800',
      'https://picsum.photos/seed/wts-m7-2/800/800',
      'https://picsum.photos/seed/wts-m7-3/800/800',
      'https://picsum.photos/seed/wts-m7-4/800/800',
    ],
    description:
        'Mulus, jarang dipakai. DP transfer dulu Rp500.000 untuk booking, '
        'barang diantar setelah itu.',
    images: 4,
    ageHours: 26,
    hidden: true,
  ),
  DummyProduct(
    id: 'm8',
    title: 'Almamater Nusa Putra Ukuran M',
    price: 70000,
    category: 'Pakaian/Almamater',
    seller: 'preview_user',
    imageUrls: ['https://images.unsplash.com/photo-1521572163474-6864f9cf17ab$_u'],
    defect: 'Kancing paling atas diganti.',
    images: 2,
    ageHours: 60,
  ),
  DummyProduct(
    id: 'm9',
    title: 'Breadboard + Jumper + Resistor Set',
    price: 25000,
    category: 'IoT',
    seller: 'budi_santoso',
    imageUrls: ['https://images.unsplash.com/photo-1518770660439-4636190af475$_u'],
    condition: ItemCondition.brandNew,
    images: 2,
    ageHours: 70,
  ),
  DummyProduct(
    id: 'm10',
    title: 'Mouse Wireless Logitech M185',
    price: 50000,
    category: 'Laptop & Aksesoris',
    seller: 'rian_pratama',
    imageUrls: ['https://images.unsplash.com/photo-1527864550417-7fd91fc51a46$_u'],
    defect: 'Scroll kadang agak seret.',
    images: 2,
    ageHours: 90,
  ),
  DummyProduct(
    id: 'm11',
    title: 'Modul Praktikum Basis Data',
    price: 15000,
    category: 'Buku/Modul',
    seller: 'nadia_putri',
    imageUrls: ['https://images.unsplash.com/photo-1532012197267-da84d127e765$_u'],
    defect: 'Beberapa halaman sudah dicoret pensil.',
    images: 1,
    ageHours: 50,
  ),
  DummyProduct(
    id: 'm12',
    title: 'Pen Tablet Gambar Wacom One (Second)',
    price: 650000,
    category: 'ATK',
    seller: 'dina_kamila',
    imageUrls: [
      'https://picsum.photos/seed/wts-m12-1/800/800',
      'https://picsum.photos/seed/wts-m12-2/800/800',
      'https://picsum.photos/seed/wts-m12-3/800/800',
    ],
    description:
        'Dipakai untuk tugas ilustrasi dan poster satu tahun. Lengkap dengan '
        'pen dan kabel, driver sudah dicek normal.',
    images: 3,
    ageHours: 36,
    meetingPoint: 'Lobby Gedung Utama',
  ),
  DummyProduct(
    id: 'm13',
    title: 'Hoodie Himpunan TI Edisi 2026',
    price: 135000,
    category: 'Pakaian/Almamater',
    seller: 'himpunan_ti',
    imageUrls: [
      'https://picsum.photos/seed/wts-m13-1/800/800',
      'https://picsum.photos/seed/wts-m13-2/800/800',
      'https://picsum.photos/seed/wts-m13-3/800/800',
    ],
    condition: ItemCondition.brandNew,
    description: 'Pre-order angkatan baru, tersedia ukuran S sampai XL.',
    images: 3,
    ageHours: 18,
    negotiable: false,
    meetingPoint: 'Lobby Gedung Utama',
  ),
  DummyProduct(
    id: 'm14',
    title: 'Buku Akuntansi Biaya + Rangkuman Bab 1-4',
    price: 55000,
    category: 'Buku/Modul',
    seller: 'rina_putri',
    imageUrls: [
      'https://picsum.photos/seed/wts-m14-1/800/800',
      'https://picsum.photos/seed/wts-m14-2/800/800',
    ],
    description: 'Buku bersih tanpa coretan, rangkuman dalam bentuk PDF gratis.',
    images: 2,
    ageHours: 44,
  ),
  DummyProduct(
    id: 'm15',
    title: 'Kipas Angin Mini USB untuk Kos',
    price: 45000,
    category: 'Perlengkapan Kos',
    seller: 'ilham_r',
    imageUrls: [
      'https://picsum.photos/seed/wts-m15-1/800/800',
      'https://picsum.photos/seed/wts-m15-2/800/800',
    ],
    images: 2,
    ageHours: 66,
    meetingPoint: 'Kantin',
    status: ProductStatus.sold,
  ),
  DummyProduct(
    id: 'm16',
    title: 'Kaos Panitia BEM Ukuran L (Sisa Stok)',
    price: 40000,
    category: 'Pakaian/Almamater',
    seller: 'bem_nusaputra',
    imageUrls: [
      'https://picsum.photos/seed/wts-m16-1/800/800',
      'https://picsum.photos/seed/wts-m16-2/800/800',
    ],
    condition: ItemCondition.brandNew,
    images: 2,
    ageHours: 100,
    negotiable: false,
    meetingPoint: 'Dekat Pos Satpam',
  ),
  // ---- Barang tambahan (dummy_market_extra.dart) ---------------------------
  ...kExtraDummyProducts,
];

/// Barang yang disimpan (Favorit) per pengguna: username -> id barang.
const Map<String, List<String>> kDummyFavorites = {
  'preview_user': ['m5', 'm3'],
  'nadia_putri': ['m4', 'm9'],
  'rian_pratama': ['m11'],
  'maya_lestari': ['m3', 'm1'],
  'admin': ['m7'],
};
