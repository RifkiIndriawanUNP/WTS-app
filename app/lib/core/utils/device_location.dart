import 'dart:async';

import 'package:geolocator/geolocator.dart';

/// Lokasi tidak bisa didapat; [message] ramah pengguna.
class LocationUnavailable implements Exception {
  const LocationUnavailable(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Posisi perangkat SEKALI (bukan pelacakan). Meminta izin bila perlu.
/// Melempar [LocationUnavailable] bila GPS mati, izin ditolak, atau waktu habis.
/// Koordinat dibulatkan 5 desimal (~1 m).
Future<({double lat, double lng})> currentDeviceLocation() async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationUnavailable(
        'Lokasi perangkat mati. Aktifkan lokasi lalu coba lagi.',
      );
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const LocationUnavailable('Izin lokasi ditolak.');
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationUnavailable(
        'Izin lokasi diblokir. Aktifkan di pengaturan aplikasi lalu coba lagi.',
      );
    }
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
    double r(double v) => (v * 100000).roundToDouble() / 100000;
    return (lat: r(pos.latitude), lng: r(pos.longitude));
  } on LocationUnavailable {
    rethrow;
  } on TimeoutException {
    throw const LocationUnavailable(
      'Lokasi belum didapat. Pindah ke tempat terbuka lalu coba lagi.',
    );
  } catch (_) {
    throw const LocationUnavailable('Gagal mengambil lokasi. Coba lagi.');
  }
}
