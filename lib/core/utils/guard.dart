import 'package:flutter/material.dart';
import 'package:wts/core/supabase/failure.dart';
import 'package:wts/shared/widgets/app_ui.dart' show showSnack;

// showSnack satu-satunya ada di app_ui.dart; diekspor ulang agar fitur yang
// hanya mengimpor guard.dart tetap bisa memakainya.
export 'package:wts/shared/widgets/app_ui.dart' show showSnack;

/// Jalankan aksi; jika gagal tampilkan pesan ramah (Failure.message).
Future<T?> guarded<T>(BuildContext context, Future<T> Function() action) async {
  try {
    return await action();
  } on Failure catch (e) {
    if (context.mounted) showSnack(context, e.message);
  } catch (_) {
    if (context.mounted) {
      showSnack(context, 'Terjadi kesalahan. Coba lagi.');
    }
  }
  return null;
}
