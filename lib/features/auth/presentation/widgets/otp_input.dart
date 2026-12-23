import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';

import '../../../../core/constants/app_constants.dart';
import 'auth_ui.dart';
import 'package:wts/core/l10n/tr_text.dart';

/// Kotak OTP 6 digit. Satu TextField tak terlihat menangkap ketikan/tempel,
/// sedangkan kotak krem hanya menampilkan digitnya.
class OtpInput extends StatefulWidget {
  const OtpInput({
    super.key,
    required this.controller,
    this.length = AppConstants.otpLength,
    this.hasError = false,
    this.enabled = true,
    this.onChanged,
    this.onCompleted,
  });

  final TextEditingController controller;
  final int length;
  final bool hasError;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onCompleted;

  @override
  State<OtpInput> createState() => _OtpInputState();
}

class _OtpInputState extends State<OtpInput> {
  final FocusNode _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _focus.requestFocus(),
      child: Stack(
        children: [
          ListenableBuilder(
            listenable: Listenable.merge([widget.controller, _focus]),
            builder: (context, _) {
              final text = widget.controller.text;
              final activeIndex = text.length < widget.length
                  ? text.length
                  : widget.length - 1;
              return Row(
                children: [
                  for (var i = 0; i < widget.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: _OtpBox(
                        char: i < text.length ? text[i] : '',
                        active: _focus.hasFocus && i == activeIndex,
                        error: widget.hasError,
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
          Positioned.fill(
            child: Opacity(
              opacity: 0,
              child: TextField(
                controller: widget.controller,
                focusNode: _focus,
                enabled: widget.enabled,
                autofocus: true,
                keyboardType: TextInputType.number,
                maxLength: widget.length,
                showCursor: false,
                enableInteractiveSelection: false,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(widget.length),
                ],
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  counterText: '',
                ),
                onChanged: (value) {
                  widget.onChanged?.call(value);
                  if (value.length == widget.length) {
                    widget.onCompleted?.call(value);
                  }
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OtpBox extends StatelessWidget {
  const _OtpBox({
    required this.char,
    required this.active,
    required this.error,
  });

  final String char;
  final bool active;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final filled = char.isNotEmpty;
    final borderColor = error
        ? AuthColors.error
        : (active
              ? AuthColors.blue
              : (filled ? AuthColors.otpBorder : const Color(0xFF9DB4E0)));

    return Container(
      height: 62,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: filled ? AuthColors.paleBlue : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: active ? 2 : 1.2),
      ),
      // Memakai tema bawaan (bukan GoogleFonts langsung) agar tetap aman
      // dijalankan di tes widget tanpa jaringan.
      child: Text(
        char,
        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
          fontSize: 30,
          fontWeight: FontWeight.w800,
          color: AuthColors.digit,
        ),
      ),
    );
  }
}
