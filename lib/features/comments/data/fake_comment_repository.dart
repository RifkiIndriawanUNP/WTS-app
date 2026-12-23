import '../../../dummy/dummy.dart';
import '../../auth/domain/user_profile.dart';
import '../../timeline/data/post_repository.dart';
import '../../timeline/domain/post.dart';
import '../domain/comment.dart';
import 'comment_repository.dart';

/// Komentar contoh dari `lib/dummy/dummy_comments.dart`: penulis nyata,
/// balasan sampai 3 tingkat, komentar dihapus, dan penanda OP. "Komentarku"
/// ditentukan dari id akun yang sedang masuk.
class FakeCommentRepository implements CommentRepository {
  FakeCommentRepository({
    required this.postLookup,
    this.currentUser,
    this.onCountChanged,
    this.latency = const Duration(milliseconds: 500),
    DummyDirectory? directory,
  }) : _dir = directory ?? DummyDirectory.instance;

  final DummyDirectory _dir;

  final Future<Post> Function(String postId) postLookup;

  /// Pengguna yang sedang masuk (penulis komentar baru).
  final UserProfile? Function()? currentUser;

  /// Dipanggil saat jumlah komentar sebuah postingan berubah (+1 / -1).
  final void Function(String postId, int delta)? onCountChanged;
  final Duration latency;
  int _counter = 0;

  /// Isi `true` untuk menguji tampilan error.
  bool failNext = false;

  final Map<String, List<Comment>> _byPost = {};

  /// id komentar -> id akun penulis.
  final Map<String, String> _authorOf = {};
  String? _lastMeId;

  String? _meId() {
    final id = currentUser?.call()?.id;
    if (id != null) {
      _lastMeId = id;
    }
    return id ?? _lastMeId;
  }

  bool _mine(Comment c) {
    final me = _meId();
    return me != null && _authorOf[c.id] == me;
  }

  /// id akun penulis sebuah komentar (untuk alat moderasi).
  String? authorIdOfComment(String commentId) => _authorOf[commentId];

  Comment _view(Comment c) => _mine(c) ? c.copyWith(isMine: true) : c;

  @override
  Future<List<Comment>> fetchComments(String postId) async {
    await Future<void>.delayed(latency);
    if (failNext) {
      failNext = false;
      throw const CommentException(
        'Gagal memuat komentar. Periksa koneksimu.',
        code: 'network',
      );
    }
    final cached = _byPost[postId];
    if (cached != null) {
      return [for (final c in cached) _view(c)];
    }
    final post = await _post(postId);
    final generated = _generate(post);
    _byPost[postId] = generated;
    return [for (final c in generated) _view(c)];
  }

  @override
  Future<Comment> setVote(String commentId, int vote) async {
    await Future<void>.delayed(latency);
    for (final list in _byPost.values) {
      final i = list.indexWhere((c) => c.id == commentId);
      if (i < 0) {
        continue;
      }
      if (_mine(list[i])) {
        throw const CommentException(
          'Kamu tidak bisa memberi suara pada komentarmu sendiri',
          code: 'own_content',
        );
      }
      list[i] = list[i].withVote(vote.clamp(-1, 1).toInt());
      return _view(list[i]);
    }
    throw const CommentException(
      'Komentar sudah tidak tersedia',
      code: 'not_found',
    );
  }

  Future<Post> _post(String postId) async {
    try {
      return await postLookup(postId);
    } on PostException catch (e) {
      throw CommentException(e.message, code: e.code);
    }
  }

  List<Comment>? _listOf(String commentId) {
    for (final list in _byPost.values) {
      if (list.any((c) => c.id == commentId)) {
        return list;
      }
    }
    return null;
  }

  /// Khusus repo palsu: hapus komentar milik pengguna saat ini setelah akunnya
  /// dihapus. Yang masih punya balasan menjadi "[komentar dihapus]".
  void purgeOwnComments() {
    for (final entry in _byPost.entries) {
      final list = entry.value;
      for (final c in List<Comment>.of(list)) {
        if (!_mine(c) || c.isDeleted) {
          continue;
        }
        final i = list.indexWhere((x) => x.id == c.id);
        if (list.any((x) => x.parentId == c.id)) {
          list[i] = c.copyWith(status: CommentStatus.deleted, clearBody: true);
        } else {
          list.removeAt(i);
          onCountChanged?.call(entry.key, -1);
        }
      }
    }
  }

  @override
  Future<Comment> createComment({
    required String postId,
    required String body,
    String? parentId,
  }) async {
    await Future<void>.delayed(latency);
    final user = currentUser?.call();
    if (user == null) {
      throw const CommentException('Silakan masuk dulu', code: 'forbidden');
    }
    final mutedUntil = _dir.mutedUntilOf(user.id);
    if (mutedUntil != null) {
      throw CommentException(
        'Akunmu sedang dibisukan moderator, belum bisa berkomentar hingga '
        '${mutedUntil.day}/${mutedUntil.month}/${mutedUntil.year}.',
        code: 'muted',
      );
    }
    if (CommentRules.validateBody(body) != null) {
      throw const CommentException(
        'Isi komentar tidak valid',
        code: 'invalid_body',
      );
    }
    final post = await _post(postId);
    if (post.isClosed) {
      throw const CommentException(
        'Komentar sudah ditutup',
        code: 'comments_closed',
      );
    }
    final list = _byPost.putIfAbsent(postId, () => _generate(post));

    var depth = 0;
    if (parentId != null) {
      final i = list.indexWhere((c) => c.id == parentId);
      if (i < 0 || list[i].isDeleted) {
        throw const CommentException(
          'Komentar yang dibalas sudah tidak ada',
          code: 'not_found',
        );
      }
      depth = list[i].depth + 1;
      if (depth > CommentRules.maxDepth) {
        throw const CommentException(
          'Balasan sudah mencapai batas tingkat',
          code: 'max_depth',
        );
      }
    }

    final isOp = post.isMine;
    final created = Comment(
      id: '${postId}_n${++_counter}',
      postId: postId,
      parentId: parentId,
      depth: depth,
      body: body.trim(),
      authorUsername: isOp && post.isAnonymous ? null : user.username,
      authorAvatar: isOp && post.isAnonymous ? null : user.avatarPath,
      isOp: isOp,
      isAnonymousOp: isOp && post.isAnonymous,
      createdAt: DateTime.now(),
      isMine: true,
    );
    _authorOf[created.id] = user.id;
    list.add(created);
    onCountChanged?.call(postId, 1);
    return created;
  }

  @override
  Future<List<UserComment>> fetchByAuthor(String username) async {
    await Future<void>.delayed(latency);
    // Pastikan komentar contoh milik [username] sudah dibangkitkan, supaya
    // profil orang lain juga berisi riwayat.
    for (final d in kDummyComments) {
      if (d.author != username || _byPost.containsKey(d.post)) {
        continue;
      }
      try {
        _byPost[d.post] = _generate(await _post(d.post));
      } on Object {
        // Postingan sudah tidak ada: lewati.
      }
    }
    final meUsername = currentUser?.call()?.username;
    final out = <UserComment>[];
    for (final entry in _byPost.entries.toList()) {
      Post? post;
      for (final c in entry.value) {
        if (c.isDeleted || c.body == null) {
          continue;
        }
        final mine = _mine(c);
        final byUser = c.authorUsername == username ||
            (mine && meUsername == username);
        if (!byUser) {
          continue;
        }
        try {
          post ??= await _post(entry.key);
        } on Object {
          break;
        }
        out.add(UserComment(comment: _view(c), post: post));
      }
    }
    out.sort((a, b) => b.comment.createdAt.compareTo(a.comment.createdAt));
    return out;
  }

  @override
  Future<Comment> editComment(String commentId, String body) async {
    await Future<void>.delayed(latency);
    final list = _listOf(commentId);
    if (list == null) {
      throw const CommentException(
        'Komentar sudah tidak tersedia',
        code: 'not_found',
      );
    }
    final i = list.indexWhere((c) => c.id == commentId);
    final old = list[i];
    if (!_mine(old)) {
      throw const CommentException(
        'Hanya pemilik yang bisa mengubah komentar',
        code: 'forbidden',
      );
    }
    if (!old.canEdit(DateTime.now())) {
      throw const CommentException(
        'Komentar hanya bisa diubah dalam 5 menit setelah dikirim',
        code: 'edit_window',
      );
    }
    if (CommentRules.validateBody(body) != null) {
      throw const CommentException(
        'Isi komentar tidak valid',
        code: 'invalid_body',
      );
    }
    list[i] = old.copyWith(body: body.trim(), editedAt: DateTime.now());
    return _view(list[i]);
  }

  @override
  Future<Comment?> deleteComment(String commentId) async {
    await Future<void>.delayed(latency);
    final list = _listOf(commentId);
    if (list == null) {
      throw const CommentException(
        'Komentar sudah tidak tersedia',
        code: 'not_found',
      );
    }
    final i = list.indexWhere((c) => c.id == commentId);
    final old = list[i];
    if (!_mine(old)) {
      throw const CommentException(
        'Hanya pemilik yang bisa menghapus komentar',
        code: 'forbidden',
      );
    }
    if (list.any((c) => c.parentId == commentId)) {
      list[i] = old.copyWith(status: CommentStatus.deleted, clearBody: true);
      return _view(list[i]);
    }
    list.removeAt(i);
    onCountChanged?.call(old.postId, -1);
    return null;
  }

  /// Moderasi (repo palsu): hapus komentar siapa pun. Bila punya balasan
  /// menjadi "[komentar dihapus]", bila tidak hilang dan hitungan berkurang.
  /// Backend: RPC moderate_action untuk target komentar.
  Future<Comment?> moderatorDelete(String commentId) async {
    await Future<void>.delayed(latency);
    final list = _listOf(commentId);
    if (list == null) {
      // Komentar belum pernah dimuat: muat dulu supaya bisa dihapus.
      final post = kDummyComments
          .where((c) => c.id == commentId)
          .map((c) => c.post)
          .firstOrNull;
      if (post == null) {
        throw const CommentException(
          'Komentar sudah tidak tersedia',
          code: 'not_found',
        );
      }
      await fetchComments(post);
      return moderatorDelete(commentId);
    }
    final i = list.indexWhere((c) => c.id == commentId);
    final old = list[i];
    if (list.any((c) => c.parentId == commentId)) {
      list[i] = old.copyWith(status: CommentStatus.deleted, clearBody: true);
      return _view(list[i]);
    }
    list.removeAt(i);
    onCountChanged?.call(old.postId, -1);
    return null;
  }

  /// Komentar awal sebuah postingan dari data contoh (kosong untuk postingan
  /// baru buatan pengguna).
  List<Comment> _generate(Post post) {
    final now = DateTime.now();
    final seeds = [for (final c in kDummyComments) if (c.post == post.id) c];
    final dummyPost = kDummyPosts.where((p) => p.id == post.id).firstOrNull;
    final byId = <String, Comment>{};
    final out = <Comment>[];

    for (final d in seeds) {
      final parent = d.parent == null ? null : byId[d.parent];
      final depth = parent == null ? 0 : parent.depth + 1;
      final account = _dir.byUsername(d.author);
      final isOp = dummyPost != null && d.author == dummyPost.author;
      final anonOp = isOp && post.isAnonymous;
      var created = post.createdAt.add(Duration(minutes: d.minutesAfter));
      if (created.isAfter(now)) {
        created = now.subtract(Duration(minutes: seeds.length - out.length));
      }
      final comment = Comment(
        id: d.id,
        postId: post.id,
        parentId: d.parent,
        depth: depth,
        body: d.deleted ? null : d.body,
        status: d.deleted ? CommentStatus.deleted : CommentStatus.active,
        authorUsername: anonOp ? null : d.author,
        authorAvatar: anonOp ? null : account?.avatarUrl,
        isOp: isOp,
        isAnonymousOp: anonOp,
        upvotes: d.up,
        downvotes: d.down,
        createdAt: created,
        editedAt: d.edited ? created.add(const Duration(minutes: 2)) : null,
      );
      if (account != null) {
        _authorOf[d.id] = account.id;
      }
      byId[d.id] = comment;
      out.add(comment);
    }
    return out;
  }
}
