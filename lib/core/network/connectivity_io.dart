import 'dart:async';
import 'dart:io';

/// Memeriksa apakah internet benar-benar bisa dijangkau (bukan sekadar
/// Wi-Fi tersambung).
Future<bool> checkOnline() async {
  try {
    final r = await InternetAddress.lookup('example.com')
        .timeout(const Duration(seconds: 3));
    return r.isNotEmpty && r.first.rawAddress.isNotEmpty;
  } on Object {
    return false;
  }
}

/// Mengirim nilai baru hanya saat status berubah; cek tiap 4 detik.
Stream<bool> onlineChanges() async* {
  bool? last;
  while (true) {
    final now = await checkOnline();
    if (now != last) {
      last = now;
      yield now;
    }
    await Future<void>.delayed(const Duration(seconds: 4));
  }
}
