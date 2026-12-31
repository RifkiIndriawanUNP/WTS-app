import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart' show XFile;
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/supabase/failure.dart';
import '../../../core/supabase/storage_urls.dart';
import '../../../core/utils/image_processor.dart';
import '../domain/post.dart';
import '../domain/post_filter.dart';
import 'post_repository.dart';

/// Linimasa online: membaca view `posts_public`, menulis lewat RPC
/// `create_post` dan tabel post_votes / saved_posts (aturan di 0002/0003).
///
/// Gambar diolah di klien (ImageProcessor): JPEG <= 1080 px tanpa EXIF, plus
/// thumbnail 320 px bernama {uuid}_t.jpg. Feed memakai thumbnail.
class SupabasePostRepository implements PostRepository {
  SupabasePostRepository(this._client);

  final sb.SupabaseClient _client;

  static const _bucket = 'post-images';
  // Jangan select('*'): view memuat kolom tsvector `search`.
  static const _cols =
      'id, author_username, author_avatar, author_prodi, is_anonymous, is_official, caption, '
      'status, extra, upvotes, downvotes, comment_count, expires_at, '
      'edited_at, created_at, is_mine, my_vote, is_saved, tags, images';

  String get _uid {
    final id = _client.auth.currentUser?.id;
    if (id == null) {
      throw const PostException('Silakan masuk dulu', code: 'forbidden');
    }
    return id;
  }

  // ---------- baca ----------
  @override
  Future<List<PostTag>> fetchTags() => _guard(() async {
    final rows = await _client
        .from('tags')
        .select('id, name, slug')
        .eq('scope', 'timeline')
        .eq('is_active', true)
        .order('sort_order');
    return rows
        .map((r) => PostTag(
              id: r['id'] as int,
              name: r['name'] as String,
              slug: r['slug'] as String,
            ))
        .toList();
  });

  @override
  Future<FeedPage> fetchFeed({
    required PostSort sort,
    int? tagId,
    String? query,
    PostFilter filter = const PostFilter(),
    int offset = 0,
    int limit = 10,
  }) => _guard(() async {
    var q = _client.from('posts_public').select(_cols);
    if (tagId != null) {
      q = q.filter('tags', 'cs', jsonEncode([{'id': tagId}]));
    }
    for (final w in (query ?? '').trim().split(RegExp(r'\s+'))) {
      if (w.isEmpty) continue;
      final safe = w.replaceAll(r'\', r'\\').replaceAll('%', r'\%').replaceAll('_', r'\_');
      q = q.ilike('caption', '%$safe%');
    }
    final window = filter.range.window;
    if (window != null) {
      q = q.gte('created_at', DateTime.now().subtract(window).toUtc().toIso8601String());
    }
    if (filter.onlyWithImages) q = q.neq('images', '[]');
    if (filter.hideClosed) q = q.eq('status', 'active');

    var t = q.order('is_official', ascending: false);
    switch (sort) {
      case PostSort.newest:
        t = t.order('created_at', ascending: false);
      case PostSort.hot:
        t = t.order('hot_score', ascending: false).order('created_at', ascending: false);
      case PostSort.top:
        t = t.order('score', ascending: false).order('created_at', ascending: false);
      case PostSort.mostCommented:
        t = t.order('comment_count', ascending: false).order('created_at', ascending: false);
      case PostSort.endingSoon:
        t = t.order('expires_at', ascending: true);
    }
    final rows = await t.range(offset, offset + limit); // limit + 1 baris
    return _page(rows, limit);
  });

  @override
  Future<Post> getPost(String postId) => _guard(() => _fetchOne(postId));

  @override
  Future<FeedPage> fetchByAuthor({
    required String username,
    int offset = 0,
    int limit = 10,
  }) => _guard(() async {
    final me = await _client
        .from('profiles')
        .select('username')
        .eq('id', _uid)
        .maybeSingle();
    var q = _client.from('posts_public').select(_cols);
    // Postingan anonim hanya terlihat lewat is_mine (author_username-nya NULL).
    q = me?['username'] == username
        ? q.eq('is_mine', true)
        : q.eq('author_username', username);
    final rows = await q
        .order('created_at', ascending: false)
        .range(offset, offset + limit);
    return _page(rows, limit);
  });

  @override
  Future<FeedPage> fetchSaved({int offset = 0, int limit = 10}) => _guard(() async {
    final saved = await _client
        .from('saved_posts')
        .select('post_id')
        .eq('user_id', _uid)
        .order('created_at', ascending: false)
        .range(offset, offset + limit);
    final hasMore = saved.length > limit;
    final ids = saved.take(limit).map((r) => r['post_id'] as String).toList();
    if (ids.isEmpty) return const FeedPage(items: [], hasMore: false);
    final rows = await _client.from('posts_public').select(_cols).inFilter('id', ids);
    final byId = {for (final r in rows) r['id'] as String: r};
    final ordered = [for (final id in ids) if (byId[id] != null) byId[id]!];
    return FeedPage(items: await _toPosts(ordered), hasMore: hasMore);
  });

  @override
  Future<List<Post>> fetchByIds(List<String> ids) => _guard(() async {
    if (ids.isEmpty) return const <Post>[];
    final rows = await _client.from('posts_public').select(_cols).inFilter('id', ids);
    final byId = {for (final r in rows) r['id'] as String: r};
    final ordered = [for (final id in ids) if (byId[id] != null) byId[id]!];
    return _toPosts(ordered);
  });

  // ---------- tulis ----------
  @override
  Future<Post> setVote(String postId, int vote) => _guard(() async {
    final uid = _uid;
    if (vote == 0) {
      await _client.from('post_votes').delete().eq('post_id', postId).eq('user_id', uid);
    } else {
      await _client.from('post_votes').upsert(
        {'post_id': postId, 'user_id': uid, 'value': vote},
        onConflict: 'post_id,user_id',
      );
    }
    return _fetchOne(postId);
  });

  @override
  Future<bool> toggleSave(String postId) => _guard(() async {
    final uid = _uid;
    final row = await _client
        .from('saved_posts')
        .select('post_id')
        .eq('post_id', postId)
        .eq('user_id', uid)
        .maybeSingle();
    if (row != null) {
      await _client.from('saved_posts').delete().eq('post_id', postId).eq('user_id', uid);
      return false;
    }
    await _client.from('saved_posts').insert({'post_id': postId, 'user_id': uid});
    return true;
  });

  @override
  void applyCommentDelta(String postId, int delta) {} // dihitung trigger

  @override
  Future<Post> createPost(PostDraft draft) => _guard(() async {
    final problem = PostRules.validateCaption(draft.caption);
    if (problem != null) throw PostException(problem, code: 'invalid_caption');

    final uploaded = <String>[];
    final images = <Map<String, dynamic>>[];
    try {
      for (final img in draft.images) {
        final src = img.path;
        if (src == null) continue;
        final bytes = await XFile(src).readAsBytes();
        if (_sniff(bytes) == null) {
          throw const PostException('Gunakan gambar JPG, PNG, atau WebP', code: 'invalid_image');
        }
        if (bytes.length > ImageProcessor.maxInputBytes) {
          throw const PostException('Ukuran gambar maksimal 12 MB', code: 'image_too_large');
        }
        final ProcessedImage out;
        try {
          out = await ImageProcessor.process(bytes);
        } on FormatException {
          throw const PostException('Gambar tidak bisa dibaca', code: 'invalid_image');
        }
        final base = _uuid();
        final name = '$base.jpg';
        final thumb = '${base}_t.jpg';
        const opts = sb.FileOptions(contentType: 'image/jpeg');
        await _client.storage.from(_bucket).uploadBinary(name, out.full, fileOptions: opts);
        uploaded.add(name);
        await _client.storage.from(_bucket).uploadBinary(thumb, out.thumb, fileOptions: opts);
        uploaded.add(thumb);
        images.add({'path': name, 'w': out.width, 'h': out.height});
      }

      final q = draft.questionnaire;
      final id = await _client.rpc('create_post', params: {
        'p_caption': draft.caption.trim(),
        'p_tag_ids': draft.tagIds,
        'p_images': images,
        'p_anonymous': draft.isAnonymous,
        'p_days': draft.lifetimeDays,
        'p_extra': q == null
            ? <String, dynamic>{}
            : {
                'link': q.link,
                if (q.deadline != null) 'deadline': q.deadline!.toUtc().toIso8601String(),
                if (q.durationMin != null) 'duration_min': q.durationMin,
              },
      });
      return _fetchOne(id as String);
    } catch (_) {
      if (uploaded.isNotEmpty) {
        try {
          await _client.storage.from(_bucket).remove(uploaded);
        } catch (_) {}
      }
      rethrow;
    }
  });

  @override
  Future<Post> updateCaption(String postId, String caption) => _guard(() async {
    final problem = PostRules.validateCaption(caption);
    if (problem != null) throw PostException(problem, code: 'invalid_caption');
    final rows = await _client
        .from('posts')
        .update({'caption': caption.trim()})
        .eq('id', postId)
        .select('id');
    if (rows.isEmpty) {
      throw const PostException('Kamu tidak punya akses', code: 'forbidden');
    }
    return _fetchOne(postId);
  });

  @override
  Future<Post> closePost(String postId) => _guard(() async {
    final rows = await _client
        .from('posts')
        .update({'status': 'closed'})
        .eq('id', postId)
        .select('id');
    if (rows.isEmpty) {
      throw const PostException('Kamu tidak punya akses', code: 'forbidden');
    }
    return _fetchOne(postId);
  });

  @override
  Future<void> deletePost(String postId) => _guard(() async {
    final rows = await _client.from('posts').delete().eq('id', postId).select('id');
    if (rows.isEmpty) {
      throw const PostException('Kamu tidak punya akses', code: 'forbidden');
    }
  });

  // ---------- util ----------
  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on PostException {
      rethrow;
    } on sb.PostgrestException catch (e) {
      final f = mapError(e);
      throw PostException(f.message, code: _code(e, f.code));
    } on sb.StorageException {
      throw const PostException('Gagal mengunggah gambar', code: 'upload_failed');
    } catch (_) {
      throw const PostException('Periksa koneksi internet lalu coba lagi.', code: 'network');
    }
  }

  String _code(sb.PostgrestException e, String code) {
    if (code == 'cannot_vote_own_content') return 'own_content';
    if (code == 'edit_window_closed') return 'edit_window';
    if (code == 'forbidden' && e.code == '23514') return 'invalid_caption';
    if (e.code == '23514') return 'invalid_caption';
    return code;
  }

  Future<Post> _fetchOne(String id) async {
    final row = await _client.from('posts_public').select(_cols).eq('id', id).maybeSingle();
    if (row == null) {
      throw const PostException('Postingan tidak tersedia', code: 'not_found');
    }
    return (await _toPosts([row])).first;
  }

  Future<FeedPage> _page(List<Map<String, dynamic>> rows, int limit) async {
    return FeedPage(items: await _toPosts(rows.take(limit).toList()), hasMore: rows.length > limit);
  }

  Future<List<Post>> _toPosts(List<Map<String, dynamic>> rows) async {
    final paths = <String>{
      for (final r in rows)
        for (final i in (r['images'] as List? ?? const []))
          if ((i as Map)['path'] != null) i['path'] as String,
    }.toList();
    final urls = <String, String>{};
    if (paths.isNotEmpty) {
      final all = [...paths, ...paths.map(_thumbOf)];
      try {
        final signed = await _client.storage.from(_bucket).createSignedUrls(all, 3600);
        for (final s in signed) {
          if (s.signedUrl.isNotEmpty) urls[s.path] = s.signedUrl;
        }
      } catch (_) {
        // Gagal (mis. thumbnail gambar lama tidak ada): coba hanya gambar penuh.
        try {
          final signed = await _client.storage.from(_bucket).createSignedUrls(paths, 3600);
          for (final s in signed) {
            if (s.signedUrl.isNotEmpty) urls[s.path] = s.signedUrl;
          }
        } catch (_) {} // tetap gagal -> tampil placeholder
      }
    }
    return rows.map((r) => _post(r, urls)).toList();
  }

  Post _post(Map<String, dynamic> r, Map<String, String> urls) {
    DateTime? d(String k) => r[k] == null ? null : DateTime.parse(r[k] as String).toLocal();
    final extra = (r['extra'] as Map?) ?? const {};
    QuestionnaireInfo? q;
    if (extra['link'] != null) {
      q = QuestionnaireInfo(
        link: extra['link'] as String,
        deadline: extra['deadline'] == null
            ? null
            : DateTime.tryParse(extra['deadline'] as String)?.toLocal(),
        durationMin: (extra['duration_min'] as num?)?.toInt(),
      );
    }
    return Post(
      id: r['id'] as String,
      caption: r['caption'] as String,
      tags: [
        for (final t in (r['tags'] as List? ?? const []))
          PostTag(
            id: (t as Map)['id'] as int,
            name: t['name'] as String,
            slug: t['slug'] as String,
          ),
      ],
      createdAt: d('created_at')!,
      expiresAt: d('expires_at')!,
      authorUsername: r['author_username'] as String?,
      authorAvatar: avatarUrl(_client, r['author_avatar'] as String?),
      authorProdi: r['author_prodi'] as String?,
      isAnonymous: r['is_anonymous'] as bool? ?? false,
      isOfficial: r['is_official'] as bool? ?? false,
      status: r['status'] == 'closed' ? PostStatus.closed : PostStatus.active,
      images: [
        for (final i in (r['images'] as List? ?? const []))
          PostImage(
            path: urls[(i as Map)['path']],
            thumbPath: urls[_thumbOf(i['path'] as String)],
            width: (i['w'] as num?)?.toInt(),
            height: (i['h'] as num?)?.toInt(),
          ),
      ],
      questionnaire: q,
      upvotes: r['upvotes'] as int? ?? 0,
      downvotes: r['downvotes'] as int? ?? 0,
      commentCount: r['comment_count'] as int? ?? 0,
      editedAt: d('edited_at'),
      isMine: r['is_mine'] as bool? ?? false,
      myVote: (r['my_vote'] as num?)?.toInt() ?? 0,
      isSaved: r['is_saved'] as bool? ?? false,
    );
  }

  /// Nama thumbnail: {uuid}.jpg -> {uuid}_t.jpg (sama dengan trg_queue_file di 0002).
  String _thumbOf(String path) =>
      path.replaceFirst(RegExp(r'\.(webp|jpg|png)$'), '_t.jpg');

  /// Jenis gambar dari byte awal (bukan dari nama file).
  ({String ext, String mime})? _sniff(Uint8List b) {
    if (b.length > 12) {
      if (b[0] == 0xFF && b[1] == 0xD8) return (ext: 'jpg', mime: 'image/jpeg');
      if (b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E && b[3] == 0x47) {
        return (ext: 'png', mime: 'image/png');
      }
      if (b[0] == 0x52 && b[1] == 0x49 && b[2] == 0x46 && b[3] == 0x46 &&
          b[8] == 0x57 && b[9] == 0x45 && b[10] == 0x42 && b[11] == 0x50) {
        return (ext: 'webp', mime: 'image/webp');
      }
    }
    return null;
  }

  String _uuid() {
    final r = Random.secure();
    final b = List<int>.generate(16, (_) => r.nextInt(256));
    b[6] = (b[6] & 0x0F) | 0x40;
    b[8] = (b[8] & 0x3F) | 0x80;
    String h(int from, int to) =>
        b.sublist(from, to).map((x) => x.toRadixString(16).padLeft(2, '0')).join();
    return '${h(0, 4)}-${h(4, 6)}-${h(6, 8)}-${h(8, 10)}-${h(10, 16)}';
  }
}
