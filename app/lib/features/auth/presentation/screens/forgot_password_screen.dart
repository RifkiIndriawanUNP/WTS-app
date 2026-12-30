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

/// Isi email lalu kirim OTP. Dipakai lupa kata sandi ([OtpPurpose.recovery])
/// dan tombol "Lanjut dengan Google" ([OtpPurpose.emailLogin]).
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key, this.purpose = OtpPurpose.recovery});

  final OtpPurpose purpose;

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final TextEditingController _email = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    final problem = Validators.email(_email.text);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(authControllerProvider.notifier)
          .requestOtp(_email.text, purpose: widget.purpose);
      if (mounted) context.push(AuthRoutes.otp);
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _toLogin() =>
      context.canPop() ? context.pop() : context.go(AuthRoutes.login);

  @override
  Widget build(BuildContext context) {
    final recovery = widget.purpose == OtpPurpose.recovery;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: kAuthOverlay,
      child: Scaffold(
        backgroundColor: AuthColors.page,
        body: SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(28, 12, 28, 24),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: AuthBackButton(onPressed: _toLogin),
                ),
                const SizedBox(height: 32),
                // Sementara: logo sebagai pengganti maskot.
                Image.asset('assets/images/logo_wts.png', width: 160),
                const SizedBox(height: 32),
                Text(
                  recovery ? 'Lupa kata sandi?' : 'Lanjut dengan email',
                  textAlign: TextAlign.center,
                  style: authText(
                    size: 28,
                    weight: FontWeight.w800,
                    color: AuthColors.navy,
                    letterSpacing: -0.7,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  recovery
                      ? 'Masukkan email kampus yang terdaftar di akun WTS. Kami akan mengirimkan kode verifikasi untuk mengatur ulang kata sandimu.'
                      : 'Masukkan email kampusmu. Kami kirim kode verifikasi, tanpa perlu kata sandi.',
                  textAlign: TextAlign.center,
                  style: authText(size: 14, height: 1.6),
                ),
                const SizedBox(height: 24),
                AuthPillField(
                  controller: _email,
                  hintText: 'Masukkan email kampus',
                  icon: Icons.mail_outline_rounded,
                  height: 52,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.email],
                  errorText: _error,
                  enabled: !_busy,
                  onChanged: (_) {
                    if (_error != null) setState(() => _error = null);
                  },
                  onSubmitted: (_) => _send(),
                ),
                const SizedBox(height: 20),
                AuthPrimaryButton(
                  label: 'Kirim kode verifikasi',
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: AuthColors.onboardingButton,
                  ),
                  loading: _busy,
                  onPressed: _send,
                ),
                const SizedBox(height: 8),
                AuthSwitchLink(
                  question: recovery
                      ? 'Ingat kata sandimu?'
                      : 'Mau pakai kata sandi?',
                  action: 'Masuk ke WTS',
                  onTap: _toLogin,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
