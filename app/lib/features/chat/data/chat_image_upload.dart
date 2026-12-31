import 'dart:math';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart' as sb;
import 'package:wts/core/supabase/failure.dart';
import 'package:wts/core/utils/image_processor.dart';

/// Unggah gambar chat ke bucket privat `chat-images`.
///
/// Path: `{dm|market}/{chat_id}/{uid}/{uuid}.jpg` (kebijakan storage memeriksa
/// anggota chat dan folder uid; trigger pesan memeriksa awalan path yang sama).
/// Gambar diolah ImageProcessor (JPEG, tanpa EXIF/GPS, sisi terpanjang 1080 px,
/// target <= 250 KB; batas bucket 1 MB).
abstract final class ChatImageUpload {
  static const bucket = 'chat-images';

  /// [meta] dari UI berisi `imageBytes` (Uint8List) dan `imagePath` (path lokal,
  /// hanya untuk repo palsu). Hasil: meta siap insert (`path`, `w`, `h` + sisa
  /// meta seperti balasan) dan [path] untuk pembersihan bila insert gagal.
  static Future<({Map<String, Object?> meta, String path})> upload(
    sb.SupabaseClient client, {
    required String kind,
    required String chatId,
    required String me,
    required Map<String, Object?> meta,
  }) async {
    final raw = meta['imageBytes'];
    if (raw is! Uint8List || !_looksLikeImage(raw)) {
      throw const Failure('invalid_image', 'Gunakan gambar JPG, PNG, atau WebP.');
    }
    if (raw.length > ImageProcessor.maxInputBytes) {
      throw const Failure('image_too_large', 'Ukuran gambar maksimal 12 MB.');
    }
    final ProcessedImage out;
    try {
      out = await ImageProcessor.process(raw);
    } on FormatException {
      throw const Failure('invalid_image', 'Gambar tidak bisa dibaca.');
    }
    final path = '$kind/$chatId/$me/${_uuid()}.jpg';
    try {
      await client.storage
          .from(bucket)
          .uploadBinary(
            path,
            out.full,
            fileOptions: const sb.FileOptions(contentType: 'image/jpeg'),
          );
    } on sb.StorageException catch (e) {
      final denied = e.statusCode == '403' || e.statusCode == '401';
      throw Failure(
        denied ? 'forbidden' : 'upload_failed',
        denied
            ? 'Kamu tidak punya akses.'
            : 'Gagal mengunggah gambar. Coba lagi.',
      );
    }
    final clean = Map<String, Object?>.from(meta)
      ..remove('imageBytes')
      ..remove('imagePath')
      ..['path'] = path
      ..['w'] = out.width
      ..['h'] = out.height;
    return (meta: clean, path: path);
  }

  /// Hapus berkas yang sudah terunggah tetapi pesannya gagal disimpan.
  static Future<void> discard(sb.SupabaseClient client, String path) async {
    try {
      await client.storage.from(bucket).remove([path]);
    } catch (_) {
      // dibersihkan job_sweep_orphans
    }
  }

  static bool _looksLikeImage(Uint8List b) {
    if (b.length <= 12) return false;
    if (b[0] == 0xFF && b[1] == 0xD8) return true; // jpeg
    if (b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E && b[3] == 0x47) {
      return true; // png
    }
    return b[0] == 0x52 &&
        b[1] == 0x49 &&
        b[2] == 0x46 &&
        b[3] == 0x46 &&
        b[8] == 0x57 &&
        b[9] == 0x45 &&
        b[10] == 0x42 &&
        b[11] == 0x50; // webp
  }

  static String _uuid() {
    final r = Random.secure();
    final b = List<int>.generate(16, (_) => r.nextInt(256));
    b[6] = (b[6] & 0x0F) | 0x40;
    b[8] = (b[8] & 0x3F) | 0x80;
    String h(int from, int to) => b
        .sublist(from, to)
        .map((x) => x.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${h(0, 4)}-${h(4, 6)}-${h(6, 8)}-${h(8, 10)}-${h(10, 16)}';
  }
}
