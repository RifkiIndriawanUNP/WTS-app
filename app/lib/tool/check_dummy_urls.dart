// Memeriksa semua URL gambar di lib/dummy/*.dart (avatar, postingan, Market).
//
// Jalankan dari akar proyek:
//   dart run tool/check_dummy_urls.dart
// atau dengan folder lain:
//   dart run tool/check_dummy_urls.dart path/ke/dummy
//
// Keluar dengan kode 1 bila ada URL yang gagal dimuat / bukan gambar.
import 'dart:io';

const _hosts = ['picsum.photos', 'wikimedia.org', 'unsplash.com'];

Future<String?> _check(HttpClient client, String url) async {
  try {
    final req = await client.getUrl(Uri.parse(url));
    // Wikimedia meminta User-Agent yang jelas.
    req.headers.set(
      HttpHeaders.userAgentHeader,
      'WtsDummyUrlChecker/1.0 (alat pengembangan lokal)',
    );
    req.followRedirects = true;
    req.maxRedirects = 5;
    final res = await req.close();
    final type = res.headers.contentType?.mimeType ?? '';
    await res.drain<void>();
    if (res.statusCode != 200) {
      return 'HTTP ${res.statusCode}';
    }
    if (!type.startsWith('image/')) {
      return 'bukan gambar ($type)';
    }
    return null;
  } on Object catch (e) {
    return 'error: $e';
  }
}

Future<void> main(List<String> args) async {
  final dir = Directory(args.isNotEmpty ? args.first : 'lib/dummy');
  if (!dir.existsSync()) {
    stderr.writeln('Folder tidak ditemukan: ${dir.path}');
    exit(2);
  }
  final re = RegExp(r"https?://[^'\s]+");
  final urls = <String>{};
  for (final f in dir.listSync().whereType<File>()) {
    if (!f.path.endsWith('.dart')) continue;
    for (final m in re.allMatches(f.readAsStringSync())) {
      final u = m.group(0)!;
      if (_hosts.any(u.contains)) urls.add(u);
    }
  }
  stdout.writeln('Memeriksa ${urls.length} URL gambar...');

  final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
  final queue = urls.toList();
  final failures = <String, String>{};
  Future<void> worker() async {
    while (queue.isNotEmpty) {
      final u = queue.removeLast();
      final err = await _check(client, u);
      if (err != null) failures[u] = err;
    }
  }

  await Future.wait([for (var i = 0; i < 4; i++) worker()]);
  client.close();

  if (failures.isEmpty) {
    stdout.writeln('Semua URL OK.');
    return;
  }
  stdout.writeln('${failures.length} URL bermasalah:');
  failures.forEach((u, e) => stdout.writeln('  [$e] $u'));
  exit(1);
}
