/// Potongan bersama layar masuk, daftar, lupa kata sandi, dan setup profil.
library;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/widgets/app_icons.dart';
import '../../auth_routes.dart';
import '../../domain/legal_texts.dart';
import 'auth_ui.dart';
import 'legal_sheet.dart';

/// Logo + judul + subjudul + penanda domain kampus.
class AuthHeader extends StatelessWidget {
  const AuthHeader({super.key, required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const WtsWordmark(iconWidth: 84, fontSize: 48),
        const SizedBox(height: 4),
        Text(
          'want to share • want to sell',
          style: authText(
            size: 11,
            weight: FontWeight.w700,
            color: AuthColors.navy,
          ),
        ),
        const SizedBox(height: 24),
        Text(
          title,
          textAlign: TextAlign.center,
          style: authText(
            size: 27,
            weight: FontWeight.w800,
            color: AuthColors.navy,
            letterSpacing: -0.7,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: authText(size: 14.5, height: 1.5),
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const WIcon(
              Icons.verified_user_outlined,
              size: 20,
              color: AuthColors.navy,
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                'Khusus akun @${AppConstants.campusEmailDomain}',
                style: authText(
                  size: 13.5,
                  weight: FontWeight.w700,
                  color: AuthColors.navy,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Kolom kata sandi dengan tombol lihat/sembunyikan.
class AuthPasswordField extends StatefulWidget {
  const AuthPasswordField({
    super.key,
    required this.controller,
    required this.hintText,
    this.errorText,
    this.enabled = true,
    this.borderColor = AuthColors.fieldBorder,
    this.isNew = false,
    this.textInputAction = TextInputAction.next,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String hintText;
  final String? errorText;
  final bool enabled;
  final Color borderColor;
  final bool isNew;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  State<AuthPasswordField> createState() => _AuthPasswordFieldState();
}

class _AuthPasswordFieldState extends State<AuthPasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    return AuthPillField(
      controller: widget.controller,
      hintText: widget.hintText,
      icon: Icons.lock_outline_rounded,
      borderColor: widget.borderColor,
      height: 52,
      obscureText: _hidden,
      enabled: widget.enabled,
      errorText: widget.errorText,
      textInputAction: widget.textInputAction,
      autofillHints: [
        widget.isNew ? AutofillHints.newPassword : AutofillHints.password,
      ],
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      suffix: IconButton(
        onPressed: () => setState(() => _hidden = !_hidden),
        tooltip: _hidden ? 'Lihat kata sandi' : 'Sembunyikan kata sandi',
        icon: Icon(
          _hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined,
          size: 22,
          color: AuthColors.navy,
        ),
      ),
    );
  }
}

/// Daftar syarat kata sandi dua kolom; lingkaran terisi bila terpenuhi.
class PasswordChecklist extends StatelessWidget {
  const PasswordChecklist({super.key, required this.password});

  final String password;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) => Wrap(
        runSpacing: 4,
        children: [
          for (final (label, ok) in Validators.passwordRules)
            SizedBox(
              width: box.maxWidth / 2,
              child: Row(
                children: [
                  Icon(
                    ok(password)
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 14,
                    color: ok(password)
                        ? AuthColors.success
                        : AuthColors.legalGrey,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      label,
                      style: authText(size: 11.5, color: AuthColors.legalGrey),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Garis "atau" + tombol "Lanjut dengan Google".
class GoogleSection extends StatelessWidget {
  const GoogleSection({super.key, this.enabled = true});

  final bool enabled;

  @override
  Widget build(BuildContext context) {
    const line = Expanded(child: Divider(color: Color(0xFFD5D9E0)));
    return Column(
      children: [
        Row(
          children: [
            line,
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Text('atau', style: authText(size: 13)),
            ),
            line,
          ],
        ),
        const SizedBox(height: 10),
        TextButton.icon(
          onPressed: enabled ? () => context.push(AuthRoutes.emailOtp) : null,
          icon: Image.asset(
            'assets/images/google_g.png',
            width: 20,
            height: 20,
            errorBuilder: (_, _, _) => Text(
              'G',
              style: authText(
                size: 18,
                weight: FontWeight.w800,
                color: const Color(0xFF4285F4),
                height: 1,
              ),
            ),
          ),
          label: Text(
            'Lanjut dengan Google',
            style: authText(
              size: 15,
              weight: FontWeight.w700,
              color: AuthColors.navy,
            ),
          ),
        ),
      ],
    );
  }
}

/// "Belum punya akun? Daftar" dan sejenisnya.
class AuthSwitchLink extends StatelessWidget {
  const AuthSwitchLink({
    super.key,
    required this.question,
    required this.action,
    required this.onTap,
  });

  final String question;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(question, style: authText(size: 13, color: AuthColors.legalGrey)),
        TextButton(
          onPressed: onTap,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 4),
          ),
          child: Text(
            action,
            style: authText(
              size: 13,
              weight: FontWeight.w800,
              color: AuthColors.navy,
            ),
          ),
        ),
      ],
    );
  }
}

/// Persetujuan Syarat & Ketentuan dan Kebijakan Privasi.
class AuthLegalText extends StatefulWidget {
  const AuthLegalText({super.key});

  @override
  State<AuthLegalText> createState() => _AuthLegalTextState();
}

class _AuthLegalTextState extends State<AuthLegalText> {
  late final TapGestureRecognizer _terms = TapGestureRecognizer()
    ..onTap = () => showLegalSheet(
      context,
      title: 'Syarat & Ketentuan',
      sections: kTermsSections,
    );

  late final TapGestureRecognizer _privacy = TapGestureRecognizer()
    ..onTap = () => showLegalSheet(
      context,
      title: 'Kebijakan Privasi',
      sections: kPrivacySections,
    );

  @override
  void dispose() {
    _terms.dispose();
    _privacy.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = authText(size: 12.5, height: 1.8);
    final link = base.copyWith(fontWeight: FontWeight.w800);

    return Text.rich(
      TextSpan(
        style: base,
        children: [
          const TextSpan(text: 'Dengan masuk, kamu setuju dengan '),
          TextSpan(text: 'Syarat & Ketentuan', style: link, recognizer: _terms),
          const TextSpan(text: ' dan '),
          TextSpan(
            text: 'Kebijakan Privasi',
            style: link,
            recognizer: _privacy,
          ),
          const TextSpan(text: ' WTS'),
        ],
      ),
      textAlign: TextAlign.center,
    );
  }
}
