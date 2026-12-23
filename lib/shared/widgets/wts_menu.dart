import 'package:flutter/material.dart';
import 'package:wts/core/theme/home_ui.dart';

/// Warna item menu: biru (biasa), kuning (peringatan), merah (berbahaya).
enum WtsMenuTone { normal, warning, danger }

class WtsMenuItem<T> {
  const WtsMenuItem({
    required this.value,
    required this.icon,
    required this.label,
    this.tone = WtsMenuTone.normal,
    this.enabled = true,
  });

  final T value;
  final IconData icon;
  final String label;
  final WtsMenuTone tone;
  final bool enabled;
}

/// Menu titik tiga bergaya sama dengan menu postingan/komentar di Home
/// (popover, ikon berlatar warna, pemisah tipis).
///
/// [buttonContext] = context tombol titik tiga (bungkus tombol dengan
/// `Builder`) supaya menu muncul tepat di dekat tombolnya.
/// Mengembalikan nilai item yang dipilih, atau null bila ditutup.
Future<T?> showWtsMenu<T>(
  BuildContext buttonContext, {
  required List<WtsMenuItem<T>> items,
}) {
  if (items.isEmpty) return Future<T?>.value();
  final longest = items.fold<int>(
    0,
    (m, e) => e.label.length > m ? e.label.length : m,
  );
  final width = (longest * 7.8 + 92).clamp(196.0, 290.0).toDouble();

  return showHomePopover<T>(
    buttonContext,
    anchor: HomeAnchor.rectOf(buttonContext),
    width: width,
    menuHeight: items.length * 47.0 + 12,
    menu: Builder(
      builder: (ctx) => HomeMenuCard(
        children: [
          for (var i = 0; i < items.length; i++)
            HomeMenuItem(
              icon: items[i].icon,
              label: items[i].label,
              color: _color(items[i].tone),
              tintBackground: _tint(items[i].tone),
              labelColor: _label(items[i].tone),
              enabled: items[i].enabled,
              compact: true,
              divider: i < items.length - 1,
              onTap: () => Navigator.of(ctx).pop(items[i].value),
            ),
        ],
      ),
    ),
  );
}

Color _color(WtsMenuTone t) => switch (t) {
  WtsMenuTone.normal => HomeColors.blue,
  WtsMenuTone.warning => const Color(0xFFD97706),
  WtsMenuTone.danger => HomeColors.danger,
};

Color _tint(WtsMenuTone t) => switch (t) {
  WtsMenuTone.normal => const Color(0xFFDCE8FF),
  WtsMenuTone.warning => const Color(0xFFFEF3C7),
  WtsMenuTone.danger => HomeColors.dangerBg,
};

Color _label(WtsMenuTone t) => switch (t) {
  WtsMenuTone.normal => const Color(0xFF1E3A8A),
  WtsMenuTone.warning => const Color(0xFF92400E),
  WtsMenuTone.danger => const Color(0xFF991B1B),
};
