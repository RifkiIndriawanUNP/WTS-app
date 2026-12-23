import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../auth_routes.dart';
import '../../data/auth_repository.dart';
import '../providers/auth_providers.dart';
import '../widgets/auth_ui.dart';
import '../widgets/otp_input.dart';
import '../widgets/step_progress.dart';
import '../../../../shared/widgets/app_icons.dart';

import 'package:wts/core/theme/dark_filter.dart';
import '../../../../shared/widgets/glass_sheet.dart';
import 'package:wts/core/l10n/tr_text.dart';

class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key, this.reset = false});

  /// true = alur "Lupa kata sandi" (tanpa progres 1/2, lanjut ke sandi baru).
  final bool reset;

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  final TextEditingController _code = TextEditingController();
  Timer? _timer;
  int _seconds = AppConstants.otpResendSeconds;
  bool _verifying = false;
  bool _resending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _startTimer();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      // Tanpa email yang sedang diverifikasi, layar ini tidak bermakna.
      if (ref.read(authControllerProvider).pendingEmail == null) {
        context.go(widget.reset ? AuthRoutes.forgot : AuthRoutes.login);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _changeEmailTap.dispose();
    _code.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _seconds = AppConstants.otpResendSeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_seconds <= 1) {
        t.cancel();
        setState(() => _seconds = 0);
      } else {
        setState(() => _seconds--);
      }
    });
  }

  String get _timeLabel {
    final m = (_seconds ~/ 60).toString().padLeft(2, '0');
    final s = (_seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _changeEmail() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(widget.reset ? AuthRoutes.forgot : AuthRoutes.register);
    }
  }

  Future<void> _resend() async {
    if (_seconds > 0 || _resending) {
      return;
    }
    setState(() => _resending = true);
    try {
      await ref
          .read(authControllerProvider.notifier)
          .resendOtp(reset: widget.reset);
      if (!mounted) {
        return;
      }
      setState(() {
        _error = null;
        _code.clear();
        _startTimer();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        glassSnackBar('Kode baru sudah dikirim ke emailmu'),
      );
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  /// Dipanggil tombol "Verifikasi". Bila kode belum 6 digit, tampilkan pesan.
  void _onVerifyPressed() {
    if (_code.text.length != AppConstants.otpLength) {
      setState(
        () => _error =
            'Masukkan ${AppConstants.otpLength} digit kode dari emailmu',
      );
      return;
    }
    _verify();
  }

  Future<void> _verify([String? value]) async {
    final code = value ?? _code.text;
    if (code.length != AppConstants.otpLength || _verifying) {
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _verifying = true;
      _error = null;
    });
    final ctrl = ref.read(authControllerProvider.notifier);
    final result = widget.reset
        ? await ctrl.verifyReset(code)
        : await ctrl.verifyOtp(code);
    if (!mounted) {
      return;
    }
    setState(() => _verifying = false);

    switch (result.outcome) {
      case VerifyOutcome.verified:
        context.go(AuthRoutes.forgotNew);
      case VerifyOutcome.existingUser:
        context.go(AuthRoutes.home);
      case VerifyOutcome.newUser:
        context.go(AuthRoutes.setupProfile);
      case VerifyOutcome.invalidCode:
        setState(() {
          _error = 'Kode salah. Sisa percobaan: ${result.attemptsLeft}';
          _code.clear();
        });
      case VerifyOutcome.expired:
        setState(() {
          _error = 'Kode sudah kedaluwarsa. Kirim ulang kode baru.';
          _seconds = 0;
          _code.clear();
        });
      case VerifyOutcome.tooManyAttempts:
        setState(() {
          _error = 'Terlalu banyak percobaan salah. Kirim ulang kode baru.';
          _seconds = 0;
          _code.clear();
        });
      case VerifyOutcome.banned:
      case VerifyOutcome.suspended:
        context.go(AuthRoutes.restricted);
      case VerifyOutcome.invalidDomain:
        context.go(AuthRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    final email =
        ref.watch(authControllerProvider.select((s) => s.pendingEmail)) ?? '';
    final body = authText(
      size: 16,
      weight: FontWeight.w500,
      color: AuthColors.ink,
      height: 1.45,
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
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 13, 36, 0),
                  child: widget.reset
                      ? Align(
                          alignment: Alignment.centerLeft,
                          child: AuthBackButton(onTap: _changeEmail),
                        )
                      : StepProgressHeader(
                          current: 1,
                          total: 2,
                          onBack: _changeEmail,
                        ),
                ),
                const SizedBox(height: 8),
                Undarken(
                  child: Image.asset(
                    'assets/images/mascot_email.webp',
                    height: 178,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.high,
                    errorBuilder: (_, _, _) => const SizedBox(height: 178),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Cek Email Kampusmu',
                  textAlign: TextAlign.center,
                  style: authText(
                    size: 28,
                    weight: FontWeight.w800,
                    color: AuthColors.navy,
                    letterSpacing: -0.7,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Text.rich(
                    TextSpan(
                      style: body,
                      children: [
                        TextSpan(
                          text: widget.reset
                              ? 'Kode verifikasi ${AppConstants.otpLength} digit telah dikirim ke '
                              : 'Kode ${AppConstants.otpLength} digit sudah dikirim ke ',
                        ),
                        TextSpan(
                          text: email,
                          style: body.copyWith(
                            fontWeight: FontWeight.w800,
                            decoration: TextDecoration.underline,
                            decorationColor: AuthColors.ink,
                          ),
                        ),
                        if (widget.reset)
                          const TextSpan(text: ' (jika email terdaftar).'),
                      ],
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 12),
                Text.rich(
                  TextSpan(
                    style: body,
                    children: [
                      TextSpan(
                        text: widget.reset
                            ? 'Salah memasukkan email? '
                            : 'Salah email? ',
                      ),
                      TextSpan(
                        text: 'Ganti email',
                        style: body.copyWith(fontWeight: FontWeight.w800),
                        recognizer: _changeEmailTap,
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: OtpInput(
                    controller: _code,
                    hasError: _error != null,
                    enabled: !_verifying,
                    onChanged: (_) {
                      if (_error != null) setState(() => _error = null);
                    },
                    onCompleted: _verify,
                  ),
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(30, 10, 30, 0),
                    child: Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: authText(
                        size: 12.5,
                        weight: FontWeight.w600,
                        color: AuthColors.error,
                      ),
                    ),
                  ),
                const SizedBox(height: 20),
                _seconds > 0
                    ? Text.rich(
                        TextSpan(
                          style: authText(
                            size: 12.5,
                            weight: FontWeight.w500,
                            color: AuthColors.ink,
                          ),
                          children: [
                            const TextSpan(text: 'Kirim ulang kode dalam '),
                            TextSpan(
                              text: _timeLabel,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      )
                    : GestureDetector(
                        onTap: _resending ? null : _resend,
                        child: Text(
                          _resending ? 'Mengirim...' : 'Kirim ulang kode',
                          style: authText(
                            size: 13.5,
                            weight: FontWeight.w800,
                            color: AuthColors.blue,
                          ),
                        ),
                      ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFE3EAF6)),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x0F1E3A8A),
                          blurRadius: 12,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        const WIcon(
                          Icons.verified_user_outlined,
                          size: 22,
                          color: AuthColors.navy,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Belum masuk? Cek folder Spam. Kode berlaku ${AppConstants.otpValidMinutes} menit dan hanya bisa dipakai sekali.',
                            style: authText(
                              size: 12.5,
                              weight: FontWeight.w500,
                              color: AuthColors.navy,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 40),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: AuthPrimaryButton(
                    label: 'Verifikasi',
                    height: 54,
                    fontSize: 16,
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: AuthColors.onboardingButton,
                    ),
                    loading: _verifying,
                    onPressed: _onVerifyPressed,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  late final TapGestureRecognizer _changeEmailTap = TapGestureRecognizer()
    ..onTap = _changeEmail;
}
