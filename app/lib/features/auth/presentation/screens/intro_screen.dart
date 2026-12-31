import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/storage/app_prefs.dart';
import '../../auth_routes.dart';
import '../../domain/legal_texts.dart';
import '../widgets/auth_ui.dart';
import '../widgets/legal_sheet.dart';
import '../../../../shared/widgets/app_icons.dart';

class _Slide {
  const _Slide({
    required this.image,
    required this.width,
    required this.title,
    required this.body,
  });

  final String image;

  /// Lebar asli ilustrasi (piksel); dipakai apa adanya agar tajam seperti desain.
  final double width;
  final String title;
  final String body;
}

const List<_Slide> _slides = [
  _Slide(
    image: 'assets/images/onboarding_1_welcome.webp',
    width: 403,
    title: 'Selamat datang di WTS!',
    body: 'Marketplace dan komunitas digital khusus warga Nusa Putra. Jual, sewa, dan berbagi bareng satu kampus.',
  ),
  _Slide(
    image: 'assets/images/onboarding_3_diskusi.webp',
    width: 336,
    title: 'Diskusi bebas, tanya tanpa ragu',
    body: 'Cari info, tukar pendapat, atau sebar kuesioner TA. Mau anonim? Bisa. Identitasmu tetap aman.',
  ),
  _Slide(
    image: 'assets/images/onboarding_4_komunitas.webp',
    width: 342,
    title: 'Eksklusif untuk civitas Nusa Putra',
    body: 'Masuk langsung pakai email @nusaputra.ac.id. Tanpa proses daftar yang ribet, akunmu langsung aktif.',
  ),
  _Slide(
    image: 'assets/images/onboarding_2_market.webp',
    width: 392,
    title: 'Eksklusif untuk civitas Nusa Putra',
    body: 'Masuk langsung pakai email @nusaputra.ac.id. Tanpa proses daftar yang ribet, akunmu langsung aktif.',
  ),
];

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

  Future<void> _finish() async {
    await AppPrefs.markIntroSeen();
    if (!mounted) {
      return;
    }
    context.go(AuthRoutes.login);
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
              const Padding(
                padding: EdgeInsets.fromLTRB(21, 6, 15, 0),
                child: _IntroHeader(),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pages,
                  itemCount: _slides.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (context, i) => _SlidePage(slide: _slides[i]),
                ),
              ),
              const SizedBox(height: 4),
              _Dots(count: _slides.length, index: _index),
              const SizedBox(height: 26),
              const _CampusEmailChip(),
              const SizedBox(height: 22),
              const _LegalNote(),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.fromLTRB(23, 0, 23, 20),
                child: AuthPrimaryButton(
                  label: 'Masuk',
                  height: 58,
                  fontSize: 20,
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: AuthColors.onboardingButton,
                  ),
                  onPressed: _finish,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IntroHeader extends StatelessWidget {
  const _IntroHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const WtsWordmark(),
        Material(
          color: Colors.white,
          shape: const StadiumBorder(
            side: BorderSide(color: Color(0xFFD9DEEA), width: 1),
          ),
          elevation: 1.5,
          shadowColor: const Color(0x1A1E293B),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Saat ini WTS tersedia dalam Bahasa Indonesia'),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const WIcon(
                    Icons.language_rounded,
                    size: 18,
                    color: Color(0xFF475569),
                  ),
                  const SizedBox(width: 7),
                  Text(
                    'ID',
                    style: authText(
                      size: 14,
                      weight: FontWeight.w600,
                      color: const Color(0xFF334155),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SlidePage extends StatelessWidget {
  const _SlidePage({required this.slide});

  final _Slide slide;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Padding(
            padding: const EdgeInsets.only(top: 20),
            child: LayoutBuilder(
              builder: (context, box) {
                final w = slide.width < box.maxWidth
                    ? slide.width
                    : box.maxWidth;
                return Image.asset(
                  slide.image,
                  width: w,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.high,
                );
              },
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(44, 6, 44, 6),
          child: SizedBox(
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  slide.title,
                  style: authText(
                    size: 28,
                    weight: FontWeight.w800,
                    color: AuthColors.navy,
                    height: 1.22,
                    letterSpacing: -0.6,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  slide.body,
                  style: authText(
                    size: 16,
                    weight: FontWeight.w500,
                    color: AuthColors.slate,
                    height: 1.55,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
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
            width: i == index ? 32 : 9,
            height: 9,
            decoration: BoxDecoration(
              color: i == index ? AuthColors.indigo : AuthColors.dotOff,
              borderRadius: BorderRadius.circular(9),
            ),
          ),
      ],
    );
  }
}

class _CampusEmailChip extends StatelessWidget {
  const _CampusEmailChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(40),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F1E293B),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const WIcon(
            Icons.mail_outline_rounded,
            size: 19,
            color: AuthColors.indigo,
          ),
          const SizedBox(width: 9),
          Text(
            'Khusus email @nusaputra.ac.id',
            style: authText(
              size: 13.5,
              weight: FontWeight.w600,
              color: const Color(0xFF1E293B),
            ),
          ),
        ],
      ),
    );
  }
}

class _LegalNote extends StatefulWidget {
  const _LegalNote();

  @override
  State<_LegalNote> createState() => _LegalNoteState();
}

class _LegalNoteState extends State<_LegalNote> {
  late final TapGestureRecognizer _terms = TapGestureRecognizer()
    ..onTap = () => showLegalSheet(
      context,
      title: 'Ketentuan Layanan',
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
      size: 12,
      weight: FontWeight.w500,
      color: AuthColors.legalGrey,
      height: 1.35,
    );
    final link = authText(
      size: 12,
      weight: FontWeight.w500,
      color: AuthColors.indigo,
      height: 1.35,
      decoration: TextDecoration.underline,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Text.rich(
        TextSpan(
          style: base,
          children: [
            const TextSpan(text: 'Dengan melanjutkan, kamu setuju dengan '),
            TextSpan(
              text: 'Ketentuan Layanan',
              style: link,
              recognizer: _terms,
            ),
            const TextSpan(text: ' & '),
            TextSpan(
              text: 'Kebijakan Privasi',
              style: link,
              recognizer: _privacy,
            ),
            const TextSpan(text: ' WTS.'),
          ],
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}
