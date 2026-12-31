import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/supabase/failure.dart';
import '../../../core/supabase/storage_urls.dart';
import '../domain/comment.dart';
import 'comment_repository.dart';

/// Komentar online: baca dari view `comments_public` (penulis anonim sudah
/// disamarkan server), tulis ke tabel `comments`, suara ke `comment_votes`,
/// hapus lewat RPC `delete_comment`. Jumlah komentar diurus trigger database.
class SupabaseCommentRepository implements CommentRepository {
  SupabaseCommentRepository(this._client);

  final sb.SupabaseClient _client;

  static const _cols =
      'id, post_id, parent_id, depth, author_username, author_avatar, is_op, '
      'is_anonymous_op, body, status, upvotes, downvotes, edited_at, '
      'created_at, is_mine, my_vote, reply_to_id, reply_to_username, '
      'reply_to_is_anonymous';

  String get _uid {
    final id = _client.auth.currentUser?.id;
    if (id == null) {
      throw const CommentException('Silakan masuk dulu', code: 'forbidden');
    }
    return id;
  }

  @override
  Future<List<Comment>> fetchComments(String postId) => _guard(() async {
    final rows = await _client
        .from('comments_public')
        .select(_cols)
        .eq('post_id', postId)
        .order('created_at', ascending: true);
    return rows.map(_comment).toList();
  });

  @override
  Future<List<Comment>> fetchByAuthor(String username) => _guard(() async {
    final rows = await _client
        .from('comments_public')
        .select(_cols)
        .eq('author_username', username)
        .eq('status', 'active')
        .order('created_at', ascending: false)
        .limit(50);
    return rows.map(_comment).toList();
  });

  @override
  Future<Comment> setVote(String commentId, int vote) => _guard(() async {
    final uid = _uid;
    if (vote == 0) {
      await _client
          .from('comment_votes')
          .delete()
          .eq('comment_id', commentId)
          .eq('user_id', uid);
    } else {
      await _client.from('comment_votes').upsert(
        {'comment_id': commentId, 'user_id': uid, 'value': vote},
        onConflict: 'comment_id,user_id',
      );
    }
    return _fetchOne(commentId);
  });

  @override
  Future<Comment> createComment({
    required String postId,
    required String body,
    String? parentId,
  }) => _guard(() async {
    final problem = CommentRules.validateBody(body);
    if (problem != null) throw CommentException(problem, code: 'invalid_body');
    final row = await _client
        .from('comments')
        .insert({
          'post_id': postId,
          'author_id': _uid,
          'parent_id': ?parentId,
          'body': body.trim(),
        })
        .select('id')
        .single();
    return _fetchOne(row['id'] as String);
  }, onForbidden: const CommentException(
    'Komentar ditutup untuk postingan ini',
    code: 'comments_closed',
  ));

  @override
  Future<Comment> editComment(String commentId, String body) => _guard(() async {
    final problem = CommentRules.validateBody(body);
    if (problem != null) throw CommentException(problem, code: 'invalid_body');
    final rows = await _client
        .from('comments')
        .update({'body': body.trim()})
        .eq('id', commentId)
        .select('id');
    if (rows.isEmpty) {
      throw const CommentException('Kamu tidak punya akses', code: 'forbidden');
    }
    return _fetchOne(commentId);
  });

  @override
  Future<Comment?> deleteComment(String commentId) => _guard(() async {
    await _client.rpc('delete_comment', params: {'p_comment': commentId});
    final row = await _client
        .from('comments_public')
        .select(_cols)
        .eq('id', commentId)
        .maybeSingle();
    return row == null ? null : _comment(row); // ada balasan -> "[dihapus]"
  });

  // ---------- util ----------
  Future<T> _guard<T>(
    Future<T> Function() run, {
    CommentException? onForbidden,
  }) async {
    try {
      return await run();
    } on CommentException {
      rethrow;
    } on sb.PostgrestException catch (e) {
      final f = mapError(e);
      if (e.code == '42501' && onForbidden != null) throw onForbidden;
      throw CommentException(f.message, code: _code(e, f.code));
    } catch (_) {
      throw const CommentException(
        'Periksa koneksi internet lalu coba lagi.',
        code: 'network',
      );
    }
  }

  String _code(sb.PostgrestException e, String code) {
    switch (code) {
      case 'cannot_vote_own_content':
        return 'own_content';
      case 'edit_window_closed':
        return 'edit_window';
      case 'invalid_parent':
        return 'not_found';
    }
    if (e.code == '23514') return 'invalid_body';
    return code;
  }

  Future<Comment> _fetchOne(String id) async {
    final row = await _client
        .from('comments_public')
        .select(_cols)
        .eq('id', id)
        .maybeSingle();
    if (row == null) {
      throw const CommentException('Komentar tidak tersedia', code: 'not_found');
    }
    return _comment(row);
  }

  Comment _comment(Map<String, dynamic> r) {
    DateTime? d(String k) =>
        r[k] == null ? null : DateTime.parse(r[k] as String).toLocal();
    return Comment(
      id: r['id'] as String,
      postId: r['post_id'] as String,
      parentId: r['parent_id'] as String?,
      depth: (r['depth'] as num?)?.toInt() ?? 0,
      body: r['body'] as String?,
      status: r['status'] == 'deleted'
          ? CommentStatus.deleted
          : CommentStatus.active,
      authorUsername: r['author_username'] as String?,
      authorAvatar: avatarUrl(_client, r['author_avatar'] as String?),
      isOp: r['is_op'] as bool? ?? false,
      isAnonymousOp: r['is_anonymous_op'] as bool? ?? false,
      upvotes: (r['upvotes'] as num?)?.toInt() ?? 0,
      downvotes: (r['downvotes'] as num?)?.toInt() ?? 0,
      createdAt: d('created_at') ?? DateTime.now(),
      editedAt: d('edited_at'),
      isMine: r['is_mine'] as bool? ?? false,
      myVote: (r['my_vote'] as num?)?.toInt() ?? 0,
      replyToId: r['reply_to_id'] as String?,
      replyToUsername: r['reply_to_username'] as String?,
      replyToAnonymous: r['reply_to_is_anonymous'] as bool? ?? false,
    );
  }
}
