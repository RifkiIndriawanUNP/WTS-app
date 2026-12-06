import 'dart:math' as math;

import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Status navigasi bawah: `true` = menyusut jadi lingkaran (saat halaman
/// di-scroll ke bawah), `false` = kapsul penuh.
///
/// Halaman mana pun boleh mengubahnya lewat [NavCollapsedNotifier.set]
/// (saat ini dipakai Home, Profil, dan Market). MainShell yang menggambar
/// animasinya; tombol aksi di atas navbar (mis. tombol buat postingan)
/// ikut bergeser ke bawah lewat [navFabBottom].
class NavCollapsedNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool value) {
    if (state != value) {
      state = value;
    }
  }
}

final navCollapsedProvider = NotifierProvider<NavCollapsedNotifier, bool>(
  NavCollapsedNotifier.new,
);

// Ukuran disesuaikan dengan skala UI baru (lebih ringkas, ala app sosial).
const double kNavHeight = 56;
const double kNavCircle = 48;
const double kNavSideGap = 16;
const double kNavCollapsedLeft = 20;

/// Jarak dasar kapsul navigasi dari tepi bawah layar.
double navBottomGap(BuildContext context) =>
    10 + MediaQuery.paddingOf(context).bottom;

/// Jarak bawah lingkaran saat menyusut: pusatnya sejajar dengan pusat kapsul.
double navCircleBottom(BuildContext context) =>
    navBottomGap(context) + (kNavHeight - kNavCircle) / 2;

/// Jarak bawah tombol aksi yang melayang DI ATAS navbar.
///
/// Navbar penuh: tombol berada [gap] di atas kapsul. Navbar menyusut: tombol
/// turun sejajar dengan lingkaran (pusat keduanya sama), jadi tidak ada ruang
/// kosong di bawahnya.
double navFabBottom(
  BuildContext context, {
  required bool collapsed,
  double fabSize = 52,
  double gap = 12,
}) {
  if (collapsed) {
    return navCircleBottom(context) + (kNavCircle - fabSize) / 2;
  }
  return navBottomGap(context) + kNavHeight + gap;
}

/// ATURAN TUNGGAL untuk semua halaman: jari menggulir ke bawah (konten naik)
/// -> navbar menyusut; menggulir ke atas -> navbar kembali penuh. Tanpa
/// ambang posisi, jadi tidak perlu sampai ke paling atas.
void applyNavScrollDirection(WidgetRef ref, ScrollDirection direction) {
  final nav = ref.read(navCollapsedProvider.notifier);
  switch (direction) {
    case ScrollDirection.reverse:
      nav.set(true);
    case ScrollDirection.forward:
      nav.set(false);
    case ScrollDirection.idle:
      break;
  }
}

/// Membungkus area yang bisa di-scroll agar mengikuti
/// [applyNavScrollDirection].
class NavCollapseOnScroll extends ConsumerWidget {
  const NavCollapseOnScroll({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return NotificationListener<UserScrollNotification>(
      onNotification: (n) {
        if (n.depth == 0 && n.metrics.axis == Axis.vertical) {
          applyNavScrollDirection(ref, n.direction);
        }
        return false;
      },
      child: child,
    );
  }
}

/// Menghitung halaman penuh yang di-push DI ATAS sebuah tab (mis. Pengaturan,
/// detail postingan). Selama [depth] > 0 MainShell menyembunyikan navbar dan
/// membiarkan halaman itu menutupi layar sampai ke status bar.
/// Hanya `PageRoute` yang dihitung (dialog, bottom sheet, popup tidak).
class BranchDepthObserver extends NavigatorObserver {
  final ValueNotifier<int> depth = ValueNotifier<int>(0);

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PageRoute && previousRoute != null) {
      depth.value++;
    }
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PageRoute) {
      depth.value = math.max(0, depth.value - 1);
    }
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PageRoute) {
      depth.value = math.max(0, depth.value - 1);
    }
  }
}

/// Ruang kosong di bawah daftar agar tidak tertutup navigasi bawah melayang.
/// Pakai ini sebagai padding bawah SEMUA konten tab yang bisa di-scroll
/// (termasuk tampilan kosong/error), bukan angka tetap.
double navSpace(BuildContext context) =>
    96 + MediaQuery.paddingOf(context).bottom;

/// Seperti [navSpace], tetapi juga melewati tombol aksi yang melayang di atas
/// navbar (lihat [navFabBottom]). Pakai untuk tab yang punya FAB (Home,
/// Market, Chat) supaya item terakhir tidak tertutup navbar maupun FAB.
double navFabSpace(
  BuildContext context, {
  double fabSize = 52,
  double gap = 16,
}) => navBottomGap(context) + kNavHeight + gap + fabSize + 16;
