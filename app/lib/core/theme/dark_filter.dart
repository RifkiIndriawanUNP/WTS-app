import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_theme.dart';
import 'dark_palette.dart';
import '../../features/profile/presentation/providers/profile_settings_providers.dart';

/// Menyebarkan status gelap/terang ke bawah pohon widget.
class DarkModeScope extends InheritedWidget {
  const DarkModeScope({super.key, required this.dark, required super.child});

  final bool dark;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DarkModeScope>()?.dark ??
      false;

  @override
  bool updateShouldNotify(DarkModeScope oldWidget) => dark != oldWidget.dark;
}

/// Menentukan apakah tampilan gelap aktif dari pilihan Tema di Pengaturan
/// (Terang / Gelap / Sistem), lalu memasang tema dan palet yang sesuai
/// (lihat core/theme/dark_palette.dart).
Widget buildWithThemeMode(
  BuildContext context,
  WidgetRef ref,
  Widget content,
) {
  final pref = ref.watch(themePrefProvider);
  final dark =
      pref == ThemePref.dark ||
      (pref == ThemePref.system &&
          MediaQuery.platformBrightnessOf(context) == Brightness.dark);
  AppDark.on = dark;
  return DarkModeScope(
    dark: dark,
    child: _RepaintOnModeChange(
      dark: dark,
      child: Theme(
        data: dark ? AppTheme.dark() : AppTheme.light(),
        child: AnnotatedRegion<SystemUiOverlayStyle>(
          value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
          child: content,
        ),
      ),
    ),
  );
}

/// Banyak widget membaca [AppDark] langsung (bukan lewat InheritedWidget),
/// termasuk widget `const`. Saat mode berganti, seluruh turunan ditandai
/// perlu dibangun ulang; state dan tumpukan halaman tetap utuh.
class _RepaintOnModeChange extends StatefulWidget {
  const _RepaintOnModeChange({required this.dark, required this.child});

  final bool dark;
  final Widget child;

  @override
  State<_RepaintOnModeChange> createState() => _RepaintOnModeChangeState();
}

class _RepaintOnModeChangeState extends State<_RepaintOnModeChange> {
  @override
  void didUpdateWidget(_RepaintOnModeChange oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.dark == widget.dark) return;
    // Penelusuran turunan dilarang selama build, jadi ditunda sampai frame
    // ini selesai.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      void markAll(Element element) {
        element.markNeedsBuild();
        element.visitChildren(markAll);
      }

      context.visitChildElements(markAll);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
