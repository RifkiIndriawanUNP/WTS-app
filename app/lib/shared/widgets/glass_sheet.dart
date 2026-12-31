import 'package:wts/core/theme/dark_palette.dart';
import 'package:wts/shared/widgets/wts_overlay.dart';
import 'dart:ui';

import 'package:flutter/cupertino.dart' show CupertinoDatePicker, CupertinoDatePickerMode;
import 'package:flutter/material.dart' hide Text;

import '../../core/theme/app_colors.dart';
import 'glass_container.dart';
import 'app_icons.dart';
import 'wts_dialog.dart';
import 'package:wts/core/l10n/tr_text.dart';

Color _sheetTint(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? AppDark.card
    : Colors.white;

/// Bottom sheet berlapis kaca.
Future<T?> showGlassSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    elevation: 0,
    isScrollControlled: true,
    useSafeArea: true,
    barrierColor: kWtsBarrierColor,
    builder: (ctx) {
      final scheme = Theme.of(ctx).colorScheme;
      return Padding(
        padding: EdgeInsets.fromLTRB(
          12,
          0,
          12,
          12 + MediaQuery.of(ctx).viewInsets.bottom,
        ),
        child: GlassContainer(
          radius: 28,
          blur: 30,
          tint: _sheetTint(ctx),
          tintOpacity: 0.82,
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: scheme.onSurface.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Flexible(
                  child: Material(
                    type: MaterialType.transparency,
                    child: builder(ctx),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// Memilih satu dari daftar. Mengembalikan:
/// - pilihan yang dipilih,
/// - '' (string kosong) jika "Kosongkan" ditekan (hanya bila [allowClear]),
/// - null jika sheet ditutup tanpa memilih.
Future<String?> showOptionPicker(
  BuildContext context, {
  required String title,
  required List<String> options,
  String? selected,
  bool allowClear = false,
}) {
  return showGlassSheet<String>(
    context: context,
    builder: (ctx) {
      final theme = Theme.of(ctx);
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 12, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (allowClear && selected != null)
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(''),
                    child: const Text('Kosongkan'),
                  ),
              ],
            ),
          ),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.only(bottom: 12),
              itemCount: options.length,
              itemBuilder: (_, i) {
                final option = options[i];
                final isSelected = option == selected;
                return ListTile(
                  title: Text(
                    option,
                    style: TextStyle(
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                  trailing: isSelected
                      ? WIcon(
                          Icons.check_circle_rounded,
                          color: AppColors.secondary.textTone,
                        )
                      : null,
                  onTap: () => Navigator.of(ctx).pop(option),
                );
              },
            ),
          ),
        ],
      );
    },
  );
}

/// Dialog pesan berlapis kaca dengan satu tombol.
Future<void> showGlassMessage(
  BuildContext context, {
  required String title,
  required String message,
  String buttonLabel = 'Mengerti',
}) {
  return showGlassDialog<void>(
    context: context,
    builder: (ctx) => WtsDialog(
      title: title,
      message: message,
      actions: [
        WtsDialogButton(
          label: buttonLabel,
          onPressed: () => Navigator.of(ctx).pop(),
        ),
      ],
    ),
  );
}

/// Dialog konfirmasi dua tombol. Mengembalikan true bila dikonfirmasi.
Future<bool?> showGlassConfirm(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Ya',
  String cancelLabel = 'Batal',
  bool destructive = false,
}) {
  return showGlassDialog<bool>(
    context: context,
    builder: (ctx) => WtsDialog(
      title: title,
      message: message,
      actions: [
        WtsDialogButton(
          label: cancelLabel,
          style: WtsDialogButtonStyle.outlinePrimary,
          onPressed: () => Navigator.of(ctx).pop(false),
        ),
        WtsDialogButton(
          label: confirmLabel,
          style: destructive
              ? WtsDialogButtonStyle.danger
              : WtsDialogButtonStyle.primary,
          onPressed: () => Navigator.of(ctx).pop(true),
        ),
      ],
    ),
  );
}

/// Dialog berlapis kaca: latar di belakangnya diburamkan dan AlertDialog /
/// Dialog di dalamnya dibuat tembus pandang. Pakai ini untuk SEMUA dialog
/// (pengganti showDialog) agar tampilannya konsisten.
Future<T?> showGlassDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: kWtsBarrierColor,
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (ctx, _, _) {
      final base = Theme.of(ctx);
      final dark = base.brightness == Brightness.dark;
      return SafeArea(
        child: Theme(
          data: base.copyWith(
            dialogTheme: DialogThemeData(
              backgroundColor: _sheetTint(ctx).withValues(alpha: 0.78),
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28),
                side: BorderSide(
                  color: dark ? AppDark.line : Colors.white.withValues(alpha: 0.90),
                  width: 1.2,
                ),
              ),
            ),
          ),
          child: Builder(builder: builder),
        ),
      );
    },
    transitionBuilder: (ctx, anim, _, child) {
      final t = Curves.easeOut.transform(anim.value);
      return BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12 * t, sigmaY: 12 * t),
        child: FadeTransition(opacity: anim, child: child),
      );
    },
  );
}

/// Pemilih tanggal berlapis kaca.
Future<DateTime?> showGlassDatePicker({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
  String confirmLabel = 'Pilih',
}) {
  return showGlassDialog<DateTime>(
    context: context,
    builder: (ctx) {
      var picked = initialDate;
      return StatefulBuilder(
        builder: (ctx, setState) => Dialog(
          insetPadding: const EdgeInsets.symmetric(horizontal: 20),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CalendarDatePicker(
                  initialDate: initialDate,
                  firstDate: firstDate,
                  lastDate: lastDate,
                  onDateChanged: (d) => picked = d,
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text('Batal'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(picked),
                      child: Text(confirmLabel),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// Snackbar berlapis kaca (tembus pandang + blur).
SnackBar glassSnackBar(
  String message, {
  String? actionLabel,
  VoidCallback? onAction,
}) {
  return SnackBar(
    behavior: SnackBarBehavior.floating,
    backgroundColor: Colors.transparent,
    elevation: 0,
    duration: Duration(seconds: actionLabel == null ? 3 : 4),
    margin: const EdgeInsets.fromLTRB(16, 0, 16, 96),
    padding: EdgeInsets.zero,
    content: Builder(
      builder: (ctx) => GlassContainer(
        radius: 20,
        blur: 24,
        tint: _sheetTint(ctx),
        tintOpacity: 0.80,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Expanded(
              child: Text(
          message,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: Theme.of(ctx).colorScheme.onSurface,
          ),
        ),
            ),
            if (actionLabel != null)
              TextButton(
                onPressed: () {
                  ScaffoldMessenger.of(ctx).hideCurrentSnackBar();
                  onAction?.call();
                },
                child: Text(actionLabel),
              ),
          ],
        ),
      ),
    ),
  );
}

/// Pemilih jam berlapis kaca (24 jam).
Future<TimeOfDay?> showGlassTimePicker({
  required BuildContext context,
  required TimeOfDay initialTime,
  String confirmLabel = 'Pilih',
}) {
  return showGlassDialog<TimeOfDay>(
    context: context,
    builder: (ctx) {
      var picked = initialTime;
      return Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 16, 12, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 180,
                child: CupertinoDatePicker(
                  mode: CupertinoDatePickerMode.time,
                  use24hFormat: true,
                  initialDateTime: DateTime(
                    2000,
                    1,
                    1,
                    initialTime.hour,
                    initialTime.minute,
                  ),
                  onDateTimeChanged: (d) =>
                      picked = TimeOfDay(hour: d.hour, minute: d.minute),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text('Batal'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(picked),
                    child: Text(confirmLabel),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}
