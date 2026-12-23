import 'package:flutter_test/flutter_test.dart';
import 'package:wts/dummy/dummy.dart';
import 'package:wts/features/auth/domain/user_profile.dart';
import 'package:wts/features/comments/data/fake_comment_repository.dart';
import 'package:wts/features/moderation/data/fake_report_repository.dart';
import 'package:wts/features/profile/data/fake_profile_repository.dart';
import 'package:wts/features/timeline/data/fake_post_repository.dart';
import 'package:wts/features/timeline/domain/post.dart';

import 'support/dummy_test_support.dart';

/// Konsistensi data contoh: setiap penulis punya akun, profil, dan peran;
/// jumlah komentar sama dengan isi komentar; kasus moderasi merujuk konten
/// dan akun yang benar-benar ada.
void main() {
  setUp(DummyDirectory.reset);

  final usernames = {for (final a in kDummyAccounts) a.username};

  test('akun: username/email/id unik dan peran sesuai', () {
    expect(usernames.length, kDummyAccounts.length);
    expect(
      {for (final a in kDummyAccounts) a.email}.length,
      kDummyAccounts.length,
    );
    expect(
      {for (final a in kDummyAccounts) a.id}.length,
      kDummyAccounts.length,
    );
    expect(DummyDirectory.instance.byUsername('admin')!.role, UserRole.admin);
    expect(
      DummyDirectory.instance.byUsername('mod_np')!.role,
      UserRole.moderator,
    );
    expect(
      DummyDirectory.instance.byEmail(DummyEmails.banned)!.status,
      AccountStatus.banned,
    );
  });

  test('setiap penulis postingan dan komentar punya akun', () {
    for (final p in kDummyPosts) {
      expect(usernames, contains(p.author), reason: 'post ${p.id}');
    }
    final postIds = {for (final p in kDummyPosts) p.id};
    final seen = <String>{};
    for (final c in kDummyComments) {
      expect(usernames, contains(c.author), reason: 'komentar ${c.id}');
      expect(postIds, contains(c.post), reason: 'komentar ${c.id}');
      if (c.parent != null) {
        expect(
          seen,
          contains(c.parent),
          reason: 'induk ${c.id} harus lebih dulu',
        );
      }
      seen.add(c.id);
    }
  });

  test('profil ada untuk setiap penulis yang tampil di feed', () async {
    final posts = FakePostRepository(
      currentUser: () => null,
      latency: Duration.zero,
    );
    final profiles = FakeProfileRepository(
      currentUser: () => null,
      latency: Duration.zero,
    );
    final feed = await posts.fetchFeed(sort: PostSort.newest, limit: 100);
    expect(feed.items, isNotEmpty);
    for (final p in feed.items.where((x) => !x.isAnonymous)) {
      final profile = await profiles.fetchProfile(p.authorUsername!);
      expect(profile.username, p.authorUsername);
    }
  });

  test('jumlah komentar postingan = jumlah komentar yang dimuat', () async {
    final posts = FakePostRepository(
      currentUser: () => null,
      latency: Duration.zero,
    );
    final comments = FakeCommentRepository(
      postLookup: posts.getPost,
      latency: Duration.zero,
    );
    for (final d in kDummyPosts.where((p) => !p.hidden)) {
      final post = await posts.getPost(d.id);
      final list = await comments.fetchComments(d.id);
      expect(list.length, post.commentCount, reason: d.id);
    }
  });

  test('anonim tidak membuka username, tapi penulisnya tercatat', () async {
    final posts = FakePostRepository(
      currentUser: () => null,
      latency: Duration.zero,
    );
    final p = await posts.getPost('p2');
    expect(p.isAnonymous, isTrue);
    expect(p.authorUsername, isNull);
    expect(posts.authorIdOfPost('p2'), 'u_rian');
  });

  test('"milikku" mengikuti akun yang masuk, bukan flag data', () async {
    // ignore: non_constant_identifier_names
    PostRepositoryFor(String who) => FakePostRepository(
      currentUser: () => dummyUser(who),
      latency: Duration.zero,
    );
    final asNadia = await PostRepositoryFor('nadia_putri').getPost('p3');
    final asRian = await PostRepositoryFor('rian_pratama').getPost('p3');
    expect(asNadia.isMine, isTrue);
    expect(asRian.isMine, isFalse);
    final mine = await PostRepositoryFor('preview_user')
        .fetchByAuthor(username: 'preview_user');
    expect(mine.items.map((p) => p.id), ['p15', 'p20', 'p11']);
  });

  test('kasus moderasi merujuk konten & akun yang ada', () async {
    final repo = FakeReportRepository(latency: Duration.zero);
    final all = [
      ...await repo.fetchQueue(handled: false),
      ...await repo.fetchQueue(handled: true),
    ];
    expect(all, isNotEmpty);
    final postIds = {for (final p in kDummyPosts) p.id};
    final commentIds = {for (final c in kDummyComments) c.id};
    for (final c in all) {
      final author = c.content.authorUsername;
      if (author != null) {
        expect(usernames, contains(author), reason: c.id);
      }
      if (c.target.name == 'post') {
        expect(postIds, contains(c.targetId), reason: c.id);
      }
      if (c.target.name == 'comment') {
        expect(commentIds, contains(c.targetId), reason: c.id);
      }
    }
  });

  test('postingan yang disembunyikan moderasi tidak tampil di feed', () async {
    final posts = FakePostRepository(
      currentUser: () => null,
      latency: Duration.zero,
    );
    final feed = await posts.fetchFeed(sort: PostSort.newest, limit: 100);
    final ids = feed.items.map((p) => p.id);
    expect(ids, isNot(contains('p16'))); // spam, auto-sembunyi
    expect(ids, isNot(contains('p18'))); // sudah ditindak moderator
    expect(ids, contains('p17')); // masih menunggu tinjauan
  });
}
