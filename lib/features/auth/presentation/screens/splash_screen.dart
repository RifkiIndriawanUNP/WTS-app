import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/storage/app_prefs.dart';
import '../../auth_routes.dart';
import '../providers/auth_providers.dart';
import '../widgets/auth_ui.dart';
import 'package:wts/core/l10n/tr_text.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _boot();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Siapkan gambar logo sebelum frame pertama selesai digambar.
    precacheImage(const AssetImage('assets/images/logo_mark.webp'), context);
  }

  Future<void> _boot() async {
    final minDelay = Future<void>.delayed(const Duration(milliseconds: 1200));
    final user = await ref.read(authControllerProvider.notifier).restore();
    final seenIntro = await AppPrefs.hasSeenIntro();
    await minDelay;
    if (!mounted) {
      return;
    }

    if (user != null) {
      context.go(AuthRoutes.home);
    } else if (seenIntro) {
      context.go(AuthRoutes.login);
    } else {
      context.go(AuthRoutes.intro);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: kAuthOverlay,
      child: Scaffold(
        backgroundColor: AuthColors.onboardingPage,
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Center(
                  // Logo langsung tampil (tanpa fade dari transparan); hanya
                  // sedikit membesar supaya terasa hidup.
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.94, end: 1),
                    duration: const Duration(milliseconds: 380),
                    curve: Curves.easeOut,
                    builder: (context, t, child) =>
                        Transform.scale(scale: t, child: child),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const WtsWordmark(iconWidth: 96, fontSize: 56),
                        const SizedBox(height: 14),
                        Text(
                          'Want to Sell, Want to Share',
                          style: authText(
                            size: 15,
                            weight: FontWeight.w500,
                            color: AuthColors.slate,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 28),
                child: Text(
                  'Khusus mahasiswa Universitas Nusa Putra',
                  style: authText(
                    size: 13,
                    weight: FontWeight.w500,
                    color: AuthColors.legalGrey,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
