import 'package:wts/shared/widgets/app_icons.dart';
import 'package:wts/shared/widgets/wts_logo.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/validators.dart';
import '../../auth_routes.dart';
import '../../data/auth_repository.dart';
import '../../domain/legal_texts.dart';
import '../providers/auth_providers.dart';
import '../widgets/auth_ui.dart';
import '../widgets/google_account_sheet.dart';
import '../widgets/legal_sheet.dart';
import 'package:wts/core/l10n/tr_text.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.register = false});

  /// true = layar "Yuk, jadi bagian dari WTS!" (daftar); false = masuk.
  final bool register;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final TextEditingController _confirm = TextEditingController();
  String? _error;
  String? _passwordError;
  String? _confirmError;
  bool _sending = false;
  bool _googleLoading = false;

  bool get _register => widget.register;

  @override
  void dispose() {
    _switchTap.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  String get _fullEmail {
    // Email harus diketik lengkap (nama@nusaputra.ac.id). Tidak lagi
    // ditambah otomatis, supaya teks tanpa "@" ditolak oleh validator.
    return _email.text.trim();
  }

  void _switchMode() {
    if (_register) {
      context.go(AuthRoutes.login);
    } else {
      context.go(AuthRoutes.register);
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final problem = Validators.email(_fullEmail);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    if (_password.text.isEmpty) {
      setState(() => _passwordError = 'Isi kata sandimu');
      return;
    }
    if (_register) {
      if (!PasswordRules.valid(_password.text)) {
        setState(() => _passwordError = 'Kata sandi belum memenuhi aturan');
        return;
      }
      if (_confirm.text != _password.text) {
        setState(() => _confirmError = 'Konfirmasi kata sandi tidak sama');
        return;
      }
    }

    setState(() {
      _sending = true;
      _error = null;
      _passwordError = null;
      _confirmError = null;
    });
    try {
      final ctrl = ref.read(authControllerProvider.notifier);
      if (_register) {
        await ctrl.startSignUp(_fullEmail, _password.text);
        if (!mounted) return;
        context.push(AuthRoutes.otp);
      } else {
        final result = await ctrl.signInWithPassword(
          _fullEmail,
          _password.text,
        );
        if (!mounted) return;
        switch (result.outcome) {
          case VerifyOutcome.existingUser:
            context.go(AuthRoutes.home);
          case VerifyOutcome.banned:
          case VerifyOutcome.suspended:
            context.go(AuthRoutes.restricted);
          default:
            break;
        }
      }
    } on AuthException catch (e) {
      if (mounted) {
        setState(() {
          if (e.code == 'invalid_credentials') {
            _passwordError = e.message;
          } else {
            _error = e.message;
          }
        });
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _continueWithGoogle() async {
    FocusScope.of(context).unfocus();
    final account = await showGoogleAccountSheet(context);
    if (account == null || !mounted) {
      return;
    }

    setState(() {
      _googleLoading = true;
      _error = null;
    });
    final result = await ref
        .read(authControllerProvider.notifier)
        .signInWithGoogle(email: account.email);
    if (!mounted) {
      return;
    }
    setState(() => _googleLoading = false);

    switch (result.outcome) {
      case VerifyOutcome.existingUser:
        context.go(AuthRoutes.home);
      case VerifyOutcome.newUser:
        context.go(AuthRoutes.setupProfile);
      case VerifyOutcome.invalidDomain:
        setState(
          () => _error =
              'Akun Google harus memakai email kampus @${AppConstants.campusEmailDomain}',
        );
      case VerifyOutcome.banned:
      case VerifyOutcome.suspended:
        context.go(AuthRoutes.restricted);
      default:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = _sending || _googleLoading;
    final domain = '@${AppConstants.campusEmailDomain}';
    final labelStyle = authText(
      size: 12.5,
      weight: FontWeight.w800,
      color: AuthColors.navy,
    );
    final inputStyle = authText(
      size: 14,
      weight: FontWeight.w500,
      color: AuthColors.navy,
    );
    final hintStyle = authText(
      size: 13.5,
      weight: FontWeight.w500,
      color: const Color(0xFF6B7280),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: kAuthOverlay,
      child: Scaffold(
        backgroundColor: AuthColors.page,
        body: SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.only(bottom: 24),
            child: Column(
              children: [
                SizedBox(height: _register ? 56 : 80),
                const WtsLogo(width: 190),
                const SizedBox(height: 22),
                Text(
                  _register ? 'Yuk, jadi bagian dari WTS!' : 'Halo, kawan kampus!',
                  textAlign: TextAlign.center,
                  style: authText(
                    size: 26,
                    weight: FontWeight.w800,
                    color: AuthColors.navy,
                    letterSpacing: -0.7,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 36),
                  child: Text(
                    _register
                        ? 'Daftar pakai email kampusmu untuk mulai jual, sewa, dan berbagi.'
                        : 'Masuk dan mulai berbagi cerita, bertukar ide, serta jual beli bersama komunitas kampusmu.',
                    textAlign: TextAlign.center,
                    style: authText(
                      size: 14.5,
                      weight: FontWeight.w500,
                      color: AuthColors.ink,
                      height: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x1A1E3A8A),
                        blurRadius: 14,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const WIcon(
                          Icons.verified_user_outlined,
                          size: 18,
                          color: AuthColors.navy,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Khusus akun $domain',
                          style: authText(
                            size: 12.5,
                            weight: FontWeight.w700,
                            color: AuthColors.navy,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_register) ...[
                        Text('Email kampus', style: labelStyle),
                        const SizedBox(height: 6),
                      ],
                      AuthPillField(
                        controller: _email,
                        hintText: 'Masukan email kampus',
                        icon: Icons.mail_outline_rounded,
                        iconColor: AuthColors.navy,
                        height: 48,
                        borderColor: const Color(0xFF6B7280),
                        textStyle: inputStyle,
                        hintStyle: hintStyle,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.email],
                        errorText: _error,
                        enabled: !busy,
                        onChanged: (_) {
                          if (_error != null) setState(() => _error = null);
                        },
                      ),
                      const SizedBox(height: 14),
                      if (_register) ...[
                        Text('Kata sandi', style: labelStyle),
                        const SizedBox(height: 6),
                      ],
                      AuthPasswordField(
                        controller: _password,
                        hintText: 'Masukkan kata sandimu',
                        enabled: !busy,
                        textInputAction: _register
                            ? TextInputAction.next
                            : TextInputAction.done,
                        errorText: _passwordError,
                        onChanged: (_) => setState(() => _passwordError = null),
                        onSubmitted: (_) {
                          if (!_register) _submit();
                        },
                      ),
                      if (_register) ...[
                        PasswordRulesView(password: _password.text),
                        const SizedBox(height: 12),
                        Text('Konfirmasi kata sandi', style: labelStyle),
                        const SizedBox(height: 6),
                        AuthPasswordField(
                          controller: _confirm,
                          hintText: 'Ulangi kata sandi',
                          enabled: !busy,
                          textInputAction: TextInputAction.done,
                          errorText: _confirmError,
                          onChanged: (_) =>
                              setState(() => _confirmError = null),
                          onSubmitted: (_) => _submit(),
                        ),
                      ] else
                        Align(
                          alignment: Alignment.centerRight,
                          child: GestureDetector(
                            onTap: busy
                                ? null
                                : () => context.push(AuthRoutes.forgot),
                            child: Padding(
                              padding: const EdgeInsets.only(top: 8, bottom: 4),
                              child: Text(
                                'Lupa kata sandi?',
                                style: authText(
                                  size: 12,
                                  weight: FontWeight.w600,
                                  color: AuthColors.blue,
                                ),
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: 18),
                      AuthPrimaryButton(
                        label: _register ? 'Daftar' : 'Masuk',
                        height: 48,
                        fontSize: 15,
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: AuthColors.onboardingButton,
                        ),
                        loading: _sending,
                        onPressed: _googleLoading ? null : _submit,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 32),
                  child: _OrDivider(),
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: AuthWhiteButton(
                    label: 'Lanjut dengan Google',
                    leading: const GoogleMark(),
                    loading: _googleLoading,
                    height: 48,
                    onPressed: _sending ? null : _continueWithGoogle,
                  ),
                ),
                const SizedBox(height: 16),
                if (!_register) ...[
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 31),
                    child: Center(child: _LegalText()),
                  ),
                  const SizedBox(height: 12),
                ],
                Text.rich(
                  TextSpan(
                    style: authText(
                      size: 12,
                      weight: FontWeight.w500,
                      color: AuthColors.legalGrey,
                    ),
                    children: [
                      TextSpan(
                        text: _register
                            ? 'Sudah punya akun? '
                            : 'Belum punya akun? ',
                      ),
                      TextSpan(
                        text: _register ? 'Masuk' : 'Daftar',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AuthColors.navy,
                        ),
                        recognizer: _switchTap,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  late final TapGestureRecognizer _switchTap = TapGestureRecognizer()
    ..onTap = _switchMode;
}

class _OrDivider extends StatelessWidget {
  const _OrDivider();

  @override
  Widget build(BuildContext context) {
    const line = Expanded(
      child: Divider(height: 1, thickness: 1, color: Color(0xFFD9DDE6)),
    );
    return Row(
      children: [
        line,
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text(
            'atau',
            style: authText(
              size: 13,
              weight: FontWeight.w500,
              color: AuthColors.ink,
            ),
          ),
        ),
        line,
      ],
    );
  }
}

class _LegalText extends StatefulWidget {
  const _LegalText();

  @override
  State<_LegalText> createState() => _LegalTextState();
}

class _LegalTextState extends State<_LegalText> {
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
    final base = authText(
      size: 12.5,
      weight: FontWeight.w500,
      color: AuthColors.ink,
      height: 2.0,
    );
    // Desain: tautan berwarna biru, bobot sama dengan teks biasa.
    final link = base.copyWith(color: AuthColors.blue);

    return Text.rich(
      TextSpan(
        style: base,
        children: [
          const TextSpan(text: 'Dengan masuk, kamu setuju dengan '),
          TextSpan(text: 'Syarat & Ketentuan', style: link, recognizer: _terms),
          const TextSpan(text: '\n'),
          TextSpan(
            text: 'dan Kebijakan Privasi',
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
