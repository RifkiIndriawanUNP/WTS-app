import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wts/core/supabase/supabase_providers.dart';
import 'package:wts/features/chat/data/chat_image_upload.dart';

/// URL bertanda tangan (1 jam) untuk gambar chat di bucket privat
/// `chat-images`. Disimpan 30 menit agar gelembung yang di-scroll tidak
/// meminta ulang, lalu dibuat baru (URL lama kedaluwarsa).
final chatImageUrlProvider = FutureProvider.autoDispose.family<String, String>((
  ref,
  path,
) async {
  final link = ref.keepAlive();
  final timer = Timer(const Duration(minutes: 30), link.close);
  ref.onDispose(timer.cancel);
  return ref
      .watch(supabaseProvider)
      .storage
      .from(ChatImageUpload.bucket)
      .createSignedUrl(path, 3600);
});
