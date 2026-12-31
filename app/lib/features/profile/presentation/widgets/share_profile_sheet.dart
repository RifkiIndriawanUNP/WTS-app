import 'package:wts/core/theme/dark_palette.dart';
import 'package:wts/shared/widgets/wts_overlay.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../domain/public_profile.dart';
import '../../../../shared/widgets/app_ui.dart';
import '../../../../shared/widgets/app_icons.dart';
import '../../../../shared/widgets/glass_surface.dart';

import 'package:wts/core/l10n/tr_text.dart';

/// Tautan publik profil (tanpa skema), mis. `wts.share/u/nadiaf`.
String profileShareLink(String username) => 'wts.share/u/$username';

/// Lembar bawah "Bagikan profil".
Future<void> showShareProfileSheet(
  BuildContext context, {
  required PublicProfile profile,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: kWtsBarrierColor,
    builder: (_) => _ShareProfileSheet(profile: profile),
  );
}

class _ShareProfileSheet extends StatelessWidget {
  const _ShareProfileSheet({required this.profile});

  final PublicProfile profile;

  String get _link => profileShareLink(profile.username);

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: 'https://$_link'));
    if (context.mounted) {
      showSnack(context, 'Tautan disalin');
    }
  }

  Future<void> _open(BuildContext context, Uri uri) async {
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && context.mounted) {
        showSnack(context, 'Aplikasi tidak bisa dibuka');
      }
    } on Exception {
      if (context.mounted) {
        showSnack(context, 'Aplikasi tidak bisa dibuka');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final url = 'https://$_link';
    final text = Uri.encodeComponent(
      'Lihat profil @${profile.username} di WTS',
    );
    final encUrl = Uri.encodeComponent(url);
    final yy = profile.angkatan == null ? '' : " '${profile.angkatan! % 100}";
    final subtitle = profile.prodiName == null
        ? '@${profile.username}'
        : '@${profile.username} · ${profile.prodiName}$yy';
    final shownName = (profile.displayName ?? '').trim().isNotEmpty
        ? profile.displayName!.trim()
        : '@${profile.username}';

    return GlassSurface(
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: Color(0xFFCBD5E1).surfaceTone,
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
              const SizedBox(height: 18),
              Text('Bagikan profil', style: pjs(21, w: FontWeight.w800)),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white.surfaceTone,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Color(0xFFE3E9F2).lineTone),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              shownName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: pjs(19, w: FontWeight.w800),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              subtitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: pjs(13, color: PC.muted.textTone),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      width: 134,
                      padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
                      decoration: BoxDecoration(
                        color: Colors.white.surfaceTone,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: Color(0xFFE3E9F2).lineTone),
                      ),
                      child: Column(
                        children: [
                          ProfileQrView(data: url, size: 100),
                          const SizedBox(height: 8),
                          Text(
                            'Pindai untuk membuka',
                            textAlign: TextAlign.center,
                            style: pjs(10.5, color: PC.muted.textTone),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
                decoration: BoxDecoration(
                  color: Color(0xFFEEF3FF).surfaceTone,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Color(0xFFDCE6FB).lineTone),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: Color(0xFFDCE8FF).surfaceTone,
                        shape: BoxShape.circle,
                      ),
                      child: WIcon(
                        Icons.link_rounded,
                        size: 20,
                        color: PC.primary.textTone,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _link,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: pjs(15, w: FontWeight.w600),
                      ),
                    ),
                    Material(
                      color: Color(0xFF1D6FEA).surfaceTone,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => _copy(context),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 11,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              WIcon(
                                Icons.copy_rounded,
                                size: 17,
                                color: Colors.white.textTone,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Salin',
                                style: pjs(
                                  14,
                                  w: FontWeight.w700,
                                  color: Colors.white.textTone,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: Text(
                    'Bagikan melalui',
                    style: pjs(
                      14.5,
                      w: FontWeight.w600,
                      color: PC.muted.textTone,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _ShareTarget(
                      label: 'WhatsApp',
                      logo: WtsIcons.whatsapp,
                      bg: Color(0xFF25D366).surfaceTone,
                      onTap: () => _open(
                        context,
                        Uri.parse('https://wa.me/?text=$text%20$encUrl'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ShareTarget(
                      label: 'Instagram',
                      logo: WtsIcons.instagram,
                      gradient: LinearGradient(
                        begin: Alignment.bottomLeft,
                        end: Alignment.topRight,
                        colors: [
                          Color(0xFFFFB02E).surfaceTone,
                          Color(0xFFE1306C).surfaceTone,
                          Color(0xFF833AB4).surfaceTone,
                        ],
                      ),
                      // Instagram tidak punya URL berbagi: salin tautan saja.
                      onTap: () => _copy(context),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ShareTarget(
                      label: 'Facebook',
                      logo: WtsIcons.facebook,
                      bg: Color(0xFF1877F2).surfaceTone,
                      onTap: () => _open(
                        context,
                        Uri.parse(
                          'https://www.facebook.com/sharer/sharer.php?u=$encUrl',
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ShareTarget(
                      label: 'Telegram',
                      icon: Icons.send_rounded,
                      bg: Color(0xFF2AABEE).surfaceTone,
                      onTap: () => _open(
                        context,
                        Uri.parse(
                          'https://t.me/share/url?url=$encUrl&text=$text',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              PillButton(
                label: 'Simpan kode QR',
                icon: Icons.file_download_outlined,
                outlined: true,
                height: 52,
                onTap: () => showSnack(
                  context,
                  'Simpan kode QR belum tersedia di versi preview',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShareTarget extends StatelessWidget {
  const _ShareTarget({
    required this.label,
    required this.onTap,
    this.icon,
    this.bg,
    this.logo,
    this.gradient,
  }) : letter = null;

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final String? letter;
  final Color? bg;
  final Gradient? gradient;
  final WtsIcon? logo;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: Color(0xFFF4F7FF).surfaceTone,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Color(0xFFE3E9F2).lineTone),
            ),
            child: Column(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: (gradient == null ? bg : null).surfaceTone,
                    gradient: gradient,
                    shape: BoxShape.circle,
                  ),
                  // Glyph logo berwarna putih: wajib di atas lingkaran merek.
                  child: logo != null
                      ? AppIcon(logo, size: 30)
                      : icon != null
                      ? WIcon(icon, size: 26, color: Colors.white.textTone)
                      : Text(
                          letter ?? '',
                          style: pjs(
                            30,
                            w: FontWeight.w800,
                            color: Colors.white.textTone,
                          ),
                        ),
                ),
                const SizedBox(height: 8),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: pjs(11.5, w: FontWeight.w700),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Kotak kode QR.
///
/// CATATAN: ini gambar kotak-kotak dekoratif yang meniru tampilan QR dan
/// BELUM bisa dipindai. Untuk QR sungguhan, tambahkan `qr_flutter` ke
/// pubspec dan ganti isi `build` dengan:
/// `QrImageView(data: data, size: size, padding: EdgeInsets.zero)`.
class ProfileQrView extends StatelessWidget {
  const ProfileQrView({super.key, required this.data, this.size = 100});

  final String data;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _QrPainter(data)),
    );
  }
}

class _QrPainter extends CustomPainter {
  _QrPainter(this.data);

  final String data;
  static const int _n = 25;

  bool _inFinder(int x, int y) =>
      (x < 8 && y < 8) || (x >= _n - 8 && y < 8) || (x < 8 && y >= _n - 8);

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / _n;
    final paint = Paint()..color = PC.ink;

    var seed = 17;
    for (final c in data.codeUnits) {
      seed = (seed * 31 + c) & 0x7fffffff;
    }
    int next() {
      seed = (seed * 1103515245 + 12345) & 0x7fffffff;
      return seed >> 8;
    }

    for (var y = 0; y < _n; y++) {
      for (var x = 0; x < _n; x++) {
        if (_inFinder(x, y)) {
          continue;
        }
        if (next() % 100 < 48) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(x * cell, y * cell, cell * 0.92, cell * 0.92),
              Radius.circular(cell * 0.18),
            ),
            paint,
          );
        }
      }
    }

    void finder(int ox, int oy) {
      final o = Offset(ox * cell, oy * cell);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(o.dx, o.dy, cell * 7, cell * 7),
          Radius.circular(cell * 1.2),
        ),
        paint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(o.dx + cell, o.dy + cell, cell * 5, cell * 5),
          Radius.circular(cell * 0.8),
        ),
        Paint()..color = Colors.white,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(o.dx + cell * 2, o.dy + cell * 2, cell * 3, cell * 3),
          Radius.circular(cell * 0.6),
        ),
        paint,
      );
    }

    finder(0, 0);
    finder(_n - 7, 0);
    finder(0, _n - 7);
  }

  @override
  bool shouldRepaint(covariant _QrPainter old) => old.data != data;
}
