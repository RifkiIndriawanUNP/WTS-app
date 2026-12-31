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

/// Daftar dengan email kampus + kata sandi.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final TextEditingController _confirm = TextEditingController();
  String? _emailError;
  String? _passwordError;
  String? _confirmError;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _emailError = Validators.email(_email.text);
      _passwordError = Validators.password(_password.text);
      _confirmError = _confirm.text == _password.text
          ? null
          : 'Kata sandi tidak sama';
    });
    if (_emailError != null ||
        _passwordError != null ||
        _confirmError != null) {
      return;
    }

    setState(() => _busy = true);
    try {
      final result = await ref
          .read(authControllerProvider.notifier)
          .register(_email.text, _password.text);
      if (!mounted) return;
      switch (result.outcome) {
        case VerifyOutcome.newUser:
          context.go(AuthRoutes.setupProfile);
        case VerifyOutcome.existingUser:
          context.go(AuthRoutes.home);
        case VerifyOutcome.banned:
        case VerifyOutcome.suspended:
          context.go(AuthRoutes.restricted);
        case VerifyOutcome.needsOtp:
          context.push(AuthRoutes.otp);
        default:
          setState(() => _emailError = 'Gagal mendaftar. Coba lagi.');
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => _emailError = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _toLogin() =>
      context.canPop() ? context.pop() : context.go(AuthRoutes.login);

  @override
  Widget build(BuildContext context) {
    final label = authText(
      size: 13.5,
      weight: FontWeight.w800,
      color: AuthColors.navy,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: kAuthOverlay,
      child: Scaffold(
        backgroundColor: AuthColors.page,
        body: SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AuthHeader(
                    title: 'Yuk, jadi bagian dari WTS!',
                    subtitle:
                        'Daftar pakai email kampusmu untuk mulai jual, sewa, dan berbagi.',
                  ),
                  const SizedBox(height: 24),
                  Text('Email kampus', style: label),
                  const SizedBox(height: 8),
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
                    onChanged: (_) => setState(() => _emailError = null),
                  ),
                  const SizedBox(height: 14),
                  Text('Kata sandi', style: label),
                  const SizedBox(height: 8),
                  AuthPasswordField(
                    controller: _password,
                    hintText: 'Masukkan kata sandimu',
                    isNew: true,
                    enabled: !_busy,
                    errorText: _passwordError,
                    onChanged: (_) => setState(() => _passwordError = null),
                  ),
                  const SizedBox(height: 8),
                  PasswordChecklist(password: _password.text),
                  const SizedBox(height: 14),
                  Text('Konfirmasi kata sandi', style: label),
                  const SizedBox(height: 8),
                  AuthPasswordField(
                    controller: _confirm,
                    hintText: 'Ulangi kata sandi',
                    isNew: true,
                    enabled: !_busy,
                    errorText: _confirmError,
                    textInputAction: TextInputAction.done,
                    onChanged: (_) => setState(() => _confirmError = null),
                    onSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: 20),
                  AuthPrimaryButton(
                    label: 'Daftar',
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
                  Center(
                    child: AuthSwitchLink(
                      question: 'Sudah punya akun?',
                      action: 'Masuk',
                      onTap: _toLogin,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Center(child: AuthLegalText()),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
