import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/supabase/supabase_providers.dart';
import '../../data/comment_repository.dart';
import '../../../timeline/presentation/providers/feed_providers.dart';
import '../../data/supabase_comment_repository.dart';

/// Komentar (Supabase).
final commentRepositoryProvider = Provider<CommentRepository>(
  (ref) => SupabaseCommentRepository(ref.watch(supabaseProvider)),
);

/// Riwayat komentar seorang pengguna (tab Komentar di profil), lengkap dengan
/// postingan tempat tiap komentar ditulis.
final userCommentsProvider = FutureProvider.autoDispose
    .family<List<UserComment>, String>((ref, username) async {
      final comments = await ref
          .read(commentRepositoryProvider)
          .fetchByAuthor(username);
      if (comments.isEmpty) return const <UserComment>[];
      final ids = {for (final c in comments) c.postId}.toList();
      final posts = await ref.read(postRepositoryProvider).fetchByIds(ids);
      final byId = {for (final p in posts) p.id: p};
      return [
        for (final c in comments)
          if (byId[c.postId] != null)
            UserComment(comment: c, post: byId[c.postId]!),
      ];
    });
