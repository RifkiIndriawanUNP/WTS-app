import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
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
import '../widgets/legal_sheet.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final TextEditingController _email = TextEditingController();
  String? _error;
  bool _sending = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    FocusScope.of(context).unfocus();
    final problem = Validators.email(_email.text);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }

    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await ref.read(authControllerProvider.notifier).requestOtp(_email.text);
      if (!mounted) {
        return;
      }
      context.push(AuthRoutes.otp);
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = _sending;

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
                  padding: const EdgeInsets.fromLTRB(28, 18, 28, 0),
                  child: Image.asset(
                    'assets/images/logo_wts.png',
                    width: 106,
                    filterQuality: FilterQuality.high,
                  ),
                ),
                const SizedBox(height: 51),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 31),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Halo, kawan kampus!',
                        style: authText(
                          size: 31,
                          weight: FontWeight.w800,
                          color: AuthColors.navy,
                          letterSpacing: -0.8,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Masuk pakai akun kampusmu untuk jual, sewa, dan berbagi. Akunmu otomatis dibuat saat pertama kali masuk.',
                        style: authText(
                          size: 16,
                          weight: FontWeight.w500,
                          color: AuthColors.ink,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 42),
                Center(
                  child: Text(
                    'Khusus akun @${AppConstants.campusEmailDomain}',
                    style: authText(
                      size: 16,
                      weight: FontWeight.w700,
                      color: AuthColors.ink,
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 38),
                  child: Column(
                    children: [
                      AuthPillField(
                        controller: _email,
                        hintText: 'nama@${AppConstants.campusEmailDomain}',
                        icon: Icons.mail_outline_rounded,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.email],
                        errorText: _error,
                        enabled: !busy,
                        onChanged: (_) {
                          if (_error != null) setState(() => _error = null);
                        },
                        onSubmitted: (_) => _sendCode(),
                      ),
                      const SizedBox(height: 24),
                      AuthOutlinedButton(
                        label: 'Kirim kode ke email',
                        loading: _sending,
                        onPressed: _sendCode,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 31),
                  child: Center(child: _LegalText()),
                ),
              ],
            ),
          ),
        ),
      ),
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
    final link = base.copyWith(fontWeight: FontWeight.w800);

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
        ],
      ),
      textAlign: TextAlign.center,
    );
  }
}
