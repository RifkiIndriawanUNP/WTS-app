import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute;
import 'package:image/image.dart' as img;

/// Hasil olah gambar siap unggah. Semua dalam JPEG tanpa EXIF/GPS.
class ProcessedImage {
  const ProcessedImage({
    required this.full,
    required this.thumb,
    required this.width,
    required this.height,
  });

  final Uint8List full;
  final Uint8List thumb;
  final int width;
  final int height;
}

/// Mengolah gambar: versi penuh dan thumbnail. Encoder mencari kualitas
/// TERTINGGI yang masih muat di batas ukuran, jadi gambar sederhana tetap
/// kecil dan gambar detail tidak dirusak. Re-encode membuang EXIF/lokasi dan
/// menerapkan rotasi. Dart murni (paket `image`): sama di Android dan web.
abstract final class ImageProcessor {
  // Versi penuh: target 100-250 KB.
  static const int fullSide = 1080;
  static const int fullMaxBytes = 250 * 1024;
  static const int fullMaxQuality = 92;

  // Thumbnail (feed/daftar): target 50-100 KB.
  static const int thumbSide = 640;
  static const int thumbMaxBytes = 100 * 1024;
  static const int thumbMaxQuality = 85;

  static const int minQuality = 50;

  /// Batas ukuran file asli yang mau diolah.
  static const int maxInputBytes = 12 * 1024 * 1024;

  /// Melempar [FormatException] bila bukan gambar yang bisa dibaca.
  static Future<ProcessedImage> process(Uint8List bytes) =>
      compute(_process, bytes);

  /// Foto profil: dipotong persegi dari tengah, 384x384, JPEG (~30-60 KB).
  static const int avatarSide = 384;
  static Future<Uint8List> processAvatar(Uint8List bytes) =>
      compute(_processAvatar, bytes);

  /// Sampul profil 2:1, lebar 1200 px, <= 220 KB (batas bucket avatars 256 KB).
  static const int bannerWidth = 1200;
  static const int bannerMaxBytes = 220 * 1024;
  static Future<Uint8List> processBanner(Uint8List bytes) =>
      compute(_processBanner, bytes);
}

Uint8List _processAvatar(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) {
    throw const FormatException('Gambar tidak bisa dibaca');
  }
  final upright = img.bakeOrientation(decoded);
  final side = min(upright.width, upright.height);
  final square = img.copyCrop(
    upright,
    x: (upright.width - side) ~/ 2,
    y: (upright.height - side) ~/ 2,
    width: side,
    height: side,
  );
  final small = side <= ImageProcessor.avatarSide
      ? square
      : img.copyResize(
          square,
          width: ImageProcessor.avatarSide,
          height: ImageProcessor.avatarSide,
          interpolation: img.Interpolation.average,
        );
  return img.encodeJpg(small, quality: 88);
}

/// Sampul profil: dipotong rasio 2:1 dari tengah, lebar <= 1200 px.
Uint8List _processBanner(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) {
    throw const FormatException('Gambar tidak bisa dibaca');
  }
  final upright = img.bakeOrientation(decoded);
  final wide = upright.width >= upright.height * 2;
  final cropH = wide ? upright.height : upright.width ~/ 2;
  final cropW = wide ? upright.height * 2 : upright.width;
  final cropped = img.copyCrop(
    upright,
    x: (upright.width - cropW) ~/ 2,
    y: (upright.height - cropH) ~/ 2,
    width: cropW,
    height: cropH,
  );
  return _encodeUnder(
    _fit(cropped, ImageProcessor.bannerWidth),
    maxBytes: ImageProcessor.bannerMaxBytes,
    maxQuality: 88,
  ).bytes;
}

ProcessedImage _process(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) {
    throw const FormatException('Gambar tidak bisa dibaca');
  }
  final upright = img.bakeOrientation(decoded);
  final full = _encodeUnder(
    _fit(upright, ImageProcessor.fullSide),
    maxBytes: ImageProcessor.fullMaxBytes,
    maxQuality: ImageProcessor.fullMaxQuality,
  );
  final thumb = _encodeUnder(
    _fit(upright, ImageProcessor.thumbSide),
    maxBytes: ImageProcessor.thumbMaxBytes,
    maxQuality: ImageProcessor.thumbMaxQuality,
  );
  return ProcessedImage(
    full: full.bytes,
    thumb: thumb.bytes,
    width: full.width,
    height: full.height,
  );
}

img.Image _fit(img.Image src, int maxSide) {
  if (max(src.width, src.height) <= maxSide) return src;
  return src.width >= src.height
      ? img.copyResize(src,
          width: maxSide, interpolation: img.Interpolation.average)
      : img.copyResize(src,
          height: maxSide, interpolation: img.Interpolation.average);
}

/// Kualitas tertinggi (<= [maxQuality]) yang hasilnya <= [maxBytes]. Bila
/// kualitas minimum pun masih terlalu besar, dimensi dikecilkan 10% lalu
/// diulang.
({Uint8List bytes, int width, int height}) _encodeUnder(
  img.Image src, {
  required int maxBytes,
  required int maxQuality,
}) {
  var image = src;
  while (true) {
    final top = img.encodeJpg(image, quality: maxQuality);
    if (top.length <= maxBytes) {
      return (bytes: top, width: image.width, height: image.height);
    }
    Uint8List? best;
    var lo = ImageProcessor.minQuality;
    var hi = maxQuality - 1;
    while (lo <= hi) {
      final mid = (lo + hi) ~/ 2;
      final b = img.encodeJpg(image, quality: mid);
      if (b.length <= maxBytes) {
        best = b;
        lo = mid + 1;
      } else {
        hi = mid - 1;
      }
    }
    if (best != null) {
      return (bytes: best, width: image.width, height: image.height);
    }
    final w = (image.width * 0.9).round();
    if (w < 200) {
      return (
        bytes: img.encodeJpg(image, quality: ImageProcessor.minQuality),
        width: image.width,
        height: image.height,
      );
    }
    image = img.copyResize(image,
        width: w, interpolation: img.Interpolation.average);
  }
}
