import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../shared/widgets/app_icons.dart';
import '../../../../core/theme/app_type.dart';

/// Warna layar autentikasi, diambil dari desain.
abstract final class AuthColors {
  static const Color page = Colors.white;
  static const Color onboardingPage = Color(0xFFFCFDFE);

  static const Color navy = Color(0xFF0F172A); // judul
  static const Color blue = Color(0xFF0A31A9); // tombol utama, progres
  static const Color ink = Color(0xFF22448A); // teks isi biru tua
  static const Color digit = Color(0xFF0B2368); // angka OTP
  static const Color outline = Color(0xFF1349B8); // garis kolom profil
  static const Color otpBorder = Color(0xFF0C359E);
  static const Color cream = Color(0xFFFCF5EC); // isi kotak OTP
  static const Color creamSoft = Color(0xFFFDFCF9); // isi avatar
  static const Color track = Color(0xFFE8DEF8);
  static const Color infoBg = Color(0xFFDCF0FC);
  static const Color fieldBorder = Color(0xFF1D1B20);
  static const Color success = Color(0xFF15803D);
  static const Color error = Color(0xFFDC2626);

  // Onboarding
  static const Color indigo = Color(0xFF4F46E5);
  static const Color orange = Color(0xFFF97316);
  static const Color slate = Color(0xFF475569);
  static const Color legalGrey = Color(0xFF6E7D92);
  static const Color dotOff = Color(0xFFBEC7D4);
  static const List<Color> onboardingButton = [
    Color(0xFF2744D4),
    Color(0xFF4470F8),
  ];
}

/// Gaya teks Plus Jakarta Sans yang dipakai hampir di semua layar auth.
TextStyle authText({
  double size = 16,
  FontWeight weight = FontWeight.w500,
  Color color = AuthColors.ink,
  double? height,
  double? letterSpacing,
  TextDecoration? decoration,
  Color? decorationColor,
}) {
  return GoogleFonts.plusJakartaSans(
    fontSize: AppType.scale(size),
    fontWeight: weight,
    color: color,
    height: height ?? AppType.bodyHeight,
    letterSpacing: letterSpacing,
    decoration: decoration,
    decorationColor: decorationColor ?? color,
  );
}

/// Bar status gelap di atas latar terang.
const SystemUiOverlayStyle kAuthOverlay = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.dark,
  statusBarBrightness: Brightness.light,
);

// ---------------------------------------------------------------------------
// Tombol
// ---------------------------------------------------------------------------

/// Tombol utama berbentuk pil. Warna polos [AuthColors.blue] atau [gradient].
class AuthPrimaryButton extends StatelessWidget {
  const AuthPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.leading,
    this.height = AppType.buttonHeight,
    this.gradient,
    this.fontSize = 18,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final Widget? leading;
  final double height;
  final Gradient? gradient;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !loading;
    final shadowColor = gradient != null
        ? const Color(0xFF3B5BDB)
        : AuthColors.blue;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(height),
        boxShadow: [
          BoxShadow(
            color: shadowColor.withValues(alpha: 0.28),
            blurRadius: 22,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Material(
        color: gradient == null ? AuthColors.blue : Colors.transparent,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: gradient == null
              ? null
              : BoxDecoration(gradient: gradient),
          child: InkWell(
            onTap: enabled ? onPressed : null,
            child: SizedBox(
              height: height,
              width: double.infinity,
              child: Center(
                child: loading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: Colors.white,
                        ),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (leading != null) ...[
                            leading!,
                            const SizedBox(width: 14),
                          ],
                          Text(
                            label,
                            style: authText(
                              size: fontSize,
                              weight: FontWeight.w700,
                              color: Colors.white,
                            ),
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

/// Tombol putih dengan garis tepi (mis. "Kirim kode ke email").
class AuthOutlinedButton extends StatelessWidget {
  const AuthOutlinedButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const StadiumBorder(
        side: BorderSide(color: Color(0xFF2C2C2C), width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: loading ? null : onPressed,
        child: SizedBox(
          height: AppType.buttonHeight,
          width: double.infinity,
          child: Center(
            child: loading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: Colors.black,
                    ),
                  )
                : Text(
                    label,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Colors.black,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Kolom isian berbentuk pil
// ---------------------------------------------------------------------------

class _PillShell extends StatelessWidget {
  const _PillShell({
    required this.child,
    required this.borderColor,
    required this.borderWidth,
    this.height = AppType.buttonHeight,
    this.onTap,
  });

  final Widget child;
  final Color borderColor;
  final double borderWidth;
  final double height;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: StadiumBorder(
        side: BorderSide(color: borderColor, width: borderWidth),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: height,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Kolom isian teks berbentuk pil + pesan galat di bawahnya.
class AuthPillField extends StatelessWidget {
  const AuthPillField({
    super.key,
    required this.controller,
    this.hintText,
    this.icon,
    this.iconColor = AuthColors.ink,
    this.textStyle,
    this.hintStyle,
    this.borderColor = AuthColors.fieldBorder,
    this.borderWidth = 1,
    this.height = AppType.buttonHeight,
    this.prefixText,
    this.suffix,
    this.errorText,
    this.enabled = true,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.inputFormatters,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String? hintText;
  final IconData? icon;
  final Color iconColor;
  final TextStyle? textStyle;
  final TextStyle? hintStyle;
  final Color borderColor;
  final double borderWidth;
  final double height;
  final String? prefixText;
  final Widget? suffix;
  final String? errorText;
  final bool enabled;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final style =
        textStyle ??
        GoogleFonts.roboto(
          fontSize: 14,
          letterSpacing: 0.5,
          color: const Color(0xFF1D1B20),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PillShell(
          borderColor: errorText != null ? AuthColors.error : borderColor,
          borderWidth: borderWidth,
          height: height,
          child: Row(
            children: [
              if (icon != null) ...[
                WIcon(icon, size: 22, color: iconColor),
                const SizedBox(width: 14),
              ],
              if (prefixText != null) Text(prefixText!, style: style),
              Expanded(
                child: TextField(
                  controller: controller,
                  enabled: enabled,
                  keyboardType: keyboardType,
                  textInputAction: textInputAction,
                  autofillHints: autofillHints,
                  inputFormatters: inputFormatters,
                  onChanged: onChanged,
                  onSubmitted: onSubmitted,
                  cursorColor: AuthColors.blue,
                  style: style,
                  decoration: InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                    hintText: hintText,
                    hintStyle:
                        hintStyle ??
                        style.copyWith(color: const Color(0xFF49454F)),
                  ),
                ),
              ),
              if (suffix != null) ...[const SizedBox(width: 8), suffix!],
            ],
          ),
        ),
        if (errorText != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
            child: Text(
              errorText!,
              style: authText(
                size: 12.5,
                weight: FontWeight.w600,
                color: AuthColors.error,
              ),
            ),
          ),
      ],
    );
  }
}

/// Kolom pilihan (dropdown) berbentuk pil.
class AuthSelectField extends StatelessWidget {
  const AuthSelectField({
    super.key,
    required this.icon,
    required this.hintText,
    required this.onTap,
    this.value,
  });

  final IconData icon;
  final String hintText;
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasValue = value != null;
    return _PillShell(
      borderColor: AuthColors.outline,
      borderWidth: 1.5,
      height: 44,
      onTap: onTap,
      child: Row(
        children: [
          WIcon(icon, size: 22, color: AuthColors.ink),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              hasValue ? value! : hintText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: authText(
                size: 16,
                weight: FontWeight.w600,
                color: hasValue ? AuthColors.navy : AuthColors.ink,
              ),
            ),
          ),
          const WIcon(
            Icons.keyboard_arrow_down_rounded,
            size: 26,
            color: AuthColors.ink,
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Logo
// ---------------------------------------------------------------------------

/// Logo "W" + tulisan "wts." (tulisan dibuat dengan teks, titik oranye).
class WtsWordmark extends StatelessWidget {
  const WtsWordmark({super.key, this.iconWidth = 53, this.fontSize = 31});

  final double iconWidth;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Image.asset(
          'assets/images/logo_wts.png',
          width: iconWidth,
          filterQuality: FilterQuality.high,
        ),
        const SizedBox(width: 3),
        Padding(
          padding: EdgeInsets.only(bottom: iconWidth * 0.02),
          child: Text.rich(
            TextSpan(
              style: authText(
                size: fontSize,
                weight: FontWeight.w800,
                color: AuthColors.navy,
                letterSpacing: -0.5,
                height: 1,
              ),
              children: const [
                TextSpan(text: 'wts'),
                TextSpan(
                  text: '.',
                  style: TextStyle(color: AuthColors.orange),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Logo "G" Google berwarna, digambar manual (tanpa berkas gambar).
class GoogleMark extends StatelessWidget {
  const GoogleMark({super.key, this.size = 28});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
      ),
      padding: EdgeInsets.all(size * 0.2),
      child: CustomPaint(painter: _GoogleGPainter()),
    );
  }
}

class _GoogleGPainter extends CustomPainter {
  const _GoogleGPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final stroke = s * 0.26;
    final center = Offset(size.width / 2, size.height / 2);
    final rect = Rect.fromCircle(center: center, radius: s / 2 - stroke / 2);

    Paint arc(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    const deg = 3.14159265358979 / 180;
    canvas.drawArc(
      rect,
      -135 * deg,
      90 * deg,
      false,
      arc(const Color(0xFFEA4335)),
    );
    canvas.drawArc(
      rect,
      135 * deg,
      90 * deg,
      false,
      arc(const Color(0xFFFBBC05)),
    );
    canvas.drawArc(
      rect,
      45 * deg,
      90 * deg,
      false,
      arc(const Color(0xFF34A853)),
    );
    canvas.drawArc(rect, 0, 45 * deg, false, arc(const Color(0xFF4285F4)));

    // Batang horizontal biru di tengah.
    canvas.drawRect(
      Rect.fromLTRB(
        center.dx - 0.5,
        center.dy - stroke / 2,
        size.width,
        center.dy + stroke / 2,
      ),
      Paint()..color = const Color(0xFF4285F4),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
