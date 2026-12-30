import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../auth_routes.dart';
import '../../data/auth_repository.dart';
import '../../data/fake_auth_repository.dart';
import '../providers/auth_providers.dart';
import '../widgets/auth_ui.dart';
import '../widgets/otp_input.dart';
import '../widgets/step_progress.dart';
import '../../../../shared/widgets/app_icons.dart';

class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key});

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
        context.go(AuthRoutes.login);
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
      context.go(AuthRoutes.login);
    }
  }

  Future<void> _resend() async {
    if (_seconds > 0 || _resending) {
      return;
    }
    setState(() => _resending = true);
    try {
      await ref.read(authControllerProvider.notifier).resendOtp();
      if (!mounted) {
        return;
      }
      setState(() {
        _error = null;
        _code.clear();
        _startTimer();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kode baru sudah dikirim ke emailmu')),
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
    final result = await ref
        .read(authControllerProvider.notifier)
        .verifyOtp(code);
    if (!mounted) {
      return;
    }
    setState(() => _verifying = false);

    final recovering =
        ref.read(authControllerProvider).purpose == OtpPurpose.recovery;
    if (recovering &&
        (result.outcome == VerifyOutcome.existingUser ||
            result.outcome == VerifyOutcome.newUser)) {
      context.go(AuthRoutes.recovery);
      return;
    }

    switch (result.outcome) {
      case VerifyOutcome.needsOtp:
        break; // hanya muncul dari alur kata sandi
      case VerifyOutcome.existingUser:
        context.go(AuthRoutes.home);
      case VerifyOutcome.newUser:
        context.go(AuthRoutes.setupProfile);
      case VerifyOutcome.invalidCode:
        setState(() {
          _error = result.attemptsLeft == null
              ? 'Kode salah atau sudah kedaluwarsa.'
              : 'Kode salah. Sisa percobaan: ${result.attemptsLeft}';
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
    final recovering = ref.watch(
      authControllerProvider.select((s) => s.purpose == OtpPurpose.recovery),
    );
    final simulated = ref.watch(authRepositoryProvider) is FakeAuthRepository;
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 13, 36, 0),
                  child: recovering
                      ? AuthBackButton(onPressed: _changeEmail)
                      : StepProgressHeader(
                          current: 1,
                          total: 2,
                          onBack: _changeEmail,
                        ),
                ),
                const SizedBox(height: 46),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 30),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Cek Email Kampusmu',
                        style: authText(
                          size: 30,
                          weight: FontWeight.w800,
                          color: AuthColors.navy,
                          letterSpacing: -0.7,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text.rich(
                        TextSpan(
                          style: body,
                          children: [
                            TextSpan(
                              text:
                                  'Kami telah mengirimkan kode verifikasi ${AppConstants.otpLength} digit ke ',
                            ),
                            TextSpan(
                              text: email,
                              style: body.copyWith(
                                fontWeight: FontWeight.w800,
                                decoration: TextDecoration.underline,
                                decorationColor: AuthColors.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text.rich(
                        TextSpan(
                          style: body,
                          children: [
                            const TextSpan(
                              text: 'Pastikan alamat email sudah benar. ',
                            ),
                            TextSpan(
                              text: 'Ganti email',
                              style: body.copyWith(fontWeight: FontWeight.w800),
                              recognizer: _changeEmailTap,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 25),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 34),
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
                    padding: const EdgeInsets.fromLTRB(34, 10, 34, 0),
                    child: Text(
                      _error!,
                      style: authText(
                        size: 12.5,
                        weight: FontWeight.w600,
                        color: AuthColors.error,
                      ),
                    ),
                  ),
                const SizedBox(height: 33),
                Center(
                  child: _seconds > 0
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
                ),
                const SizedBox(height: 13),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                    decoration: BoxDecoration(
                      color: AuthColors.infoBg,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const WIcon(
                          Icons.verified_user_outlined,
                          size: 18,
                          color: AuthColors.navy,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            'Belum masuk? Cek folder Spam. Kode berlaku ${AppConstants.otpValidMinutes} menit dan hanya bisa dipakai sekali.',
                            style: authText(
                              size: 13,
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
                if (kDebugMode && simulated) ...[
                  const SizedBox(height: 10),
                  Center(
                    child: Text(
                      'Mode simulasi: kode OTP = ${AppConstants.simulatedOtp}',
                      style: authText(
                        size: 11,
                        weight: FontWeight.w500,
                        color: AuthColors.legalGrey,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 33),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: AuthPrimaryButton(
                    label: 'Verifikasi',
                    height: 54,
                    loading: _verifying,
                    onPressed: _onVerifyPressed,
                  ),
                ),
                const SizedBox(height: 30),
                Center(
                  child: Text(
                    'Hanya email @${AppConstants.campusEmailDomain} yang bisa menerima kode',
                    textAlign: TextAlign.center,
                    style: authText(
                      size: 12.5,
                      weight: FontWeight.w500,
                      color: AuthColors.ink,
                    ),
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
