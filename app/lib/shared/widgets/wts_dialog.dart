import 'package:wts/core/theme/dark_palette.dart';
import 'package:wts/shared/widgets/liquid_glass.dart';
import 'package:flutter/material.dart' hide Text;

import '../../core/theme/app_colors.dart';
import 'package:wts/core/l10n/tr_text.dart';

/// Gaya tombol pada [WtsDialog] (sesuai dokum: tombol pill).
enum WtsDialogButtonStyle { primary, danger, outlinePrimary, outlineDanger }

/// Tombol pill untuk dialog.
class WtsDialogButton extends StatelessWidget {
  const WtsDialogButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.style = WtsDialogButtonStyle.primary,
  });

  final String label;

  /// null = nonaktif.
  final VoidCallback? onPressed;
  final WtsDialogButtonStyle style;

  @override
  Widget build(BuildContext context) {
    const stadium = StadiumBorder();
    const textStyle = TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5);
    final child = Text(label, style: textStyle, textAlign: TextAlign.center);
    final Widget button;
    switch (style) {
      case WtsDialogButtonStyle.primary:
      case WtsDialogButtonStyle.danger:
        final color = style == WtsDialogButtonStyle.danger
            ? AppColors.error
            : AppColors.primary;
        button = FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: color.surfaceTone,
            disabledBackgroundColor: color.withValues(alpha: 0.35).surfaceTone,
            foregroundColor: Colors.white.textTone,
            disabledForegroundColor: Colors.white.textTone,
            shape: stadium,
          ),
          onPressed: onPressed,
          child: child,
        );
      case WtsDialogButtonStyle.outlinePrimary:
      case WtsDialogButtonStyle.outlineDanger:
        final color = style == WtsDialogButtonStyle.outlineDanger
            ? AppColors.error
            : AppColors.primary;
        button = OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: color.textTone,
            side: BorderSide(color: color.lineTone, width: 1.3),
            shape: stadium,
          ),
          onPressed: onPressed,
          child: child,
        );
    }
    return SizedBox(height: 46, child: button);
  }
}

/// Satu-satunya bentuk dialog di aplikasi: kartu kaca, judul di tengah, ikon
/// bulat opsional, isi, lalu tombol pill. Tampilkan lewat `showGlassDialog`.
///
/// [stacked] = tombol bertumpuk (mis. "Buang perubahan?"); bawaan: berjajar.
class WtsDialog extends StatelessWidget {
  const WtsDialog({
    super.key,
    required this.title,
    required this.actions,
    this.message,
    this.icon,
    this.destructive = false,
    this.content,
    this.stacked = false,
  });

  final String title;
  final String? message;
  final IconData? icon;

  /// Ikon + latarnya merah bila true.
  final bool destructive;
  final Widget? content;
  final List<Widget> actions;
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    final accent = destructive ? AppColors.error : AppColors.primary;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(),
      child: LiquidGlass(
        borderRadius: BorderRadius.circular(28),
        tintOpacity: LiquidGlassStyle.panelTintOpacity,
        child: Material(
          type: MaterialType.transparency,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (icon != null) ...[
                    Center(
                      child: Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.12).surfaceTone,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(icon, size: 28, color: accent.textTone),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink.textTone,
                    ),
                  ),
                  if (message != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      message!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.45,
                        color: AppColors.muted.textTone,
                      ),
                    ),
                  ],
                  if (content != null) ...[
                    const SizedBox(height: 16),
                    content!,
                  ],
                  const SizedBox(height: 20),
                  if (stacked)
                    for (var i = 0; i < actions.length; i++) ...[
                      if (i > 0) const SizedBox(height: 10),
                      actions[i],
                    ]
                  else
                    Row(
                      children: [
                        for (var i = 0; i < actions.length; i++) ...[
                          if (i > 0) const SizedBox(width: 12),
                          Expanded(child: actions[i]),
                        ],
                      ],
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
