import 'package:wts/core/theme/dark_palette.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:wts/core/theme/app_colors.dart';
import 'package:wts/shared/widgets/common_widgets.dart';
import 'glass_sheet.dart';
import 'wts_dialog.dart';
import 'package:wts/core/l10n/tr_text.dart';

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Ya',
  String cancelLabel = 'Batal',
  bool destructive = false,
}) async {
  final result = await showGlassConfirm(
    context,
    title: title,
    message: message,
    confirmLabel: confirmLabel,
    cancelLabel: cancelLabel,
    destructive: destructive,
  );
  return result ?? false;
}

/// Pilih satu alasan dari daftar (laporan, pembatalan, dsb).
Future<String?> pickReasonDialog(
  BuildContext context, {
  required String title,
  required List<String> reasons,
}) {
  return showGlassDialog<String>(
    context: context,
    builder: (ctx) => WtsDialog(
      title: title,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final r in reasons)
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => Navigator.of(ctx).pop(r),
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 13,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Color(0xFFDDE3F3).lineTone),
                ),
                child: Text(
                  r,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink.textTone,
                  ),
                ),
              ),
            ),
        ],
      ),
      actions: [
        WtsDialogButton(
          label: 'Batal',
          style: WtsDialogButtonStyle.outlinePrimary,
          onPressed: () => Navigator.of(ctx).pop(),
        ),
      ],
    ),
  );
}

/// Dialog isian teks dengan validasi. Mengembalikan teks, atau null bila batal.
Future<String?> textInputDialog(
  BuildContext context, {
  required String title,
  String? message,
  String? hint,
  String? prefixText,
  String confirmLabel = 'Kirim',
  TextInputType keyboardType = TextInputType.text,
  List<TextInputFormatter>? formatters,
  String? Function(String value)? validator,
}) {
  return showGlassDialog<String>(
    context: context,
    builder: (ctx) => _TextInputDialog(
      title: title,
      message: message,
      hint: hint,
      prefixText: prefixText,
      confirmLabel: confirmLabel,
      keyboardType: keyboardType,
      formatters: formatters,
      validator: validator,
    ),
  );
}

class _TextInputDialog extends StatefulWidget {
  const _TextInputDialog({
    required this.title,
    required this.confirmLabel,
    required this.keyboardType,
    this.message,
    this.hint,
    this.prefixText,
    this.formatters,
    this.validator,
  });

  final String title;
  final String? message;
  final String? hint;
  final String? prefixText;
  final String confirmLabel;
  final TextInputType keyboardType;
  final List<TextInputFormatter>? formatters;
  final String? Function(String value)? validator;

  @override
  State<_TextInputDialog> createState() => _TextInputDialogState();
}

class _TextInputDialogState extends State<_TextInputDialog> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _controller.text.trim();
    final error = widget.validator?.call(value);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    return WtsDialog(
      title: widget.title,
      message: widget.message,
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: widget.keyboardType,
        inputFormatters: widget.formatters,
        onSubmitted: (_) => _submit(),
        decoration: glassInput(
          hint: widget.hint,
          prefixText: widget.prefixText,
          errorText: _error,
        ),
      ),
      actions: [
        WtsDialogButton(
          label: 'Batal',
          style: WtsDialogButtonStyle.outlinePrimary,
          onPressed: () => Navigator.of(context).pop(),
        ),
        WtsDialogButton(label: widget.confirmLabel, onPressed: _submit),
      ],
    );
  }
}
