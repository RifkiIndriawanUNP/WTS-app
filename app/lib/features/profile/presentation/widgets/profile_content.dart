import 'package:wts/core/theme/dark_palette.dart';
import 'package:wts/features/timeline/presentation/widgets/post_tag_chip.dart';
import 'package:wts/features/timeline/presentation/widgets/synced_vote.dart';
import 'package:flutter/material.dart' hide Text;

import '../../../../core/theme/home_ui.dart'
    show HomeAnchor, HomeColors, HomeText;
import '../../../../core/utils/format.dart';
import '../../../timeline/domain/post.dart';
import '../../../../shared/widgets/app_icons.dart';

import 'package:wts/core/l10n/tr_text.dart';

/// Chip kategori kecil (mis. "Kisi-kisi UTS").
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
    final tag = post.tags.isEmpty ? null : post.tags.first;
    final metaParts = <String>[
      if (showAuthor)
        post.isAnonymous ? 'Anonim' : (post.authorUsername ?? '-'),
      Fmt.ago(post.createdAt),
      if (!showAuthor) '${post.score} suara',
      '${post.commentCount} komentar',
    ];

    final meta = HomeText.s(11.5, color: HomeColors.muted.textTone);
    final anonNote = !showAuthor && post.isAnonymous && post.isMine;

    // Ukuran disamakan dengan daftar postingan di Pencarian.
    return InkWell(
      onTap: onTap,
      onLongPress: onMenu,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: Color(0xFFEEF2F7).lineTone)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (tag != null)
                  PostTagChip(
                    label: tag.name,
                    accent: TagColors.of(tag.id),
                    compact: true,
                  ),
                if (anonNote) ...[
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Anonim, hanya kamu yang tahu',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: meta,
                    ),
                  ),
                ],
                const Spacer(),
                if (onUnsave != null)
                  IconButton(
                    onPressed: onUnsave,
                    tooltip: 'Hapus dari simpanan',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(
                      width: 30,
                      height: 26,
                    ),
                    icon: WIcon(
                      Icons.bookmark_rounded,
                      size: 18,
                      color: Color(0xFF4F46E5).textTone,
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
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(
                        width: 30,
                        height: 26,
                      ),
                      icon: WIcon(
                        Icons.more_horiz_rounded,
                        size: 18,
                        color: Color(0xFF94A3B8).textTone,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(
                postHeadline(post),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: HomeText.s(14.5, weight: FontWeight.w700, height: 1.35),
              ),
            ),
            const SizedBox(height: 2),
            if (showAuthor)
              Text(metaParts.join(' · '), style: meta)
            else
              Row(
                children: [
                  Text(Fmt.ago(post.createdAt), style: meta),
                  const SizedBox(width: 8),
                  SyncedVote(post, compact: true),
                  const SizedBox(width: 8),
                  WIcon(
                    Icons.chat_bubble_outline_rounded,
                    size: 14,
                    color: HomeColors.muted.textTone,
                  ),
                  const SizedBox(width: 4),
                  Text('${post.commentCount}', style: meta),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
