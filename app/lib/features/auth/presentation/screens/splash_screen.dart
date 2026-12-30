import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/storage/app_prefs.dart';
import '../../auth_routes.dart';
import '../providers/auth_providers.dart';
import '../widgets/auth_ui.dart';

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

  Future<void> _boot() async {
    final minDelay = Future<void>.delayed(const Duration(milliseconds: 1700));
    final controller = ref.read(authControllerProvider.notifier);
    final user = await controller.restore();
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
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 900),
                    curve: Curves.easeOutBack,
                    builder: (context, t, child) => Opacity(
                      opacity: t < 0 ? 0.0 : (t > 1 ? 1.0 : t),
                      child: Transform.scale(
                        scale: 0.85 + 0.15 * t,
                        child: child,
                      ),
                    ),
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
