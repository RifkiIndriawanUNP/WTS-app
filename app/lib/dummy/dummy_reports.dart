import '../features/market/domain/product.dart';
import '../features/moderation/domain/moderation_action.dart';
import '../features/moderation/domain/report.dart';
import '../features/moderation/domain/report_case.dart';
import 'dummy_chats.dart';
import 'dummy_comments.dart';
import 'dummy_market.dart';
import 'dummy_posts.dart';

/// Data moderasi contoh: kasus laporan, banding, dan catatan audit.
/// Semua kasus merujuk konten & akun nyata di data contoh lain, jadi
/// isi salinan, penulis, dan status akunnya selalu konsisten.
class DummyModerationData {
  const DummyModerationData({
    required this.cases,
    required this.appeals,
    required this.audit,
  });

  final List<ReportCase> cases;
  final List<Appeal> appeals;
  final List<AuditEntry> audit;
}

DummyPost _post(String id) => kDummyPosts.firstWhere((p) => p.id == id);

String _rp(int v) {
  final d = v.toString();
  final b = StringBuffer();
  for (var i = 0; i < d.length; i++) {
    if (i > 0 && (d.length - i) % 3 == 0) {
      b.write('.');
    }
    b.write(d[i]);
  }
  return 'Rp$b';
}

DummyDmThread _dmThread(String id) => kDummyDmThreads.firstWhere((t) => t.id == id);

DummyDmMessage _dm(String id) => kDummyDmThreads
    .expand((t) => t.messages)
    .firstWhere((m) => m.id == id);

DummyProduct _product(String id) => kDummyProducts.firstWhere((p) => p.id == id);

DummyComment _comment(String id) =>
    kDummyComments.firstWhere((c) => c.id == id);

/// Membangun data moderasi relatif terhadap [now].
DummyModerationData buildDummyModeration(DateTime now) {
  DateTime ago({int d = 0, int h = 0, int m = 0}) =>
      now.subtract(Duration(days: d, hours: h, minutes: m));

  ReportedContent fromPost(DummyPost p, {bool available = true}) =>
      ReportedContent(
        body: p.caption,
        authorUsername: p.anonymous ? null : p.author,
        isAnonymous: p.anonymous,
        imageCount: p.imageSeeds.length,
        createdAt: now.subtract(p.createdAgo),
        available: available,
      );

  ReportedContent fromComment(DummyComment c, {bool available = true}) {
    final post = _post(c.post);
    return ReportedContent(
      body: c.body,
      authorUsername: c.author,
      createdAt: now.subtract(post.createdAgo).add(
        Duration(minutes: c.minutesAfter),
      ),
      available: available,
    );
  }

  ReportedContent fromProduct(DummyProduct p, {bool available = true}) =>
      ReportedContent(
        title: p.title,
        body: p.description ?? '',
        authorUsername: p.seller,
        imageCount: p.images,
        meta: '${_rp(p.price)} - ${p.condition == ItemCondition.used ? 'Second' : 'Baru'}',
        createdAt: now.subtract(Duration(hours: p.ageHours)),
        available: available,
      );

  final spam = _post('p16');
  final privacy = _post('p17');
  final adult = _post('p18');
  final harass = _comment('p8_c6');
  final dismissed = _comment('p1_c3');

  final cases = <ReportCase>[
    ReportCase(
      target: ReportTarget.post,
      targetId: spam.id,
      status: ReportStatus.pending,
      reportCount: 4,
      reasons: {ReportReason.spam: 3, ReportReason.scam: 1},
      notes: const ['Posting hal yang sama berulang kali di banyak tag.'],
      firstReportedAt: ago(h: 5),
      lastReportedAt: ago(m: 20),
      autoHidden: true,
      priorViolations: 1,
      content: fromPost(spam),
    ),
    ReportCase(
      target: ReportTarget.product,
      targetId: 'm7',
      status: ReportStatus.pending,
      reportCount: 2,
      reasons: {ReportReason.scam: 2},
      notes: const ['Minta DP lewat transfer sebelum bertemu.'],
      firstReportedAt: ago(h: 9),
      lastReportedAt: ago(h: 2),
      autoHidden: true,
      content: fromProduct(_product('m7')),
    ),
    ReportCase(
      target: ReportTarget.comment,
      targetId: harass.id,
      status: ReportStatus.pending,
      reportCount: 2,
      reasons: {ReportReason.harassment: 1, ReportReason.hate: 1},
      firstReportedAt: ago(h: 3),
      lastReportedAt: ago(h: 1),
      priorViolations: 2,
      content: fromComment(harass),
    ),
    ReportCase(
      target: ReportTarget.post,
      targetId: privacy.id,
      status: ReportStatus.pending,
      reportCount: 1,
      reasons: {ReportReason.privacy: 1},
      notes: const ['Memuat nomor HP dan alamat kos orang lain.'],
      firstReportedAt: ago(h: 12),
      lastReportedAt: ago(h: 12),
      content: fromPost(privacy),
    ),
    ReportCase(
      target: ReportTarget.message,
      targetId: 'msg-88',
      status: ReportStatus.pending,
      reportCount: 1,
      reasons: {ReportReason.harassment: 1},
      firstReportedAt: ago(d: 1, h: 2),
      lastReportedAt: ago(d: 1, h: 2),
      content: ReportedContent(
        body: _dm('msg-88').text,
        authorUsername: _dm('msg-88').from,
        createdAt: now.subtract(_dm('msg-88').ago),
        lines: [
          for (final m in _dmThread('d6').messages.where((m) => m.id != 'msg-88' && m.id != 'msg-85'))
            '${m.from == 'nadia_putri' ? 'Kamu' : m.from}: ${m.text}',
        ],
      ),
    ),
    ReportCase(
      target: ReportTarget.user,
      targetId: 'bem_resmi_np',
      status: ReportStatus.pending,
      reportCount: 1,
      reasons: {ReportReason.other: 1},
      notes: const ['Foto profil dan bio meniru akun BEM.'],
      firstReportedAt: ago(d: 2),
      lastReportedAt: ago(d: 2),
      content: const ReportedContent(
        title: '@bem_resmi_np',
        body: 'Bio: "Akun resmi BEM Nusa Putra. Hubungi untuk titip jual."',
        authorUsername: 'bem_resmi_np',
      ),
    ),
    ReportCase(
      target: ReportTarget.post,
      targetId: adult.id,
      status: ReportStatus.resolved,
      reportCount: 3,
      reasons: {ReportReason.adult: 3},
      firstReportedAt: ago(d: 3),
      lastReportedAt: ago(d: 3),
      handledAt: ago(d: 2),
      handledBy: 'mod_np',
      action: ModerationAction.hide,
      actionNote: 'Konten dewasa, melanggar aturan komunitas.',
      priorViolations: 3,
      content: fromPost(adult, available: false),
    ),
    ReportCase(
      target: ReportTarget.comment,
      targetId: dismissed.id,
      status: ReportStatus.dismissed,
      reportCount: 1,
      reasons: {ReportReason.misinformation: 1},
      firstReportedAt: ago(d: 5),
      lastReportedAt: ago(d: 5),
      handledAt: ago(d: 4),
      handledBy: 'mod_np',
      action: ModerationAction.dismiss,
      content: fromComment(dismissed),
    ),
  ];

  final appeals = <Appeal>[
    Appeal(
      id: 'ap0',
      message:
          'Saya tidak sengaja memposting tautan itu. Mohon dipulihkan, '
          'saya sudah membaca aturan komunitas.',
      createdAt: ago(h: 6),
      accountLabel: '@promo_kilat',
    ),
    Appeal(
      id: 'ap_old',
      message: 'Akun saya diblokir padahal itu foto bukan milik saya.',
      createdAt: ago(d: 2, h: 5),
      accountLabel: '@akun_lama',
      status: AppealStatus.rejected,
      decidedBy: 'admin',
      decidedAt: ago(d: 1, h: 20),
      note: 'Pelanggaran berat terhadap aturan konten dewasa.',
    ),
  ];

  final audit = <AuditEntry>[
    AuditEntry(
      actor: 'admin',
      action: 'appeal_reject',
      target: 'ap_old',
      detail: 'Pelanggaran berat terhadap aturan konten dewasa.',
      createdAt: ago(d: 1, h: 20),
    ),
    AuditEntry(
      actor: 'mod_np',
      action: ModerationAction.dismiss.name,
      target: 'comment:${dismissed.id}',
      createdAt: ago(d: 4),
    ),
    AuditEntry(
      actor: 'mod_np',
      action: ModerationAction.hide.name,
      target: 'post:${adult.id}',
      detail: 'Konten dewasa, melanggar aturan komunitas.',
      createdAt: ago(d: 2),
    ),
    AuditEntry(
      actor: 'admin',
      action: ModerationAction.ban.name,
      target: 'user:akun_lama',
      detail: 'Berulang kali mengunggah konten dewasa.',
      createdAt: ago(d: 2, h: 3),
    ),
  ];

  return DummyModerationData(cases: cases, appeals: appeals, audit: audit);
}
