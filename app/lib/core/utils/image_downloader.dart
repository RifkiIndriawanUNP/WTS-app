
import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart';
import 'package:gal/gal.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart' show XFile;

/// Unduh gambar dari layar penuh. Android/iOS: simpan ke galeri. Web: unduh
/// sebagai berkas. [source] = URL (http/blob) atau path berkas lokal.
abstract final class ImageDownloader {
  /// Mengembalikan pesan singkat untuk ditampilkan ke pengguna.
  static Future<String> save(String source, {String fileName = 'wts'}) async {
    try {
      final bytes = await _bytes(source);
      final kind = _kind(bytes);
      final name = '${fileName}_${DateTime.now().millisecondsSinceEpoch}';
      if (kIsWeb) {
        await FileSaver.instance.saveFile(
          name: name,
          bytes: bytes,
          fileExtension: kind.ext,
          mimeType: kind.mime,
        );
        return 'Gambar diunduh';
      }
      // if (!await Gal.hasAccess()) {
      //   if (!await Gal.requestAccess()) return 'Izin galeri ditolak';
      // }
      await Gal.putImageBytes(bytes);
      return 'Gambar disimpan ke galeri';
    } catch (_) {
      return 'Gagal mengunduh gambar. Coba lagi.';
    }
  }

  static Future<Uint8List> _bytes(String source) async {
    if (source.startsWith('http') || source.startsWith('blob:')) {
      final res = await http.get(Uri.parse(source));
      if (res.statusCode != 200) throw Exception('HTTP ${res.statusCode}');
      return res.bodyBytes;
    }
    return XFile(source).readAsBytes();
  }

  static ({String ext, MimeType mime}) _kind(Uint8List b) {
    if (b.length > 4 && b[0] == 0x89 && b[1] == 0x50) {
      return (ext: 'png', mime: MimeType.png);
    }
    return (ext: 'jpg', mime: MimeType.jpeg);
  }
}
