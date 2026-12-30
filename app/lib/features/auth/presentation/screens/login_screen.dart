import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/validators.dart';
import '../../auth_routes.dart';
import '../../data/auth_repository.dart';
import '../providers/auth_providers.dart';
import '../widgets/auth_forms.dart';
import '../widgets/auth_ui.dart';

/// Masuk dengan email kampus + kata sandi (tanpa OTP), atau lewat Google.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  String? _emailError;
  String? _passwordError;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    // Aturan kekuatan kata sandi hanya untuk daftar, bukan saat masuk.
    final emailProblem = Validators.email(_email.text);
    final passwordProblem = _password.text.isEmpty
        ? 'Masukkan kata sandi'
        : null;
    if (emailProblem != null || passwordProblem != null) {
      setState(() {
        _emailError = emailProblem;
        _passwordError = passwordProblem;
      });
      return;
    }

    setState(() => _busy = true);
    try {
      final result = await ref
          .read(authControllerProvider.notifier)
          .signIn(_email.text, _password.text);
      if (!mounted) return;
      switch (result.outcome) {
        case VerifyOutcome.existingUser:
          context.go(AuthRoutes.home);
        case VerifyOutcome.newUser:
          context.go(AuthRoutes.setupProfile);
        case VerifyOutcome.banned:
        case VerifyOutcome.suspended:
          context.go(AuthRoutes.restricted);
        case VerifyOutcome.needsOtp:
          context.push(AuthRoutes.otp);
        default:
          setState(() => _passwordError = 'Gagal masuk. Coba lagi.');
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => _passwordError = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: kAuthOverlay,
      child: Scaffold(
        backgroundColor: AuthColors.page,
        body: SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(28, 32, 28, 24),
            child: AutofillGroup(
              child: Column(
                children: [
                  const AuthHeader(
                    title: 'Halo, kawan kampus!',
                    subtitle:
                        'Masuk dan mulai berbagi cerita, bertukar ide, serta jual beli bersama komunitas kampusmu.',
                  ),
                  const SizedBox(height: 28),
                  AuthPillField(
                    controller: _email,
                    hintText: 'Masukkan email kampus',
                    icon: Icons.mail_outline_rounded,
                    height: 52,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.email],
                    errorText: _emailError,
                    enabled: !_busy,
                    onChanged: (_) {
                      if (_emailError != null) {
                        setState(() => _emailError = null);
                      }
                    },
                  ),
                  const SizedBox(height: 14),
                  AuthPasswordField(
                    controller: _password,
                    hintText: 'Masukkan kata sandimu',
                    enabled: !_busy,
                    errorText: _passwordError,
                    textInputAction: TextInputAction.done,
                    onChanged: (_) {
                      if (_passwordError != null) {
                        setState(() => _passwordError = null);
                      }
                    },
                    onSubmitted: (_) => _submit(),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => context.push(AuthRoutes.forgotPassword),
                      child: Text(
                        'Lupa kata sandi?',
                        style: authText(
                          size: 13,
                          weight: FontWeight.w700,
                          color: AuthColors.blue,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  AuthPrimaryButton(
                    label: 'Masuk',
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: AuthColors.onboardingButton,
                    ),
                    loading: _busy,
                    onPressed: _submit,
                  ),
                  const SizedBox(height: 16),
                  GoogleSection(enabled: !_busy),
                  const SizedBox(height: 12),
                  AuthSwitchLink(
                    question: 'Belum punya akun?',
                    action: 'Daftar',
                    onTap: () => context.push(AuthRoutes.register),
                  ),
                  const SizedBox(height: 4),
                  const AuthLegalText(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
