import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../comments/data/comment_repository.dart';
import '../../../comments/presentation/providers/comment_providers.dart';
import '../../../timeline/presentation/screens/post_detail_screen.dart';
import '../../../../shared/widgets/common_widgets.dart' show EmptyMascots;

import '../../../../core/utils/format.dart';
import '../../../../shared/widgets/app_icons.dart';
import '../../../../shared/widgets/app_ui.dart';
import 'package:wts/core/l10n/tr_text.dart';

/// Isi tab "Komentar" di Profil: riwayat komentar [username] beserta
/// postingan yang dibalas. Datanya dibaca dari repo komentar, jadi komentar
/// yang baru ditulis ikut muncul.
class UserCommentsSection extends ConsumerWidget {
  const UserCommentsSection({
    super.key,
    required this.username,
    required this.own,
  });

  final String username;
  final bool own;

  static String _headline(String caption) {
    final line = caption.split('\n').first.trim();
    return line.length > 80 ? '${line.substring(0, 80)}…' : line;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(userCommentsProvider(username));
    return async.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2.4)),
      ),
      error: (_, _) => ProfileNotice(
        icon: Icons.cloud_off_rounded,
        mascot: EmptyMascots.offline,
        title: 'Gagal memuat',
        message: 'Riwayat komentar belum bisa dimuat.',
        actionLabel: 'Coba lagi',
        onAction: () => ref.invalidate(userCommentsProvider(username)),
      ),
      data: (rows) => _list(context, rows),
    );
  }

  Widget _list(BuildContext context, List<UserComment> rows) {
    if (rows.isEmpty) {
      return ProfileNotice(
        icon: Icons.chat_bubble_outline_rounded,
        mascot: EmptyMascots.noComments,
        title: 'Belum ada komentar',
        message: own
            ? 'Riwayat komentarmu akan tampil di sini.'
            : 'Riwayat komentar @$username akan tampil di sini.',
      );
    }

    return Column(
      children: [
        for (final r in rows)
          InkWell(
            onTap: () => Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) =>
                    PostDetailScreen(postId: r.post.id, initial: r.post),
              ),
            ),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: Color(0xFFE9EEF5))),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F5F9),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const WIcon(
                          Icons.subdirectory_arrow_left_rounded,
                          size: 18,
                          color: PC.muted,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Membalas di: ${_headline(r.post.parts.title ?? r.post.caption)}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: pjs(13, color: PC.muted, height: 1.35),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(r.comment.body ?? '', style: pjs(15.5, height: 1.4)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(
                        Fmt.ago(r.comment.createdAt),
                        style: pjs(13, color: PC.muted),
                      ),
                      const SizedBox(width: 14),
                      const WIcon(
                        Icons.arrow_upward_rounded,
                        size: 15,
                        color: PC.muted,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${r.comment.upvotes - r.comment.downvotes}',
                        style: pjs(13, color: PC.muted),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
