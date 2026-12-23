import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/validators.dart';
import '../../auth_routes.dart';
import '../../data/auth_repository.dart';
import '../providers/auth_providers.dart';
import '../widgets/auth_ui.dart';
import 'package:wts/core/l10n/tr_text.dart';

const LinearGradient _kButtonGradient = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: AuthColors.onboardingButton,
);

TextStyle _title() => authText(
  size: 26,
  weight: FontWeight.w800,
  color: AuthColors.navy,
  letterSpacing: -0.7,
  height: 1.2,
);

TextStyle _body() => authText(
  size: 13.5,
  weight: FontWeight.w500,
  color: AuthColors.ink,
  height: 1.5,
);

/// "Ingat kata sandimu? Masuk ke WTS".
class _BackToLogin extends StatefulWidget {
  const _BackToLogin();

  @override
  State<_BackToLogin> createState() => _BackToLoginState();
}

class _BackToLoginState extends State<_BackToLogin> {
  late final TapGestureRecognizer _tap = TapGestureRecognizer()
    ..onTap = () {
      FocusScope.of(context).unfocus();
      context.go(AuthRoutes.login);
    };

  @override
  void dispose() {
    _tap.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        style: authText(
          size: 11.5,
          weight: FontWeight.w500,
          color: AuthColors.legalGrey,
        ),
        children: [
          const TextSpan(text: 'Ingat kata sandimu? '),
          TextSpan(
            text: 'Masuk ke WTS',
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: AuthColors.navy,
            ),
            recognizer: _tap,
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 1. Lupa kata sandi? (isi email)
// ---------------------------------------------------------------------------

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final TextEditingController _email = TextEditingController();
  String? _error;
  bool _sending = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  String get _fullEmail {
    // Email harus lengkap (nama@nusaputra.ac.id), tidak ditambah otomatis.
    return _email.text.trim();
  }

  Future<void> _send() async {
    FocusScope.of(context).unfocus();
    final problem = Validators.email(_fullEmail);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await ref.read(authControllerProvider.notifier).requestReset(_fullEmail);
      if (!mounted) return;
      context.push(AuthRoutes.forgotOtp);
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _sending = false);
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
            padding: const EdgeInsets.only(bottom: 24),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: AuthBackButton(
                      onTap: () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go(AuthRoutes.login);
                        }
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                const AuthMascot('assets/images/mascot_lupa_sandi.webp'),
                const SizedBox(height: 14),
                Text('Lupa kata sandi?', style: _title()),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 36),
                  child: Text(
                    'Masukkan email kampus yang terdaftar di akun WTS. Kami akan mengirimkan kode verifikasi untuk mengatur ulang kata sandimu.',
                    textAlign: TextAlign.center,
                    style: _body(),
                  ),
                ),
                const SizedBox(height: 22),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: AuthPillField(
                    controller: _email,
                    hintText: 'Masukan email kampus',
                    icon: Icons.mail_outline_rounded,
                    iconColor: AuthColors.navy,
                    height: 48,
                    borderColor: const Color(0xFF6B7280),
                    textStyle: authText(
                      size: 14,
                      weight: FontWeight.w500,
                      color: AuthColors.navy,
                    ),
                    hintStyle: authText(
                      size: 13.5,
                      weight: FontWeight.w500,
                      color: const Color(0xFF6B7280),
                    ),
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    errorText: _error,
                    enabled: !_sending,
                    onChanged: (_) {
                      if (_error != null) setState(() => _error = null);
                    },
                    onSubmitted: (_) => _send(),
                  ),
                ),
                const SizedBox(height: 18),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: AuthPrimaryButton(
                    label: 'Kirim kode verifikasi',
                    height: 48,
                    fontSize: 15,
                    gradient: _kButtonGradient,
                    loading: _sending,
                    onPressed: _send,
                  ),
                ),
                const SizedBox(height: 14),
                const _BackToLogin(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 3. Buat kata sandi baru
// ---------------------------------------------------------------------------

class NewPasswordScreen extends ConsumerStatefulWidget {
  const NewPasswordScreen({super.key});

  @override
  ConsumerState<NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState extends ConsumerState<NewPasswordScreen> {
  final TextEditingController _password = TextEditingController();
  final TextEditingController _confirm = TextEditingController();
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!ref.read(authControllerProvider).resetVerified) {
        context.go(AuthRoutes.forgot);
      }
    });
  }

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  bool get _ready =>
      PasswordRules.valid(_password.text) &&
      _confirm.text.isNotEmpty &&
      _confirm.text == _password.text;

  Future<void> _save() async {
    if (!_ready || _saving) {
      if (_confirm.text.isNotEmpty && _confirm.text != _password.text) {
        setState(() => _error = 'Konfirmasi kata sandi tidak sama');
      }
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(authControllerProvider.notifier)
          .saveNewPassword(_password.text);
      if (!mounted) return;
      context.go(AuthRoutes.forgotDone);
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final label = authText(
      size: 12.5,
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
            padding: const EdgeInsets.only(bottom: 24),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: AuthBackButton(
                      onTap: () => context.go(AuthRoutes.forgot),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                const AuthMascot('assets/images/mascot_sandi_baru.webp'),
                const SizedBox(height: 14),
                Text('Buat kata sandi baru', style: _title()),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 36),
                  child: Text(
                    'Kode sudah diverifikasi. Pilih kata sandi yang belum pernah kamu pakai.',
                    textAlign: TextAlign.center,
                    style: _body(),
                  ),
                ),
                const SizedBox(height: 18),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Kata sandi baru', style: label),
                      const SizedBox(height: 6),
                      AuthPasswordField(
                        controller: _password,
                        hintText: 'Buat kata sandi baru',
                        enabled: !_saving,
                        textInputAction: TextInputAction.next,
                        onChanged: (_) => setState(() => _error = null),
                      ),
                      PasswordRulesView(password: _password.text),
                      const SizedBox(height: 14),
                      Text('Konfirmasi kata sandi', style: label),
                      const SizedBox(height: 6),
                      AuthPasswordField(
                        controller: _confirm,
                        hintText: 'Ulangi kata sandi baru',
                        enabled: !_saving,
                        textInputAction: TextInputAction.done,
                        errorText: _error,
                        onChanged: (_) => setState(() => _error = null),
                        onSubmitted: (_) => _save(),
                      ),
                      const SizedBox(height: 20),
                      Opacity(
                        opacity: _ready ? 1 : 0.45,
                        child: AuthPrimaryButton(
                          label: 'Simpan kata sandi',
                          height: 48,
                          fontSize: 15,
                          gradient: _kButtonGradient,
                          loading: _saving,
                          onPressed: _save,
                        ),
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
}

// ---------------------------------------------------------------------------
// 4. Kata sandi berhasil diubah
// ---------------------------------------------------------------------------

class PasswordDoneScreen extends StatelessWidget {
  const PasswordDoneScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(AuthRoutes.login);
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: kAuthOverlay,
        child: Scaffold(
          backgroundColor: AuthColors.page,
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const AuthMascot(
                      'assets/images/mascot_sandi_sukses.webp',
                      height: 190,
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Kata sandi berhasil\ndiubah!',
                      textAlign: TextAlign.center,
                      style: _title(),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        'Kata sandi akun WTS-mu berhasil diperbarui. Sekarang, kamu bisa masuk kembali menggunakan kata sandi barumu.',
                        textAlign: TextAlign.center,
                        style: _body(),
                      ),
                    ),
                    const SizedBox(height: 22),
                    AuthPrimaryButton(
                      label: 'Masuk ke WTS',
                      height: 48,
                      fontSize: 15,
                      gradient: _kButtonGradient,
                      onPressed: () => context.go(AuthRoutes.login),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
