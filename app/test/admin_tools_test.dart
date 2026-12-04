import 'package:flutter_test/flutter_test.dart';
import 'package:wts/dummy/dummy.dart';
import 'package:wts/features/auth/data/fake_auth_repository.dart';
import 'package:wts/features/auth/data/auth_repository.dart';
import 'package:wts/features/auth/domain/user_profile.dart';
import 'package:wts/features/comments/data/comment_repository.dart';
import 'package:wts/features/comments/data/fake_comment_repository.dart';
import 'package:wts/features/moderation/data/fake_admin_tools_repository.dart';
import 'package:wts/features/moderation/data/fake_report_repository.dart';
import 'package:wts/features/moderation/data/report_repository.dart';
import 'package:wts/features/moderation/domain/moderation_action.dart';
import 'package:wts/features/moderation/domain/report.dart';
import 'package:wts/features/moderation/domain/report_case.dart';
import 'package:wts/features/timeline/data/fake_post_repository.dart';
import 'package:wts/features/timeline/data/post_repository.dart';
import 'package:wts/features/timeline/domain/post.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/dummy_test_support.dart';

Matcher _code(String code) =>
    throwsA(isA<ReportException>().having((e) => e.code, 'code', code));

/// Alat moderasi langsung (menu titik tiga) dengan data contoh bersama.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakePostRepository posts;
  late FakeCommentRepository comments;
  late FakeReportRepository reports;
  UserProfile? actor;

  FakeAdminToolsRepository toolsFor(UserProfile? who) {
    actor = who;
    return FakeAdminToolsRepository(
      latency: Duration.zero,
      currentUser: () => actor,
      resolveAuthorId: (t, id) => t == ReportTarget.post
          ? posts.authorIdOfPost(id)
          : comments.authorIdOfComment(id),
      hideContent: (t, id) {
        if (t == ReportTarget.post) {
          posts.setModerationHidden(id, hidden: true);
        } else {
          comments.moderatorDelete(id);
        }
      },
      onAccountBanned: posts.hideAllPostsOf,
      recordAudit: reports.recordAudit,
      settleCase: reports.settleCase,
    );
  }

  setUp(() {
    DummyDirectory.reset();
    SharedPreferences.setMockInitialValues({});
    posts = FakePostRepository(currentUser: () => actor, latency: Duration.zero);
    comments = FakeCommentRepository(
      postLookup: posts.getPost,
      currentUser: () => actor,
      latency: Duration.zero,
    );
    reports = FakeReportRepository(
      latency: Duration.zero,
      currentUser: () => actor,
    );
  });

  test('pengguna biasa tidak boleh memakai alat moderasi', () async {
    final tools = toolsFor(dummyUser('rian_pratama'));
    await expectLater(
      tools.actOnContent(
        target: ReportTarget.post,
        targetId: 'p7',
        action: ModerationAction.hide,
        reason: 'Alasan cukup',
      ),
      _code('forbidden'),
    );
  });

  test('takedown postingan: hilang dari feed, tercatat di audit', () async {
    final tools = toolsFor(dummyUser('mod_np'));
    final hidden = await tools.actOnContent(
      target: ReportTarget.post,
      targetId: 'p7',
      action: ModerationAction.hide,
      reason: 'Melanggar aturan',
    );
    expect(hidden, isTrue);
    final feed = await posts.fetchFeed(sort: PostSort.newest, limit: 100);
    expect(feed.items.any((p) => p.id == 'p7'), isFalse);
    actor = dummyUser('admin'); // audit hanya dibaca admin
    final audit = await reports.fetchAuditLog();
    expect(audit.first.target, 'post:p7');
    expect(audit.first.actor, 'mod_np');
  });

  test('alasan wajib; moderator tidak boleh suspend/blokir', () async {
    final mod = toolsFor(dummyUser('mod_np'));
    await expectLater(
      mod.actOnContent(
        target: ReportTarget.post,
        targetId: 'p7',
        action: ModerationAction.hide,
      ),
      _code('invalid'),
    );
    await expectLater(
      mod.actOnContent(
        target: ReportTarget.post,
        targetId: 'p7',
        action: ModerationAction.ban,
        reason: 'Alasan cukup',
      ),
      _code('forbidden'),
    );
  });

  test('tidak bisa menindak staf atau diri sendiri', () async {
    final admin = toolsFor(dummyUser('admin'));
    await expectLater(
      admin.actOnContent(
        target: ReportTarget.post,
        targetId: 'p1', // wts_resmi = admin
        action: ModerationAction.hide,
        reason: 'Alasan cukup',
      ),
      _code('forbidden'),
    );
  });

  test('bisukan penulis: tidak bisa memposting dan berkomentar', () async {
    final mod = toolsFor(dummyUser('mod_np'));
    await mod.actOnContent(
      target: ReportTarget.post,
      targetId: 'p7',
      action: ModerationAction.mute3,
      reason: 'Terlalu banyak pesan',
    );
    // dina_kamila (penulis p7) sekarang dibisukan.
    actor = dummyUser('dina_kamila');
    await expectLater(
      posts.createPost(
        const PostDraft(caption: 'Judul\nIsi', tagIds: [10]),
      ),
      throwsA(isA<PostException>().having((e) => e.code, 'code', 'muted')),
    );
    await expectLater(
      comments.createComment(postId: 'p1', body: 'halo'),
      throwsA(isA<CommentException>().having((e) => e.code, 'code', 'muted')),
    );
  });

  test('blokir penulis: konten tersembunyi dan tidak bisa masuk', () async {
    final admin = toolsFor(dummyUser('admin'));
    await admin.actOnContent(
      target: ReportTarget.post,
      targetId: 'p9', // fajar_k
      action: ModerationAction.ban,
      reason: 'Penipuan berulang',
    );
    final feed = await posts.fetchFeed(sort: PostSort.newest, limit: 100);
    expect(feed.items.any((p) => p.authorUsername == 'fajar_k'), isFalse);

    final auth = FakeAuthRepository(latency: Duration.zero);
    await auth.sendOtp('fajar.k@nusaputra.ac.id');
    final result = await auth.verifyOtp(
      email: 'fajar.k@nusaputra.ac.id',
      code: '123456',
    );
    expect(result.outcome, VerifyOutcome.banned);
  });

  test('hapus komentar oleh moderator, anonim hanya dibuka admin', () async {
    final mod = toolsFor(dummyUser('mod_np'));
    await comments.fetchComments('p8');
    final removed = await mod.actOnContent(
      target: ReportTarget.comment,
      targetId: 'p8_c6', // komentar kasar yang sudah punya balasan
      action: ModerationAction.delete,
      reason: 'Komentar kasar',
    );
    expect(removed, isTrue);
    final list = await comments.fetchComments('p8');
    expect(list.firstWhere((c) => c.id == 'p8_c6').isDeleted, isTrue);

    await expectLater(
      mod.revealAuthor(target: ReportTarget.post, targetId: 'p2'),
      _code('forbidden'),
    );
    final admin = toolsFor(dummyUser('admin'));
    expect(
      await admin.revealAuthor(target: ReportTarget.post, targetId: 'p2'),
      'rian_pratama',
    );
  });

  test('admin bisa mencabut sanksi akun', () async {
    final admin = toolsFor(dummyUser('admin'));
    var info = await admin.userInfo('akun_ditangguhkan');
    expect(info.status, AccountStatus.suspended);
    await admin.restoreUser(username: 'akun_ditangguhkan');
    info = await admin.userInfo('akun_ditangguhkan');
    expect(info.status, AccountStatus.active);
  });

  test('menindak konten yang sedang dilaporkan menutup kasusnya', () async {
    final mod = toolsFor(dummyUser('mod_np'));
    await mod.actOnContent(
      target: ReportTarget.post,
      targetId: 'p17',
      action: ModerationAction.hide,
      reason: 'Memuat data pribadi',
    );
    final c = await reports.getCase('post:p17');
    expect(c.status, ReportStatus.resolved);
    expect(c.handledBy, 'mod_np');
  });
}
