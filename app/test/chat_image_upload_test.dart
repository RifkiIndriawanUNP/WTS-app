import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;
import 'package:wts/core/supabase/failure.dart';
import 'package:wts/features/chat/data/chat_image_upload.dart';

Matcher _failure(String code) =>
    isA<Failure>().having((f) => f.code, 'code', code);

void main() {
  // Client hanya dibuat; semua kasus di bawah gagal SEBELUM menyentuh jaringan.
  final client = sb.SupabaseClient('http://127.0.0.1:54321', 'anon-key-test');

  Future<void> run(Map<String, Object?> meta) => ChatImageUpload.upload(
    client,
    kind: 'dm',
    chatId: 'c1',
    me: 'u1',
    meta: meta,
  );

  test('tanpa bytes ditolak', () {
    expect(run({'imagePath': '/tmp/x.jpg'}), throwsA(_failure('invalid_image')));
  });

  test('bukan gambar (isi teks) ditolak', () {
    final bytes = Uint8List.fromList(List<int>.filled(64, 65));
    expect(run({'imageBytes': bytes}), throwsA(_failure('invalid_image')));
  });

  test('terlalu kecil untuk gambar ditolak', () {
    expect(
      run({'imageBytes': Uint8List.fromList([0xFF, 0xD8, 1, 2])}),
      throwsA(_failure('invalid_image')),
    );
  });
}
