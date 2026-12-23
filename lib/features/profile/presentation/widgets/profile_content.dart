import 'package:flutter/material.dart' hide Text;

import '../../../../core/theme/home_ui.dart' show HomeAnchor;
import '../../../../core/utils/format.dart';
import '../../../timeline/domain/post.dart';
import '../../../../shared/widgets/app_ui.dart';
import '../../../../shared/widgets/app_icons.dart';
import 'package:wts/core/l10n/tr_text.dart';

/// Chip kategori kecil (mis. "Kisi-kisi UTS").
class PostTagLabel extends StatelessWidget {
  const PostTagLabel(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFE8EEFE),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: pjs(12, w: FontWeight.w700, color: const Color(0xFF1D4ED8)),
      ),
    );
  }
}

/// Judul postingan untuk daftar ringkas.
String postHeadline(Post post) {
  final parts = post.parts;
  if (parts.title != null) {
    return parts.title!;
  }
  final line = parts.body.split('\n').first.trim();
  return line.length > 120 ? '${line.substring(0, 120)}…' : line;
}

/// Baris postingan ringkas (profil dan Tersimpan). Ketuk = buka detail.
/// [onMenu] menampilkan ikon "⋯" (ubah/hapus/tutup/laporkan seperti sebelumnya).
class ProfilePostRow extends StatelessWidget {
  const ProfilePostRow({
    super.key,
    required this.post,
    this.onTap,
    this.onMenu,
    this.onUnsave,
    this.showAuthor = false,
  });

  final Post post;
  final VoidCallback? onTap;
  final VoidCallback? onMenu;

  /// Bila diisi, tampil ikon penanda simpan terisi (layar Tersimpan).
  final VoidCallback? onUnsave;

  /// Tampilkan nama penulis di baris info (layar Tersimpan).
  final bool showAuthor;

  @override
  Widget build(BuildContext context) {
    final tag = post.tags.isEmpty ? null : post.tags.first.name;
    final metaParts = <String>[
      if (showAuthor)
        post.isAnonymous ? 'Anonim' : (post.authorUsername ?? '-'),
      Fmt.ago(post.createdAt),
      if (!showAuthor) '${post.score} suara',
      '${post.commentCount} komentar',
    ];

    return InkWell(
      onTap: onTap,
      onLongPress: onMenu,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 8, 16),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Color(0xFFEEF2F7))),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 40,
              child: Row(
                children: [
                  if (tag != null) PostTagLabel(tag),
                  if (!showAuthor && post.isAnonymous && post.isMine) ...[
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Anonim, hanya kamu yang tahu',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: pjs(13, color: PC.muted),
                      ),
                    ),
                  ],
                  const Spacer(),
                  if (onUnsave != null)
                    IconButton(
                      onPressed: onUnsave,
                      tooltip: 'Hapus dari simpanan',
                      visualDensity: VisualDensity.compact,
                      icon: const WIcon(
                        Icons.bookmark_rounded,
                        size: 22,
                        color: Color(0xFF4F46E5),
                      ),
                    )
                  else if (onMenu != null)
                    Builder(
                      builder: (btnContext) => IconButton(
                        onPressed: () {
                          HomeAnchor.mark(btnContext);
                          onMenu!();
                        },
                        tooltip: 'Menu postingan',
                        visualDensity: VisualDensity.compact,
                        icon: const WIcon(
                          Icons.more_horiz_rounded,
                          size: 22,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Text(
                postHeadline(post),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: pjs(18, w: FontWeight.w800, height: 1.35),
              ),
            ),
            const SizedBox(height: 6),
            if (showAuthor)
              Text(metaParts.join(' · '), style: pjs(13.5, color: PC.muted))
            else
              Row(
                children: [
                  Text(Fmt.ago(post.createdAt), style: pjs(13.5, color: PC.muted)),
                  const SizedBox(width: 14),
                  const WIcon(
                    Icons.arrow_upward_rounded,
                    size: 15,
                    color: PC.muted,
                  ),
                  const SizedBox(width: 4),
                  Text('${post.score}', style: pjs(13.5, color: PC.muted)),
                  const SizedBox(width: 14),
                  const WIcon(
                    Icons.chat_bubble_outline_rounded,
                    size: 15,
                    color: PC.muted,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${post.commentCount}',
                    style: pjs(13.5, color: PC.muted),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
