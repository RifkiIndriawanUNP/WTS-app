import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Error yang sudah ramah pengguna. Tangkap error Supabase lalu ubah dengan mapError().
class Failure implements Exception {
  const Failure(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => message;
}

/// Kode error: Analisis_Backend_WTS bab 11.
const _messages = <String, String>{
  // Akun / umum
  'account_inactive': 'Akunmu sedang ditangguhkan atau tidak aktif.',
  'account_muted': 'Akunmu sedang dibisukan moderator, jadi belum bisa posting atau berkomentar.',
  'account_not_deletable': 'Akun ini tidak bisa dihapus.',
  'forbidden': 'Kamu tidak punya akses.',
  'admin_only': 'Hanya admin yang bisa melakukan ini.',
  'not_found': 'Data tidak ditemukan.',
  'user_not_found': 'Pengguna tidak ditemukan.',
  'own_content': 'Kamu tidak bisa menindak dirimu sendiri.',
  'invalid_state': 'Aksi tidak valid pada status saat ini.',
  'invalid_action': 'Aksi tidak valid.',
  'invalid_target': 'Sasaran aksi tidak valid.',
  'blocked': 'Tidak dapat melakukan aksi ini.',
  'rate_limit_exceeded': 'Terlalu sering. Coba lagi sebentar lagi.',
  'immutable_columns': 'Bagian ini tidak bisa diubah.',
  // Auth & profil
  'email_domain_not_allowed': 'Gunakan email kampus @nusaputra.ac.id.',
  'email_banned': 'Email ini tidak dapat digunakan.',
  'username_change_too_soon': 'Username hanya bisa diganti 30 hari sekali.',
  // Postingan & komentar
  'tags_required': 'Pilih minimal satu tag.',
  'invalid_tag': 'Tag tidak tersedia.',
  'invalid_duration': 'Durasi tidak valid.',
  'too_many_images': 'Gambar terlalu banyak.',
  'too_many_post_tags': 'Maksimal 2 tag.',
  'too_many_post_images': 'Maksimal 5 gambar.',
  'invalid_link': 'Tautan tidak valid.',
  'invalid_expiry': 'Batas waktu tidak valid.',
  'invalid_status': 'Status tidak valid.',
  'content_hidden': 'Konten ini sedang disembunyikan.',
  'edit_window_closed': 'Waktu untuk mengedit sudah habis.',
  'too_late_to_restore': 'Sudah terlambat untuk memulihkan.',
  'cannot_vote_own_content': 'Tidak bisa vote konten sendiri.',
  'invalid_parent': 'Komentar yang dibalas tidak tersedia.',
  'max_depth': 'Balasan sudah mencapai batas kedalaman.',
  // Produk
  'too_many_active_products': 'Maksimal 20 produk aktif.',
  'images_required': 'Tambahkan minimal satu gambar.',
  'too_many_product_tags': 'Maksimal 2 tag produk.',
  'too_many_product_images': 'Maksimal 10 gambar.',
  'max_extensions': 'Batas perpanjangan sudah habis.',
  'not_editable': 'Produk ini tidak bisa diubah.',
  'price_locked_while_booked': 'Harga terkunci selama produk dipesan.',
  'price_required': 'Isi harga produk.',
  'free_price_must_be_zero': 'Barang gratis harus berharga 0.',
  'invalid_image_path': 'Gambar tidak valid.',
  'image_not_owned': 'Gambar ini bukan milikmu.',
  // Chat
  'dm_disabled': 'Pengguna ini menonaktifkan pesan.',
  'empty_message': 'Pesan masih kosong.',
  'invalid_image': 'Gambar tidak valid.',
  'invalid_location': 'Lokasi tidak valid.',
  'invalid_phone': 'Nomor telepon tidak valid.',
  'product_unavailable': 'Produk tidak tersedia.',
  'product_not_available': 'Produk tidak tersedia.',
  'own_product': 'Ini produkmu sendiri.',
  'pending_offer_exists': 'Masih ada tawaran yang menunggu jawaban.',
  'product_booked': 'Produk sudah dipesan pembeli lain.',
  'invalid_price': 'Harga tidak valid.',
  'invalid_step': 'Urutan langkah tidak sesuai.',
  'invalid_chat': 'Chat tidak valid.',
  'free_no_counter': 'Barang gratis tidak bisa ditawar balik.',
  'only_buyer_can_request_free': 'Hanya pembeli yang bisa meminta barang.',
  'invalid_meetup_time': 'Pilih waktu dalam 14 hari ke depan.',
  'too_early': 'Belum waktunya. Tombol Berangkat aktif 3 jam sebelum jadwal.',
  'invalid_meetup_place': 'Titik temu tidak tersedia. Pilih titik temu lain.',
  'invalid_meetup_note': 'Catatan terlalu panjang (maksimal 200 karakter).',
  // Laporan & banding
  'target_not_found': 'Konten yang dilaporkan tidak ditemukan.',
  'cannot_report_self': 'Tidak bisa melaporkan diri sendiri.',
  'report_not_pending': 'Laporan ini sudah ditangani.',
  'not_chat_member': 'Kamu bukan anggota chat ini.',
  'appeal_pending': 'Bandingmu masih ditinjau.',
};

/// Kode SQLSTATE dari Postgres (bukan pesan teks).
const _sqlStates = <String, Failure>{
  '23505': Failure('already_exists', 'Data ini sudah ada.'),
  '23514': Failure('invalid_data', 'Data tidak sah. Periksa isianmu.'),
  '42501': Failure('forbidden', 'Kamu tidak punya akses.'),
};

Failure mapError(Object error) {
  // Hanya saat debug: tampilkan galat asli di konsol (F12 pada web) agar mudah dilacak.
  if (kDebugMode) debugPrint('[WTS] mapError ${error.runtimeType}: $error');
  if (error is PostgrestException) {
    final code = error.message;
    final message = _messages[code];
    if (message != null) return Failure(code, message);
    return _sqlStates[error.code] ??
        Failure(code, 'Terjadi kesalahan. Coba lagi.');
  }
  if (error is AuthException) {
    // Trigger pada auth.users muncul di sini; perlu diuji di cloud (bab 14.1).
    for (final code in const ['email_domain_not_allowed', 'email_banned']) {
      if (error.message.contains(code)) {
        return Failure(code, _messages[code]!);
      }
    }
    return const Failure('auth', 'Gagal masuk. Coba lagi.');
  }
  return const Failure(
    'unknown',
    'Terjadi kesalahan. Periksa koneksi internet.',
  );
}
