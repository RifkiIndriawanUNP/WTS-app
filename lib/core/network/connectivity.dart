// Pemeriksa koneksi internet lintas platform (tanpa paket tambahan).
// Web memakai navigator.onLine; Android/iOS/desktop memeriksa DNS berkala.
export 'connectivity_stub.dart'
    if (dart.library.js_interop) 'connectivity_web.dart'
    if (dart.library.io) 'connectivity_io.dart';
