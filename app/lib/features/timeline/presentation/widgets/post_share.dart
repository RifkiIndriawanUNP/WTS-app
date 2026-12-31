import 'package:wts/core/theme/dark_palette.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/home_ui.dart';
import '../../domain/post.dart';
import '../../../../shared/widgets/app_icons.dart';
import '../../../../shared/widgets/glass_sheet.dart';
import 'package:wts/core/l10n/tr_text.dart';

/// Tautan bagikan. Tautan dalam aplikasi (deep link) belum ada; sementara
/// memakai skema `wts://`. Ganti saat A menetapkan domain/deep link.
String postShareLink(String postId) => 'wts://post/$postId';

String postShareText(Post post) {
  final text = post.caption.trim().replaceAll(RegExp(r'\s+'), ' ');
  final snippet = text.length > 90 ? '${text.substring(0, 90)}…' : text;
  return '${post.authorLabel} di WTS: $snippet\n${postShareLink(post.id)}';
}

/// Menyalin teks bagikan ke papan klip (tanpa paket tambahan).
/// Saat siap, ganti dengan share sheet sistem (share_plus).
Future<void> sharePost(BuildContext context, Post post) async {
  final messenger = ScaffoldMessenger.of(context);
  await Clipboard.setData(ClipboardData(text: postShareText(post)));
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(glassSnackBar('Tautan postingan disalin'));
}

/// Lembar "Bagikan Postingan" (pratinjau, tautan + Salin, aplikasi lain).
/// "Salin" memakai [sharePost] (logika asli); tombol aplikasi hanya membuka
/// tautan bagikan aplikasi tersebut dengan [postShareText].
Future<void> showShareSheet(BuildContext context, Post post) {
  return showHomeSheet<void>(context, builder: (_) => _ShareSheet(post: post));
}

class _ShareSheet extends StatefulWidget {
  const _ShareSheet({required this.post});

  final Post post;

  @override
  State<_ShareSheet> createState() => _ShareSheetState();
}

class _ShareSheetState extends State<_ShareSheet> {
  bool _copied = false;

  Future<void> _copy() async {
    await sharePost(context, widget.post);
    if (!mounted) {
      return;
    }
    setState(() => _copied = true);
    Future<void>.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() => _copied = false);
      }
    });
  }

  Future<void> _open(Uri uri) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) {
        messenger.showSnackBar(
          glassSnackBar('Aplikasi tidak bisa dibuka'),
        );
      }
    } catch (_) {
      messenger.showSnackBar(
        glassSnackBar('Aplikasi tidak bisa dibuka'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final parts = post.parts;
    final title = parts.title ?? parts.body;
    final snippet = parts.title == null ? '' : parts.body;
    final link = postShareLink(post.id);
    final text = Uri.encodeComponent(postShareText(post));
    final encodedLink = Uri.encodeComponent(link);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Text(
              'Bagikan Postingan',
              style: HomeText.s(20, weight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: HomeColors.tint.surfaceTone,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Color(0xFFDCE6FA).lineTone),
            ),
            child: Row(
              children: [
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFD7E4FF).surfaceTone, Color(0xFFB9CDFB).surfaceTone],
                    ),
                  ),
                  child: Center(
                    child: Image.asset(
                      HomeAssets.shareThumb,
                      width: 56,
                      height: 56,
                      errorBuilder: (c, e, s) => WIcon(
                        Icons.school_rounded,
                        size: 40,
                        color: HomeColors.blue.textTone,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: HomeText.s(16, weight: FontWeight.w700, height: 1.3),
                      ),
                      if (snippet.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          snippet.replaceAll(RegExp(r'\s+'), ' '),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: HomeText.s(13, color: HomeColors.muted.textTone, height: 1.35),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
            decoration: BoxDecoration(
              color: HomeColors.tint.surfaceTone,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: HomeColors.softBlue.surfaceTone,
                  ),
                  child: WIcon(Icons.link_rounded, size: 22, color: HomeColors.blue.textTone),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    link,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: HomeText.s(15, weight: FontWeight.w500),
                  ),
                ),
                const SizedBox(width: 8),
                Material(
                  color: HomeColors.blue.surfaceTone,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: _copy,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          WIcon(
                            _copied ? Icons.check_rounded : Icons.content_copy_rounded,
                            size: 18,
                            color: Colors.white.textTone,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _copied ? 'Tersalin' : 'Salin',
                            style: HomeText.s(15, weight: FontWeight.w700, color: Colors.white.textTone),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Padding(
            padding: const EdgeInsets.only(left: 6),
            child: Text(
              'Bagikan melalui',
              style: HomeText.s(15, weight: FontWeight.w600, color: Color(0xFF5B6B8C).textTone),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _AppTile(
                  label: 'WhatsApp',
                  logo: WtsIcons.whatsapp,
                  color: Color(0xFF25D366).textTone,
                  fallback: WIcon(Icons.chat_rounded, color: Colors.white.textTone, size: 28),
                  onTap: () => _open(Uri.parse('https://wa.me/?text=$text')),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _AppTile(
                  label: 'Instagram',
                  logo: WtsIcons.instagram,
                  gradient: LinearGradient(
                    begin: Alignment.bottomLeft,
                    end: Alignment.topRight,
                    colors: [Color(0xFFFFB02E).surfaceTone, Color(0xFFE1306C).surfaceTone, Color(0xFF833AB4).surfaceTone],
                  ),
                  fallback: WIcon(Icons.camera_alt_outlined, color: Colors.white.textTone, size: 28),
                  // Instagram tidak punya tautan bagikan web: salin lalu buka.
                  onTap: () async {
                    await Clipboard.setData(ClipboardData(text: postShareText(post)));
                    await _open(Uri.parse('https://www.instagram.com/'));
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _AppTile(
                  label: 'Facebook',
                  logo: WtsIcons.facebook,
                  color: Color(0xFF1877F2).textTone,
                  fallback: Text(
                    'f',
                    style: HomeText.s(32, weight: FontWeight.w800, color: Colors.white.textTone),
                  ),
                  onTap: () => _open(
                    Uri.parse('https://www.facebook.com/sharer/sharer.php?u=$encodedLink'),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _AppTile(
                  label: 'Telegram',
                  color: Color(0xFF2AABEE).textTone,
                  fallback: WIcon(Icons.send_rounded, color: Colors.white.textTone, size: 26),
                  onTap: () => _open(
                    Uri.parse('https://t.me/share/url?url=$encodedLink&text=$text'),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AppTile extends StatelessWidget {
  const _AppTile({
    required this.label,
    required this.fallback,
    required this.onTap,
    this.logo,
    this.color,
    this.gradient,
  });

  final String label;
  final WtsIcon? logo;
  final Widget fallback;
  final VoidCallback onTap;
  final Color? color;
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.fromLTRB(4, 12, 4, 10),
        decoration: BoxDecoration(
          color: Color(0xFFF4F7FE).surfaceTone,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Color(0xFFE3EAF8).lineTone),
        ),
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.surfaceTone,
                gradient: gradient,
              ),
              child: Center(
                child: logo != null ? AppIcon(logo, size: 30) : fallback,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: HomeText.s(12.5, weight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}
