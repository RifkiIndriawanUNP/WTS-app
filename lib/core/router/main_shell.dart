import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/chat/presentation/chat_list_providers.dart';
import '../../features/notifications/presentation/notification_providers.dart';
import '../../core/theme/dark_filter.dart' show DarkModeScope;
import '../../shared/widgets/app_icons.dart';
import '../../shared/widgets/app_ui.dart' show pjs;
import 'app_tabs.dart';
import 'nav_collapse.dart';
import 'package:wts/core/l10n/tr_text.dart';

const _kNavBlue = Color(0xFF2563EB);
const _kNavIdle = Color(0xFF1F2937);
const _kNavSelectedBg = Color(0x8CCFE0FF); // biru kaca ~55%
const _kNavSelectedBorder = Color(0xD9FFFFFF); // putih kaca

// Mode gelap (desain: kapsul abu transparan, tab aktif indigo). Warna ini
// sudah dibalik terhadap filter mode gelap global (lihat dark_filter.dart),
// sehingga yang tampil di layar adalah abu #828085, indigo #505C8E, dst.
const _kNavDarkBar = Color(0xFF88817C);
const _kNavDarkBarBorder = Color(0xFFA9A39F);
const _kNavDarkIdle = Color(0xFF19191E);
const _kNavDarkSelBg = Color(0xFFA1A9D7);
const _kNavDarkSelBorder = Color(0xFF8C94C4);
const _kNavDarkSelFg = Color(0xFF2C3882);

/// Kerangka 5 tab dengan navigasi bawah kapsul melayang.
/// Saat [navCollapsedProvider] true, kapsul menyusut ke kiri menjadi
/// lingkaran yang hanya memperlihatkan ikon tab aktif; tombol aksi di
/// atasnya (lihat [navFabBottom]) ikut turun.
///
/// Latar (liquid) dipasang di `MaterialApp.builder`, jadi Scaffold di sini
/// transparan.
class MainShell extends ConsumerWidget {
  const MainShell({
    super.key,
    required this.navigationShell,
    this.nestedDepths = const [],
    this.modalDepths = const [],
  });

  final StatefulNavigationShell navigationShell;
  final List<ValueListenable<int>> nestedDepths;
  final List<ValueListenable<int>> modalDepths;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chatUnread = ref.watch(unreadChatCountProvider);
    final notifUnread = ref.watch(unreadNotificationCountProvider);
    final collapsed = ref.watch(navCollapsedProvider);
    final width = MediaQuery.sizeOf(context).width;
    final fullWidth = width - kNavSideGap * 2;
    final base = navBottomGap(context);
    final index = navigationShell.currentIndex;
    final edgeToEdge = index < kAppTabs.length && kAppTabs[index].edgeToEdge;

    // Di tab Profil, halaman fitur (Pengaturan, Edit profil, Tersimpan, dst)
    // tetap memperlihatkan navbar. Tab lain menyembunyikannya di halaman
    // penuh (detail, ruang chat).
    final keepNavOnPush = kAppTabs[index].path == AppRoutes.profile;

    Widget scaffold(int nested) {
      final hideNav = nested > 0 && !keepNavOnPush;
      // Halaman yang di-push di tab Profil diberi ruang bawah seukuran navbar
      // supaya isinya tidak tertutup (SafeArea halaman ikut menghormatinya).
      final media = MediaQuery.of(context);
      final Widget body = (nested > 0 && keepNavOnPush)
          ? MediaQuery(
              data: media.copyWith(
                padding: media.padding.copyWith(
                  bottom: media.padding.bottom + kNavHeight + 20,
                ),
              ),
              child: navigationShell,
            )
          : navigationShell;
      return Scaffold(
        backgroundColor: Colors.transparent,
        resizeToAvoidBottomInset: false,
        body: Stack(
          children: [
            Positioned.fill(
              child: SafeArea(
                // Halaman yang di-push menutupi layar penuh (tanpa SafeArea
                // atas dari shell); halaman itu mengurus status bar sendiri.
                top: !(edgeToEdge || nested > 0),
                bottom: false,
                child: body,
              ),
            ),
            AnimatedPositioned(
              duration: const Duration(milliseconds: 380),
              curve: Curves.easeInOutCubic,
              left: collapsed ? kNavCollapsedLeft : kNavSideGap,
              bottom: hideNav
                  ? -(kNavHeight + 40)
                  : (collapsed ? navCircleBottom(context) : base),
              width: collapsed ? kNavCircle : fullWidth,
              height: collapsed ? kNavCircle : kNavHeight,
              child: GlassNavBar(
                currentIndex: index,
                collapsed: collapsed,
                fullWidth: fullWidth,
                badges: {2: chatUnread, 3: notifUnread},
                onExpand: () =>
                    ref.read(navCollapsedProvider.notifier).set(false),
                onTap: (i) {
                  if (i != index) {
                    // Tab lain selalu mulai dengan navbar penuh.
                    ref.read(navCollapsedProvider.notifier).set(false);
                  }
                  // Dari halaman fitur Profil: ketuk tab mana pun kembali ke
                  // halaman utama tab itu.
                  navigationShell.goBranch(i, initialLocation: i == index);
                },
              ),
            ),
          ],
        ),
      );
    }

    final depth = index < nestedDepths.length ? nestedDepths[index] : null;
    if (depth == null) {
      return scaffold(0);
    }
    return ValueListenableBuilder<int>(
      valueListenable: depth,
      builder: (context, nested, _) => scaffold(nested),
    );
  }
}

class GlassNavBar extends StatefulWidget {
  const GlassNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.fullWidth,
    this.collapsed = false,
    this.onExpand,
    this.badges = const {},
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final double fullWidth;
  final bool collapsed;
  final VoidCallback? onExpand;
  final Map<int, int> badges;

  static const items = <({WtsIcon icon, WtsIcon active, String label})>[
    (icon: WtsIcons.home, active: WtsIcons.home, label: 'Home'),
    (icon: WtsIcons.store, active: WtsIcons.store, label: 'Market'),
    (icon: WtsIcons.chat, active: WtsIcons.chat, label: 'Chat'),
    (icon: WtsIcons.bell, active: WtsIcons.bell, label: 'Notif'),
    (icon: WtsIcons.user, active: WtsIcons.user, label: 'Profil'),
  ];

  @override
  State<GlassNavBar> createState() => _GlassNavBarState();
}

class _GlassNavBarState extends State<GlassNavBar> {
  /// true selama jari menekan bar -> seluruh bar sedikit membesar.
  bool _pressed = false;

  static const _pad = 4.0;

  @override
  void didUpdateWidget(covariant GlassNavBar old) {
    super.didUpdateWidget(old);
    if (widget.collapsed && _pressed) {
      _pressed = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final collapsed = widget.collapsed;
    final radius = BorderRadius.circular(
      collapsed ? kNavCircle / 2 : kNavHeight / 2,
    );
    final trackW = widget.fullWidth - _pad * 2;
    final trackH = kNavHeight - _pad * 2;

    return AnimatedScale(
      scale: _pressed ? 1.04 : 1,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutBack,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: const Color(
                0xFF1E293B,
              ).withValues(alpha: _pressed ? .20 : .12),
              blurRadius: _pressed ? 26 : 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
            child: DecoratedBox(
              // Kaca (frosted glass): isi di belakang navbar terlihat samar.
              decoration: BoxDecoration(
                gradient: DarkModeScope.of(context)
                    ? null
                    : LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.white.withValues(alpha: collapsed ? .70 : .62),
                          Colors.white.withValues(alpha: collapsed ? .55 : .42),
                        ],
                      ),
                color: DarkModeScope.of(context)
                    ? _kNavDarkBar.withValues(alpha: .60)
                    : null,
                borderRadius: radius,
                border: Border.all(
                  color: DarkModeScope.of(context)
                      ? _kNavDarkBarBorder.withValues(alpha: .5)
                      : Colors.white.withValues(alpha: .85),
                  width: 1.2,
                ),
              ),
              child: Stack(
                children: [
                  // Kapsul penuh (lebarnya tetap, dipotong saat menyusut).
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    width: widget.fullWidth,
                    child: IgnorePointer(
                      ignoring: collapsed,
                      child: AnimatedOpacity(
                        duration: Duration(milliseconds: collapsed ? 140 : 260),
                        curve: Curves.easeOut,
                        opacity: collapsed ? 0 : 1,
                        child: Padding(
                          padding: const EdgeInsets.all(_pad),
                          child: _NavTrack(
                            width: trackW,
                            height: trackH,
                            currentIndex: widget.currentIndex,
                            badges: widget.badges,
                            onTap: widget.onTap,
                            onPressedChanged: (v) {
                              if (_pressed != v) {
                                setState(() => _pressed = v);
                              }
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Lingkaran: hanya ikon tab aktif.
                  Positioned.fill(
                    child: IgnorePointer(
                      ignoring: !collapsed,
                      child: AnimatedOpacity(
                        duration: Duration(milliseconds: collapsed ? 260 : 120),
                        curve: Curves.easeOut,
                        opacity: collapsed ? 1 : 0,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: widget.onExpand,
                          child: Center(
                            child: Badge(
                              isLabelVisible:
                                  (widget.badges[widget.currentIndex] ?? 0) > 0,
                              smallSize: 8,
                              child: AppIcon(
                                GlassNavBar.items[widget.currentIndex].active,
                                size: 22,
                                color: _kNavBlue,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Jalur 5 tab dengan indikator biru yang bisa ditahan & digeser.
///
/// - Jari menyentuh: bar membesar sedikit (lewat [onPressedChanged]) dan
///   indikator ikut membesar.
/// - Jari digeser: indikator mengikuti jari, ikon/label di bawahnya menyala,
///   getar ringan tiap pindah tab.
/// - Jari diangkat: indikator meluncur ke tab terdekat lalu tab dibuka.
class _NavTrack extends StatefulWidget {
  const _NavTrack({
    required this.width,
    required this.height,
    required this.currentIndex,
    required this.badges,
    required this.onTap,
    required this.onPressedChanged,
  });

  final double width;
  final double height;
  final int currentIndex;
  final Map<int, int> badges;
  final ValueChanged<int> onTap;
  final ValueChanged<bool> onPressedChanged;

  @override
  State<_NavTrack> createState() => _NavTrackState();
}

class _NavTrackState extends State<_NavTrack> {
  static const _n = 5;

  late int _visual = widget.currentIndex; // tab yang ditandai indikator
  int? _hover; // tab di bawah jari saat ditekan
  double? _dragX; // posisi jari bila sedang digeser
  double _startX = 0;
  bool _moved = false;

  double get _itemW => widget.width / _n;

  int _nearest(double dx) => (dx / _itemW).floor().clamp(0, _n - 1);

  @override
  void didUpdateWidget(covariant _NavTrack old) {
    super.didUpdateWidget(old);
    if (widget.currentIndex != old.currentIndex && _hover == null) {
      _visual = widget.currentIndex;
    }
  }

  void _down(PointerDownEvent e) {
    _startX = e.localPosition.dx;
    _moved = false;
    HapticFeedback.selectionClick();
    setState(() => _hover = _nearest(_startX));
    widget.onPressedChanged(true);
  }

  void _move(PointerMoveEvent e) {
    final dx = e.localPosition.dx;
    if (!_moved && (dx - _startX).abs() > 6) {
      _moved = true;
    }
    final h = _nearest(dx);
    if (h != _hover) {
      HapticFeedback.selectionClick();
    }
    setState(() {
      _hover = h;
      if (_moved) {
        _dragX = dx;
      }
    });
  }

  void _up(PointerUpEvent e) {
    final h = _nearest(e.localPosition.dx);
    setState(() {
      _visual = h;
      _hover = null;
      _dragX = null;
    });
    widget.onPressedChanged(false);
    widget.onTap(h);
  }

  void _cancel(PointerCancelEvent e) {
    setState(() {
      _hover = null;
      _dragX = null;
      _visual = widget.currentIndex;
    });
    widget.onPressedChanged(false);
  }

  @override
  Widget build(BuildContext context) {
    final w = _itemW;
    final highlight = _hover ?? _visual;
    final pressed = _hover != null;
    final dragging = _dragX != null;
    final left = dragging
        ? (_dragX! - w / 2).clamp(0.0, widget.width - w)
        : _visual * w;

    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _down,
      onPointerMove: _move,
      onPointerUp: _up,
      onPointerCancel: _cancel,
      child: SizedBox(
        width: widget.width,
        height: widget.height,
        child: Stack(
          children: [
            AnimatedPositioned(
              duration: dragging
                  ? Duration.zero
                  : const Duration(milliseconds: 380),
              curve: Curves.easeOutBack,
              left: left,
              top: 0,
              width: w,
              height: widget.height,
              child: AnimatedScale(
                scale: pressed ? 1.08 : 1,
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutBack,
                child: Container(
                  decoration: BoxDecoration(
                    color: DarkModeScope.of(context)
                        ? _kNavDarkSelBg
                        : _kNavSelectedBg,
                    borderRadius: BorderRadius.circular(
                      DarkModeScope.of(context) ? 24 : widget.height / 2,
                    ),
                    border: Border.all(
                      color: DarkModeScope.of(context)
                          ? _kNavDarkSelBorder
                          : _kNavSelectedBorder,
                    ),
                  ),
                ),
              ),
            ),
            Row(
              children: [
                for (var i = 0; i < _n; i++)
                  SizedBox(
                    width: w,
                    height: widget.height,
                    child: _NavItem(
                      icon: i == highlight
                          ? GlassNavBar.items[i].active
                          : GlassNavBar.items[i].icon,
                      label: GlassNavBar.items[i].label,
                      selected: i == highlight,
                      badge: widget.badges[i] ?? 0,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.badge,
  });

  final WtsIcon icon;
  final String label;
  final bool selected;
  final int badge;

  @override
  Widget build(BuildContext context) {
    final dark = DarkModeScope.of(context);
    final color = selected
        ? (dark ? _kNavDarkSelFg : _kNavBlue)
        : (dark ? _kNavDarkIdle : _kNavIdle);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Badge(
          isLabelVisible: badge > 0,
          smallSize: 8,
          alignment: AlignmentDirectional.topEnd,
          child: AnimatedScale(
            scale: selected ? 1.05 : 1,
            duration: const Duration(milliseconds: 180),
            child: AppIcon(icon, size: 21, color: color),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          child: selected
              ? Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Text(
                    label,
                    maxLines: 1,
                    style: pjs(
                      11.5,
                      w: FontWeight.w700,
                      color: color,
                      height: 1.2,
                    ),
                  ),
                )
              : const SizedBox(width: 0, height: 0),
        ),
      ],
    );
  }
}
