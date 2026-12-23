import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/profile/presentation/providers/profile_settings_providers.dart';

/// Mode gelap untuk seluruh aplikasi.
///
/// Palet UI di kode ditulis dengan ratusan warna terang yang tetap (putih,
/// biru muda, abu). Alih-alih menulis ulang semuanya satu per satu, warna
/// hasil render diubah satu kali di sini: terang menjadi gelap dengan
/// kecerahan dibalik tetapi corak (hue) dijaga, sehingga putih menjadi biru
/// navy gelap (#0B1224), teks navy menjadi putih kebiruan, dan biru merek
/// tetap biru. Hasilnya meniru desain mode gelap di dokum.
///
/// Gambar (foto, avatar, maskot, banner) tidak boleh ikut berubah warna, jadi
/// dibungkus [Undarken] yang membalik efeknya.
class DarkModeFilter extends StatelessWidget {
  const DarkModeFilter({super.key, required this.dark, required this.child});

  final bool dark;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!dark) return child;
    return ColorFiltered(colorFilter: kDarkFilter, child: child);
  }
}

/// Membalik [DarkModeFilter] untuk bagian yang warnanya harus asli (gambar).
/// Aman dipakai saat mode terang: tidak melakukan apa pun.
class Undarken extends StatelessWidget {
  const Undarken({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!DarkModeScope.of(context)) return child;
    return ColorFiltered(colorFilter: kUndarkFilter, child: child);
  }
}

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

/// Terang -> gelap. Putih menjadi #0B1224, hitam menjadi hampir putih,
/// corak dipertahankan (invert + putar hue 180 derajat).
const ColorFilter kDarkFilter = ColorFilter.matrix(<double>[
  0.5263, -1.3111, -0.1320, 0, 244.8, //
  -0.3789, -0.3824, -0.1281, 0, 244.8, //
  -0.3488, -1.1709, 0.7009, 0, 244.8, //
  0, 0, 0, 1, 0, //
]);

/// Kebalikan [kDarkFilter] (dipakai untuk gambar).
const ColorFilter kUndarkFilter = ColorFilter.matrix(<double>[
  0.6260, -1.6078, -0.1759, 0, 283.38, //
  -0.4646, -0.4835, -0.1759, 0, 275.14, //
  -0.4646, -1.6078, 1.0454, 0, 251.42, //
  0, 0, 0, 1, 0, //
]);

/// Menentukan apakah tampilan gelap aktif dari pilihan Tema di Pengaturan
/// (Terang / Gelap / Sistem) dan membungkus seluruh aplikasi dengan filter
/// mode gelap (lihat core/theme/dark_filter.dart).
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
  return DarkModeScope(
    dark: dark,
    child: DarkModeFilter(
      dark: dark,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        child: content,
      ),
    ),
  );
}
