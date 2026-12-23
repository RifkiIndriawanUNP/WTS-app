import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:wts/core/theme/dark_filter.dart';
import 'package:wts/shared/widgets/wts_logo.dart';

import '../../../../core/storage/app_prefs.dart';
import '../../auth_routes.dart';
import '../widgets/auth_ui.dart';
import 'package:wts/core/l10n/tr_text.dart';

class _Slide {
  const _Slide({
    required this.image,
    required this.lineA,
    required this.lineB,
    required this.body,
    this.blueFirst = false,
    this.lineC = '',
  });

  final String image;

  /// Baris judul pertama (hitam). Bila [blueFirst] true, kata terakhir
  /// baris pertama ditulis biru (mis. "WTS!").
  final String lineA;
  final String lineB;
  final String body;
  final bool blueFirst;

  /// Lanjutan judul setelah bagian biru (hitam), mis. " di Kampus".
  final String lineC;
}

const List<_Slide> _slides = [
  _Slide(
    image: 'assets/images/onboarding_1_welcome.webp',
    lineA: 'Selamat datang\ndi ',
    lineB: 'WTS!',
    blueFirst: true,
    body:
        'Marketplace dan komunitas digital khusus mahasiswa. Cari teman, sewa dan berbagai barang teman sekampus.',
  ),
  _Slide(
    image: 'assets/images/onboarding_2_market.webp',
    lineA: 'Jual beli praktis,\n',
    lineB: 'COD',
    lineC: ' di Kampus',
    body:
        'Pasang barang, chat pembeli, lalu sepakat COD di kantin. Cepat, aman, sesama mahasiswa.',
  ),
  _Slide(
    image: 'assets/images/onboarding_3_diskusi.webp',
    lineA: 'Diskusi bebas,\n',
    lineB: 'tanya tanpa ragu',
    body:
        'Cari info, tukar pendapat, atau sebar kuesioner. Identitasmu tetap aman!',
  ),
  _Slide(
    image: 'assets/images/onboarding_4_komunitas.webp',
    lineA: 'Komunitas Aman\n',
    lineB: 'Khusus Mahasiswa',
    body:
        'Verifikasi dengan email kampus agar setiap transaksi, diskusi, dan janjian ketemu tetap aman dan terpercaya.',
  ),
];

const Color _kTitleBlue = Color(0xFF2F6BEA);

/// Pengenalan WTS (tampil sekali pada pemakaian pertama).
class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  final PageController _pages = PageController();
  int _index = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  bool get _isLast => _index == _slides.length - 1;

  Future<void> _finish([String route = AuthRoutes.login]) async {
    await AppPrefs.markIntroSeen();
    if (!mounted) {
      return;
    }
    context.go(route);
  }

  void _next() {
    if (_isLast) {
      _finish(AuthRoutes.register);
    } else {
      _pages.nextPage(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: kAuthOverlay,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFBFD8FB), Color(0xFFEAF2FE), Colors.white],
              stops: [0, 0.45, 0.8],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 22, 0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const WtsLogo(width: 120),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _finish,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 10,
                          ),
                          child: Text(
                            'Lewati',
                            style: authText(
                              size: 14,
                              weight: FontWeight.w500,
                              color: AuthColors.navy,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _pages,
                    itemCount: _slides.length,
                    onPageChanged: (i) => setState(() => _index = i),
                    itemBuilder: (context, i) => _SlidePage(slide: _slides[i]),
                  ),
                ),
                _Dots(count: _slides.length, index: _index),
                const SizedBox(height: 36),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 22),
                  child: AnimatedSize(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOut,
                    alignment: Alignment.topCenter,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Slide terakhir (desain): "Daftar Sekarang" + "Masuk".
                        AuthPrimaryButton(
                          label: _isLast ? 'Daftar Sekarang' : 'Next',
                          height: 58,
                          fontSize: 18,
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: AuthColors.onboardingButton,
                          ),
                          onPressed: _next,
                        ),
                        if (_isLast) ...[
                          const SizedBox(height: 12),
                          _OutlineBlueButton(
                            label: 'Masuk',
                            onPressed: () => _finish(AuthRoutes.login),
                          ),
                        ],
                      ],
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
}

class _SlidePage extends StatelessWidget {
  const _SlidePage({required this.slide});

  final _Slide slide;

  @override
  Widget build(BuildContext context) {
    final black = authText(
      size: 28,
      weight: FontWeight.w800,
      color: AuthColors.navy,
      height: 1.22,
      letterSpacing: -0.6,
    );
    final blue = black.copyWith(color: _kTitleBlue);

    return LayoutBuilder(
      builder: (context, box) {
        final side = (box.maxWidth - 48).clamp(0.0, 353.0);
        final imageH = (side * 0.92).clamp(0.0, box.maxHeight * 0.52);
        return SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          child: Column(
            children: [
              const SizedBox(height: 26),
              Container(
                width: side,
                height: imageH,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x401E5BD8),
                      blurRadius: 28,
                      offset: Offset(0, 14),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: Undarken(
                    child: Image.asset(
                      slide.image,
                      fit: BoxFit.cover,
                      filterQuality: FilterQuality.high,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 34),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 36),
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: slide.lineA,
                        style: black,
                      ),
                      TextSpan(text: slide.lineB, style: blue),
                      if (slide.lineC.isNotEmpty)
                        TextSpan(text: slide.lineC, style: black),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: Text(
                  slide.body,
                  textAlign: TextAlign.center,
                  style: authText(
                    size: 14.5,
                    weight: FontWeight.w500,
                    color: AuthColors.slate,
                    height: 1.55,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: i == index ? 26 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: i == index ? _kTitleBlue : const Color(0xFFC9D6EA),
              borderRadius: BorderRadius.circular(8),
            ),
          ),
      ],
    );
  }
}

/// Tombol putih berbingkai biru (slide terakhir onboarding, tombol "Masuk").
class _OutlineBlueButton extends StatelessWidget {
  const _OutlineBlueButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const StadiumBorder(
        side: BorderSide(color: Color(0xFF4A63D8), width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: SizedBox(
          height: 58,
          width: double.infinity,
          child: Center(
            child: Text(
              label,
              style: authText(
                size: 18,
                weight: FontWeight.w700,
                color: const Color(0xFF2F4FD0),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
