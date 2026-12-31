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

/// Setelah OTP lupa kata sandi: langsung masuk, atau ubah kata sandi dulu.
class RecoveryScreen extends ConsumerStatefulWidget {
  const RecoveryScreen({super.key});

  @override
  ConsumerState<RecoveryScreen> createState() => _RecoveryScreenState();
}

class _RecoveryScreenState extends ConsumerState<RecoveryScreen> {
  final TextEditingController _password = TextEditingController();
  final TextEditingController _confirm = TextEditingController();
  bool _changing = false;
  bool _busy = false;
  String? _passwordError;
  String? _confirmError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (ref.read(authControllerProvider).purpose != OtpPurpose.recovery) {
        context.go(AuthRoutes.login);
      }
    });
  }

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _enter() {
    final hasProfile = ref
        .read(authControllerProvider.notifier)
        .finishRecovery();
    context.go(hasProfile ? AuthRoutes.home : AuthRoutes.setupProfile);
  }

  Future<void> _save() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _passwordError = Validators.password(_password.text);
      _confirmError = _confirm.text == _password.text
          ? null
          : 'Kata sandi tidak sama';
    });
    if (_passwordError != null || _confirmError != null) return;

    setState(() => _busy = true);
    try {
      await ref
          .read(authControllerProvider.notifier)
          .setPassword(_password.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kata sandi tersimpan')),
      );
      _enter();
    } on AuthException catch (e) {
      if (mounted) setState(() => _passwordError = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _cancel() async {
    await ref.read(authControllerProvider.notifier).signOut();
    if (mounted) context.go(AuthRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _cancel();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: kAuthOverlay,
        child: Scaffold(
          backgroundColor: AuthColors.page,
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(28, 12, 28, 24),
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: AuthBackButton(onPressed: _cancel),
                  ),
                  const SizedBox(height: 32),
                  AuthMascot(
                    _changing
                        ? 'assets/images/mascot_sandi_baru.webp'
                        : 'assets/images/mascot_sandi_sukses.webp',
                  ),
                  const SizedBox(height: 32),
                  Text(
                    _changing ? 'Buat kata sandi baru' : 'Email terverifikasi',
                    textAlign: TextAlign.center,
                    style: authText(
                      size: 27,
                      weight: FontWeight.w800,
                      color: AuthColors.navy,
                      letterSpacing: -0.7,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _changing
                        ? 'Pakai kata sandi ini saat masuk berikutnya.'
                        : 'Kamu bisa langsung masuk atau mengubah kata sandi dulu.',
                    textAlign: TextAlign.center,
                    style: authText(size: 14, height: 1.6),
                  ),
                  const SizedBox(height: 24),
                  if (_changing) ...[
                    AuthPasswordField(
                      controller: _password,
                      hintText: 'Kata sandi baru',
                      isNew: true,
                      enabled: !_busy,
                      errorText: _passwordError,
                      onChanged: (_) => setState(() => _passwordError = null),
                    ),
                    const SizedBox(height: 8),
                    PasswordChecklist(password: _password.text),
                    const SizedBox(height: 14),
                    AuthPasswordField(
                      controller: _confirm,
                      hintText: 'Ulangi kata sandi baru',
                      isNew: true,
                      enabled: !_busy,
                      errorText: _confirmError,
                      textInputAction: TextInputAction.done,
                      onChanged: (_) => setState(() => _confirmError = null),
                      onSubmitted: (_) => _save(),
                    ),
                    const SizedBox(height: 20),
                    AuthPrimaryButton(
                      label: 'Simpan dan masuk',
                      loading: _busy,
                      onPressed: _save,
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _busy ? null : _enter,
                      child: const Text('Lewati, langsung masuk'),
                    ),
                  ] else ...[
                    AuthPrimaryButton(label: 'Langsung masuk', onPressed: _enter),
                    const SizedBox(height: 14),
                    AuthOutlinedButton(
                      label: 'Ubah kata sandi',
                      onPressed: () => setState(() => _changing = true),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
