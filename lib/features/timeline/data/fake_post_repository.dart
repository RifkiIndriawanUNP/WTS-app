import 'dart:math' as math;

import '../../../dummy/dummy.dart';
import '../../auth/domain/user_profile.dart';
import '../domain/post.dart';
import '../domain/post_filter.dart';
import 'post_repository.dart';

/// Tag contoh (urutan dan nama sama dengan seed.sql).
const List<PostTag> kFakeTags = [
  PostTag(id: 1, name: 'Kisi-kisi UTS', slug: 'kisi-kisi-uts'),
  PostTag(id: 2, name: 'Diskusi Kuliah', slug: 'diskusi-kuliah'),
  PostTag(id: 3, name: 'Tugas & Proyek', slug: 'tugas-proyek'),
  PostTag(id: 4, name: 'Info Kampus', slug: 'info-kampus'),
  PostTag(id: 5, name: 'Marketplace', slug: 'marketplace'),
];

/// Data contoh di `lib/dummy/` masih memakai 11 id tag lama. Id lama itu
/// dipetakan ke 5 kategori desain di sini, supaya data contoh tidak perlu
/// ditulis ulang. Kunci = id lama, nilai = id kategori desain.
const Map<int, int> _legacyTagToDesign = {
  1: 3, // Kuesioner -> Tugas & Proyek
  2: 4, // Informasi -> Info Kampus
  3: 4, // Organisasi -> Info Kampus
  4: 3, // Tugas -> Tugas & Proyek
  5: 5, // WTB -> Marketplace
  6: 4, // Event/Lomba -> Info Kampus
  7: 1, // Akademik -> Kisi-kisi UTS
  8: 4, // Magang/Loker -> Info Kampus
  9: 4, // Kehilangan/Penemuan -> Info Kampus
  10: 2, // Diskusi -> Diskusi Kuliah
  11: 2, // Lainnya -> Diskusi Kuliah
};

PostTag _tag(int id) => kFakeTags.firstWhere((t) => t.id == id);

/// Implementasi lokal di memori. Isi awalnya dari folder `lib/dummy/`
/// (akun, postingan, komentar) sehingga penulis, profil, dan jumlah komentar
/// konsisten di seluruh app. Kepemilikan ("postinganku") ditentukan dari id
/// akun yang sedang masuk, bukan flag tetap pada data.
class FakePostRepository implements PostRepository {
  FakePostRepository({
    required this.currentUser,
    this.latency = const Duration(milliseconds: 500),
    this.minGap = Duration.zero,
    DateTime? now,
    DummyDirectory? directory,
  }) : _dir = directory ?? DummyDirectory.instance {
    _loadSeed(now ?? DateTime.now());
  }

  final DummyDirectory _dir;

  final UserProfile? Function() currentUser;
  final Duration latency;

  /// Jeda minimum antar posting (backend: 30 detik). Nol = nonaktif agar
  /// mudah diuji; isi `Duration(seconds: 30)` untuk menguji batas.
  final Duration minGap;
  final List<Post> _posts = [];

  /// id postingan -> id akun penulis (termasuk yang anonim).
  final Map<String, String> _authorOf = {};
  String? _lastMeId;
  DateTime? _lastPostAt;
  int _counter = 0;
  final Set<String> _saved = {};

  /// Isi `true` untuk menguji tampilan error (mis. di preview).
  bool failNext = false;

  Future<void> _delay() async {
    await Future<void>.delayed(latency);
    if (failNext) {
      failNext = false;
      throw const PostException(
        'Gagal memuat. Periksa koneksimu.',
        code: 'network',
      );
    }
  }

  String? _meId() {
    final id = currentUser()?.id;
    if (id != null) {
      _lastMeId = id;
    }
    return id ?? _lastMeId;
  }

  bool _mine(Post p) {
    final me = _meId();
    return me != null && _authorOf[p.id] == me;
  }

  /// id akun penulis sebuah postingan (untuk alat moderasi). Null bila tidak
  /// diketahui. Tetap tersedia untuk postingan yang disembunyikan.
  String? authorIdOfPost(String postId) => _authorOf[postId];

  /// Username penulis terkini (untuk pencarian profil); null bila anonim.
  String? _authorName(Post p) {
    if (p.isAnonymous) {
      return null;
    }
    final me = currentUser();
    final id = _authorOf[p.id];
    if (me != null && id == me.id) {
      return me.username;
    }
    return _dir.usernameOf(id) ?? p.authorUsername;
  }

  /// Bentuk yang dilihat UI: penulis dilengkapi dari profil akun, penanda
  /// "milikku" dari id akun, status simpan dari daftar simpanan.
  Post _view(Post p) {
    var v = p.copyWith(isSaved: _saved.contains(p.id));
    final me = currentUser();
    final id = _authorOf[p.id];
    if (me != null && id == me.id) {
      v = v.copyWith(
        isMine: true,
        authorUsername: p.isAnonymous ? null : me.username,
        authorProdi: p.isAnonymous ? null : me.prodiName,
        authorAvatar: p.isAnonymous ? null : me.avatarPath,
      );
    } else if (!p.isAnonymous) {
      final a = _dir.byId(id);
      if (a != null) {
        v = v.copyWith(
          authorUsername: a.username,
          authorProdi: p.isOfficial ? null : a.prodiName,
          authorAvatar: a.avatarUrl,
        );
      }
    }
    return v;
  }

  double _hot(Post p, DateTime now) {
    final hours = now.difference(p.createdAt).inMinutes / 60;
    final s = p.score.toDouble();
    return s / math.pow(hours + 2, 1.5);
  }

  @override
  Future<FeedPage> fetchFeed({
    required PostSort sort,
    int? tagId,
    String? query,
    PostFilter filter = const PostFilter(),
    int offset = 0,
    int limit = 10,
  }) async {
    await _delay();
    final now = DateTime.now();

    var list = _posts.where((p) => !p.isExpired(now)).toList();
    final window = filter.range.window;
    if (window != null) {
      final since = now.subtract(window);
      list = list.where((p) => p.createdAt.isAfter(since)).toList();
    }
    if (filter.onlyWithImages) {
      list = list.where((p) => p.images.isNotEmpty).toList();
    }
    if (filter.hideClosed) {
      list = list.where((p) => !p.isClosed).toList();
    }
    if (tagId != null) {
      list = list.where((p) => p.tags.any((t) => t.id == tagId)).toList();
    }
    final words = (query ?? '')
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isNotEmpty) {
      list = list.where((p) {
        final haystack = '${p.caption} ${p.tags.map((t) => t.name).join(' ')}'
            .toLowerCase();
        return words.every(haystack.contains);
      }).toList();
    }

    int byNewest(Post a, Post b) => b.createdAt.compareTo(a.createdAt);
    switch (sort) {
      case PostSort.newest:
        list.sort(byNewest);
      case PostSort.hot:
        list.sort((a, b) {
          final c = _hot(b, now).compareTo(_hot(a, now));
          return c != 0 ? c : byNewest(a, b);
        });
      case PostSort.top:
        list.sort((a, b) {
          final c = b.score.compareTo(a.score);
          return c != 0 ? c : byNewest(a, b);
        });
      case PostSort.mostCommented:
        list.sort((a, b) {
          final c = b.commentCount.compareTo(a.commentCount);
          return c != 0 ? c : byNewest(a, b);
        });
      case PostSort.endingSoon:
        list.sort((a, b) => a.expiresAt.compareTo(b.expiresAt));
    }
    // Pengumuman resmi selalu di atas (urutan relatif lain tetap).
    final official = list.where((p) => p.isOfficial).toList();
    list = [...official, ...list.where((p) => !p.isOfficial)];

    final page = list.skip(offset).take(limit).map(_view).toList();
    return FeedPage(items: page, hasMore: offset + limit < list.length);
  }

  @override
  Future<List<PostTag>> fetchTags() async {
    await Future<void>.delayed(latency ~/ 2);
    return kFakeTags;
  }

  int _indexOf(String id) {
    final i = _posts.indexWhere((p) => p.id == id);
    if (i < 0) {
      throw const PostException(
        'Postingan sudah tidak tersedia',
        code: 'not_found',
      );
    }
    return i;
  }

  @override
  Future<Post> getPost(String postId) async {
    await _delay();
    final i = _indexOf(postId);
    if (_posts[i].isExpired(DateTime.now())) {
      throw const PostException(
        'Postingan sudah tidak tersedia',
        code: 'not_found',
      );
    }
    return _view(_posts[i]);
  }

  @override
  void applyCommentDelta(String postId, int delta) {
    final i = _posts.indexWhere((p) => p.id == postId);
    if (i < 0) {
      return;
    }
    final next = _posts[i].commentCount + delta;
    _posts[i] = _posts[i].copyWith(commentCount: next < 0 ? 0 : next);
  }

  @override
  Future<Post> setVote(String postId, int vote) async {
    await _delay();
    final i = _indexOf(postId);
    if (_mine(_posts[i])) {
      throw const PostException(
        'Kamu tidak bisa memberi suara pada postinganmu sendiri',
        code: 'own_content',
      );
    }
    _posts[i] = _posts[i].withVote(vote.clamp(-1, 1).toInt());
    return _view(_posts[i]);
  }

  final Map<String, Post> _moderated = {};

  /// Moderasi (repo palsu): sembunyikan postingan dari semua daftar, atau
  /// tampilkan lagi. Server memakai status `hidden`.
  void setModerationHidden(String id, {required bool hidden}) {
    if (hidden) {
      final i = _posts.indexWhere((p) => p.id == id);
      if (i >= 0) {
        _moderated[id] = _posts.removeAt(i);
      }
    } else {
      final p = _moderated.remove(id);
      if (p != null) {
        _posts.add(p);
      }
    }
  }

  /// Khusus repo palsu: bersihkan data pengguna saat ini setelah akunnya
  /// dihapus (postingan sendiri, simpanan, dan suara). Di backend nyata ini
  /// dikerjakan server lewat cascade saat akun dihapus.
  void purgeCurrentUserData() {
    _posts.removeWhere(_mine);
    _moderated.removeWhere((id, p) => _mine(p));
    _saved.clear();
    for (var i = 0; i < _posts.length; i++) {
      if (_posts[i].myVote != 0) {
        _posts[i] = _posts[i].withVote(0);
      }
    }
  }

  @override
  Future<FeedPage> fetchByAuthor({
    required String username,
    int offset = 0,
    int limit = 10,
  }) async {
    await _delay();
    final now = DateTime.now();
    final own = currentUser()?.username == username;
    final list =
        _posts
            .where((p) => !p.isExpired(now))
            .where(
              (p) => own
                  ? _mine(p)
                  : (!p.isAnonymous && _authorName(p) == username),
            )
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return FeedPage(
      items: list.skip(offset).take(limit).map(_view).toList(),
      hasMore: offset + limit < list.length,
    );
  }

  @override
  Future<FeedPage> fetchSaved({int offset = 0, int limit = 10}) async {
    await _delay();
    final now = DateTime.now();
    final list = <Post>[
      for (final id in _saved.toList().reversed)
        for (final p in _posts)
          if (p.id == id && !p.isExpired(now)) p,
    ];
    return FeedPage(
      items: list.skip(offset).take(limit).map(_view).toList(),
      hasMore: offset + limit < list.length,
    );
  }

  @override
  Future<bool> toggleSave(String postId) async {
    await _delay();
    _indexOf(postId);
    if (_saved.remove(postId)) {
      return false;
    }
    _saved.add(postId);
    return true;
  }

  @override
  Future<void> deletePost(String postId) async {
    await _delay();
    final i = _indexOf(postId);
    if (!_mine(_posts[i])) {
      throw const PostException(
        'Hanya pemilik yang bisa menghapus postingan',
        code: 'forbidden',
      );
    }
    _posts.removeAt(i);
    _saved.remove(postId);
  }

  @override
  Future<Post> closePost(String postId) async {
    await _delay();
    final i = _indexOf(postId);
    if (!_mine(_posts[i])) {
      throw const PostException(
        'Hanya pemilik yang bisa menandai selesai',
        code: 'forbidden',
      );
    }
    _posts[i] = _posts[i].copyWith(status: PostStatus.closed);
    return _view(_posts[i]);
  }

  @override
  Future<Post> createPost(PostDraft draft) async {
    await _delay();
    final user = currentUser();
    if (user == null) {
      throw const PostException('Silakan masuk dulu', code: 'forbidden');
    }
    final mutedUntil = _dir.mutedUntilOf(user.id);
    if (mutedUntil != null) {
      throw PostException(
        'Akunmu sedang dibisukan moderator, belum bisa memposting hingga '
        '${mutedUntil.day}/${mutedUntil.month}/${mutedUntil.year}.',
        code: 'muted',
      );
    }
    if (PostRules.validateCaption(draft.caption) != null) {
      throw const PostException('Caption tidak valid', code: 'invalid_caption');
    }
    if (draft.tagIds.isEmpty || draft.tagIds.length > PostRules.maxTags) {
      throw const PostException('Pilih 1–2 tag', code: 'tags_required');
    }
    final tags = <PostTag>[];
    for (final id in draft.tagIds.toSet()) {
      final found = kFakeTags.where((t) => t.id == id);
      if (found.isEmpty) {
        throw const PostException('Tag tidak valid', code: 'invalid_tag');
      }
      tags.add(found.first);
    }
    if (draft.images.length > PostRules.maxImages) {
      throw PostException('Maksimal ${PostRules.maxImages} gambar', code: 'too_many_images');
    }
    if (!PostRules.lifetimeDays.contains(draft.lifetimeDays)) {
      throw const PostException('Durasi tidak valid', code: 'invalid_duration');
    }
    final link = draft.questionnaire?.link;
    if (link != null &&
        !RegExp(r'^https?://', caseSensitive: false).hasMatch(link)) {
      throw const PostException(
        'Tautan harus diawali http:// atau https://',
        code: 'invalid_link',
      );
    }

    final now = DateTime.now();
    final today = _posts
        .where((p) => _mine(p) && now.difference(p.createdAt).inHours < 24)
        .length;
    final last = _lastPostAt;
    if (today >= PostRules.dailyLimit ||
        (last != null && now.difference(last) < minGap)) {
      throw const PostException(
        'Kamu terlalu sering memposting. Coba lagi sebentar lagi.',
        code: 'rate_limit_exceeded',
      );
    }
    _lastPostAt = now;

    final post = Post(
      id: 'n${++_counter}',
      caption: draft.caption.trim(),
      tags: tags,
      createdAt: now,
      expiresAt: now.add(Duration(days: draft.lifetimeDays)),
      isAnonymous: draft.isAnonymous,
      images: draft.images,
      questionnaire: draft.questionnaire,
      isMine: true,
    );
    _authorOf[post.id] = user.id;
    _posts.insert(0, post);
    return _view(post);
  }

  @override
  Future<Post> updateCaption(String postId, String caption) async {
    await _delay();
    final i = _indexOf(postId);
    final old = _posts[i];
    if (!_mine(old)) {
      throw const PostException(
        'Hanya pemilik yang bisa mengubah postingan',
        code: 'forbidden',
      );
    }
    if (!old.canEdit(DateTime.now())) {
      throw const PostException(
        'Postingan hanya bisa diubah dalam 24 jam setelah diposting',
        code: 'edit_window',
      );
    }
    if (PostRules.validateCaption(caption) != null) {
      throw const PostException('Caption tidak valid', code: 'invalid_caption');
    }
    _posts[i] = old.copyWith(caption: caption.trim(), editedAt: DateTime.now());
    return _view(_posts[i]);
  }

  // ---- Data contoh (dari lib/dummy) ---------------------------------------

  void _loadSeed(DateTime now) {
    final counts = <String, int>{};
    for (final c in kDummyComments) {
      counts[c.post] = (counts[c.post] ?? 0) + 1;
    }
    for (final d in kDummyPosts) {
      final author = _dir.byUsername(d.author);
      final q = d.questionnaire;
      final post = Post(
        id: d.id,
        caption: d.caption,
        tags: [
          for (final id in {for (final o in d.tagIds) _legacyTagToDesign[o] ?? 2})
            _tag(id),
        ],
        createdAt: now.subtract(d.createdAgo),
        expiresAt: now.add(d.expiresIn),
        authorUsername: d.anonymous ? null : d.author,
        authorProdi: (d.anonymous || d.official) ? null : author?.prodiName,
        isAnonymous: d.anonymous,
        isOfficial: d.official,
        status: d.closed ? PostStatus.closed : PostStatus.active,
        images: [
          for (final s in d.imageSeeds) PostImage(seed: s),
          for (final u in d.imageUrls) PostImage(path: u),
        ],
        questionnaire: q == null
            ? null
            : QuestionnaireInfo(
                link: q.link,
                deadline: q.deadlineIn == null ? null : now.add(q.deadlineIn!),
                durationMin: q.durationMin,
              ),
        upvotes: d.up,
        downvotes: d.down,
        commentCount: counts[d.id] ?? 0,
        editedAt: d.editedAgo == null ? null : now.subtract(d.editedAgo!),
      );
      if (author != null) {
        _authorOf[d.id] = author.id;
      }
      if (d.hidden) {
        _moderated[d.id] = post;
      } else {
        _posts.add(post);
      }
    }
  }

  // ---- Alat moderasi (repo palsu) -----------------------------------------

  /// Sembunyikan semua postingan seorang akun (mis. saat diblokir).
  void hideAllPostsOf(String accountId) {
    for (final id in [
      for (final e in _authorOf.entries)
        if (e.value == accountId) e.key,
    ]) {
      setModerationHidden(id, hidden: true);
    }
  }
}
