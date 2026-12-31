import 'package:supabase_flutter/supabase_flutter.dart';

/// Foto profil disimpan sebagai PATH di database ({uid}/avatar-xxx.jpg).
/// Bucket `avatars` publik, jadi URL-nya bisa dibentuk tanpa permintaan jaringan.
/// Path kosong -> null; yang sudah berupa URL dibiarkan.
String? avatarUrl(SupabaseClient client, String? path) {
  if (path == null || path.isEmpty) return null;
  if (path.startsWith('http')) return path;
  return client.storage.from('avatars').getPublicUrl(path);
}

/// Kebalikan [avatarUrl]: ambil path dari URL publik bucket avatars (atau null
/// bila bukan URL bucket itu).
String? avatarPathFromUrl(String url) {
  const marker = '/object/public/avatars/';
  final i = url.indexOf(marker);
  if (i < 0) return null;
  return Uri.decodeComponent(url.substring(i + marker.length).split('?').first);
}
