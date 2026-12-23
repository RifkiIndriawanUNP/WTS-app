import '../../../dummy/dummy.dart';
import '../../auth/domain/user_profile.dart';
import '../domain/moderation_action.dart';
import '../domain/report.dart';
import '../domain/report_case.dart';
import 'report_repository.dart';

/// Penyimpanan laporan di memori (tanpa backend). Kasus awalnya dari
/// `lib/dummy/dummy_reports.dart` dan merujuk konten & akun nyata.
class FakeReportRepository implements ReportRepository {
  FakeReportRepository({
    this.latency = const Duration(milliseconds: 500),
    this.currentUser,
    this.onVisibilityChanged,
    this.resolveAuthorId,
    this.onAccountBanned,
    this.onAdminAlert,
    this.onNotifyOwner,
    this.resolveSnapshot,
    DateTime Function()? clock,
    DummyDirectory? directory,
  }) : _clock = clock ?? DateTime.now,
       _dir = directory ?? DummyDirectory.instance {
    _seed();
  }

  final DummyDirectory _dir;

  /// Mencari id akun penulis sebuah konten (post/komentar). Diisi dari repo
  /// postingan/komentar; null = hanya memakai data contoh.
  final String? Function(ReportTarget target, String targetId)?
  resolveAuthorId;

  /// Dipanggil saat akun diblokir (agar semua postingannya disembunyikan).
  final void Function(String accountId)? onAccountBanned;

  /// Beri tahu admin (notifikasi khusus admin): laporan baru, konten
  /// disembunyikan otomatis, banding baru. [route] membuka kasusnya.
  final void Function(
    String title,
    String body,
    String route, {
    bool appeal,
  })?
  onAdminAlert;

  /// Beri tahu pemilik konten tentang tindakan moderator.
  final void Function(
    String accountId,
    String title,
    String body, {
    String? route,
  })?
  onNotifyOwner;

  /// Salinan isi barang/pesan dari repo Market/Chat (null = data contoh).
  final ReportedContent? Function(ReportTarget target, String targetId)?
  resolveSnapshot;

  final Duration latency;

  /// Pengguna aktif; antrean hanya untuk moderator/admin.
  final UserProfile? Function()? currentUser;
  final DateTime Function() _clock;

  /// Dipanggil saat tindakan mengubah tampilnya konten (hide/hapus/suspend/
  /// ban = false; abaikan setelah auto-sembunyi = true). Dipakai tampilan
  /// untuk menyembunyikan konten di repo palsu lain.
  final void Function(ReportTarget target, String targetId, bool visible)?
  onVisibilityChanged;

  final Set<String> _sent = {};
  final Map<String, ReportCase> _cases = {};
  final List<AuditEntry> _audit = [];
  final List<Appeal> _appeals = [];
  bool _appealSent = false;

  /// Tindakan yang sudah dicatat (untuk tes).
  List<AuditEntry> get auditEntries => List.unmodifiable(_audit);

  /// Laporan yang terkirim lewat [submit] (untuk tes).
  int get count => _sent.length;

  /// Ambang auto-sembunyi: 3 pelapor unik, atau 2 untuk penipuan barang.
  static bool _shouldAutoHide(
    ReportTarget t,
    Map<ReportReason, int> reasons,
    int n,
  ) {
    if (n >= 3) {
      return true;
    }
    return t == ReportTarget.product && (reasons[ReportReason.scam] ?? 0) >= 2;
  }

  UserProfile _requireModerator() {
    final u = currentUser?.call();
    if (u == null || !u.isModerator) {
      throw const ReportException('Khusus moderator', code: 'forbidden');
    }
    return u;
  }

  UserProfile _requireAdmin() {
    final u = currentUser?.call();
    if (u == null || !u.isAdmin) {
      throw const ReportException('Khusus admin', code: 'forbidden');
    }
    return u;
  }

  @override
  Future<void> submit({
    required ReportTarget target,
    required String targetId,
    required ReportReason reason,
    String? note,
  }) async {
    await Future<void>.delayed(latency);
    final n = (note ?? '').trim();
    if (n.length > ReportRules.noteMax) {
      throw const ReportException('Catatan terlalu panjang', code: 'invalid');
    }
    final key = '${target.name}:$targetId';
    if (!_sent.add(key)) {
      throw const ReportException(
        'Kamu sudah melaporkan ini. Moderator sedang meninjaunya.',
        code: 'already_reported',
      );
    }
    final now = _clock();
    final old = _cases[key];
    if (old == null || old.status.isHandled) {
      // Kasus baru (atau dibuka lagi karena ada laporan baru setelah ditangani).
      final reasons = {reason: 1};
      final hidden = _shouldAutoHide(target, reasons, 1);
      _alertNew(target, targetId, reason, 1, newlyHidden: hidden);
      if (hidden) {
        onVisibilityChanged?.call(target, targetId, false);
      }
      _cases[key] = ReportCase(
        target: target,
        targetId: targetId,
        status: ReportStatus.pending,
        reportCount: 1,
        reasons: reasons,
        notes: n.isEmpty ? const [] : [n],
        firstReportedAt: now,
        lastReportedAt: now,
        autoHidden: _shouldAutoHide(target, reasons, 1),
        priorViolations: old?.priorViolations ?? 0,
        content: old?.content ?? _snapshot(target, targetId, now),
      );
      return;
    }
    final reasons = {...old.reasons, reason: (old.reasons[reason] ?? 0) + 1};
    final total = old.reportCount + 1;
    final nowHidden = _shouldAutoHide(target, reasons, total);
    if (nowHidden && !old.autoHidden) {
      onVisibilityChanged?.call(target, targetId, false);
      _alertNew(target, targetId, reason, total, newlyHidden: true);
    }
    _cases[key] = ReportCase(
      target: old.target,
      targetId: old.targetId,
      status: old.status,
      reportCount: total,
      reasons: reasons,
      notes: n.isEmpty ? old.notes : [...old.notes, n],
      firstReportedAt: old.firstReportedAt,
      lastReportedAt: now,
      content: old.content,
      autoHidden: old.autoHidden || _shouldAutoHide(target, reasons, total),
      priorViolations: old.priorViolations,
    );
  }

  static String _targetLabel(ReportTarget t) => switch (t) {
    ReportTarget.post => 'postingan',
    ReportTarget.comment => 'komentar',
    ReportTarget.product => 'barang Market',
    ReportTarget.message => 'pesan chat',
    ReportTarget.user => 'akun',
  };

  /// Notifikasi khusus admin untuk laporan baru / konten disembunyikan otomatis.
  void _alertNew(
    ReportTarget target,
    String targetId,
    ReportReason reason,
    int total, {
    required bool newlyHidden,
  }) {
    final who = _dir.usernameOf(_authorIdOf(target, targetId));
    final label = _targetLabel(target);
    final owner = who == null ? '' : ' dari @$who';
    onAdminAlert?.call(
      newlyHidden
          ? 'Disembunyikan otomatis: $label$owner'
          : 'Laporan baru: $label$owner',
      newlyHidden
          ? '$total laporan masuk (${reason.label}). Konten disembunyikan sampai moderator menindaklanjuti.'
          : 'Alasan: ${reason.label}. Menunggu tinjauan moderator.',
      '/moderation/${target.name}:$targetId',
    );
  }

  String? _authorIdOf(ReportTarget target, String targetId) {
    final fromRepo = resolveAuthorId?.call(target, targetId);
    if (fromRepo != null) {
      return fromRepo;
    }
    return target == ReportTarget.user ? _dir.byUsername(targetId)?.id : null;
  }

  @override
  Future<List<ReportCase>> fetchQueue({
    bool handled = false,
    ReportTarget? target,
  }) async {
    await Future<void>.delayed(latency);
    _requireModerator();
    final list = _cases.values
        .where((c) => c.status.isHandled == handled)
        .where((c) => target == null || c.target == target)
        .toList();
    if (handled) {
      list.sort(
        (a, b) => (b.handledAt ?? b.lastReportedAt).compareTo(
          a.handledAt ?? a.lastReportedAt,
        ),
      );
    } else {
      list.sort((a, b) {
        final p = b.priority.compareTo(a.priority);
        return p != 0 ? p : a.firstReportedAt.compareTo(b.firstReportedAt);
      });
    }
    return list;
  }

  @override
  Future<ReportCase> getCase(String id) async {
    await Future<void>.delayed(latency);
    _requireModerator();
    final c = _cases[id];
    if (c == null) {
      throw const ReportException('Laporan tidak ditemukan', code: 'not_found');
    }
    return c;
  }

  @override
  Future<int> pendingCount() async {
    await Future<void>.delayed(latency);
    _requireModerator();
    return _cases.values.where((c) => !c.status.isHandled).length;
  }

  @override
  Future<ReportCase> moderate({
    required String caseId,
    required ModerationAction action,
    String? reason,
  }) async {
    await Future<void>.delayed(latency);
    final actor = _requireModerator();
    if (action.adminOnly && !actor.isAdmin) {
      throw const ReportException(
        'Tindakan ini khusus admin',
        code: 'forbidden',
      );
    }
    final c = _cases[caseId];
    if (c == null) {
      throw const ReportException('Laporan tidak ditemukan', code: 'not_found');
    }
    if (c.status.isHandled) {
      throw const ReportException(
        'Laporan ini sudah ditangani',
        code: 'already_handled',
      );
    }
    final r = (reason ?? '').trim();
    if (action.needsReason &&
        (r.length < ModerationRules.reasonMin ||
            r.length > ModerationRules.reasonMax)) {
      throw const ReportException(
        'Alasan wajib diisi (5-300 karakter)',
        code: 'invalid',
      );
    }
    final now = _clock();
    final next = c.handled(
      action: action,
      by: actor.username,
      at: now,
      note: r.isEmpty ? null : r,
    );
    _cases[caseId] = next;
    _audit.insert(
      0,
      AuditEntry(
        actor: actor.username,
        action: action.name,
        target: caseId,
        detail: r.isEmpty ? null : r,
        createdAt: now,
      ),
    );
    if (action.hidesContent) {
      onVisibilityChanged?.call(c.target, c.targetId, false);
    } else if (action == ModerationAction.dismiss && c.autoHidden) {
      onVisibilityChanged?.call(c.target, c.targetId, true);
    }
    // Sanksi pada akun pemilik konten (peringatan, bisu, suspend, blokir).
    final authorId = _authorId(c);
    if (authorId != null) {
      _dir.applyAction(action, authorId);
      if (action == ModerationAction.ban) {
        onAccountBanned?.call(authorId);
      }
      if (action != ModerationAction.dismiss) {
        onNotifyOwner?.call(
          authorId,
          'Tindakan moderator: ${action.label}',
          '${_targetLabel(c.target)[0].toUpperCase()}${_targetLabel(c.target).substring(1)}mu dilaporkan dan ditinjau moderator.${r.isEmpty ? '' : ' Alasan: $r'}',
          route: null,
        );
      }
    }
    return next;
  }

  @override
  Future<String> revealAuthor(String caseId) async {
    await Future<void>.delayed(latency);
    final actor = _requireAdmin();
    final c = _cases[caseId];
    if (c == null) {
      throw const ReportException('Laporan tidak ditemukan', code: 'not_found');
    }
    final name = c.content.isAnonymous
        ? _dir.usernameOf(_authorId(c))
        : c.content.authorUsername;
    if (name == null) {
      throw const ReportException('Penulis tidak diketahui', code: 'not_found');
    }
    _audit.insert(
      0,
      AuditEntry(
        actor: actor.username,
        action: 'reveal_author',
        target: caseId,
        createdAt: _clock(),
      ),
    );
    return name;
  }

  @override
  Future<List<AuditEntry>> fetchAuditLog() async {
    await Future<void>.delayed(latency);
    _requireAdmin();
    return List.of(_audit);
  }

  @override
  Future<void> submitAppeal({
    required String message,
    String? accountLabel,
  }) async {
    await Future<void>.delayed(latency);
    final m = message.trim();
    if (m.length < ModerationRules.appealMin ||
        m.length > ModerationRules.appealMax) {
      throw const ReportException(
        'Pesan banding 10-500 karakter',
        code: 'invalid',
      );
    }
    if (_appealSent) {
      throw const ReportException(
        'Banding hanya bisa diajukan satu kali.',
        code: 'already_appealed',
      );
    }
    _appealSent = true;
    _appeals.add(
      Appeal(
        id: 'ap${_appeals.length + 1}',
        message: m,
        createdAt: _clock(),
        accountLabel: accountLabel,
      ),
    );
    onAdminAlert?.call(
      'Banding baru${accountLabel == null ? '' : ' dari $accountLabel'}',
      m.length > 90 ? '${m.substring(0, 90)}...' : m,
      '/moderation',
      appeal: true,
    );
  }

  @override
  Future<List<Appeal>> fetchAppeals({bool decided = false}) async {
    await Future<void>.delayed(latency);
    _requireModerator();
    final list = _appeals
        .where((a) => (a.status != AppealStatus.pending) == decided)
        .toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<Appeal> decideAppeal({
    required String appealId,
    required bool accept,
    String? note,
  }) async {
    await Future<void>.delayed(latency);
    final actor = _requireAdmin();
    final i = _appeals.indexWhere((a) => a.id == appealId);
    if (i < 0) {
      throw const ReportException('Banding tidak ditemukan', code: 'not_found');
    }
    if (_appeals[i].status != AppealStatus.pending) {
      throw const ReportException(
        'Banding ini sudah diputuskan',
        code: 'already_handled',
      );
    }
    final n = (note ?? '').trim();
    final now = _clock();
    _appeals[i] = _appeals[i].decided(
      status: accept ? AppealStatus.accepted : AppealStatus.rejected,
      by: actor.username,
      at: now,
      note: n.isEmpty ? null : n,
    );
    if (accept) {
      final label = _appeals[i].accountLabel ?? '';
      final account = _dir.byUsername(label.replaceFirst('@', ''));
      if (account != null) {
        _dir.lift(account.id); // banding diterima = pembatasan dicabut
      }
    }
    _audit.insert(
      0,
      AuditEntry(
        actor: actor.username,
        action: accept ? 'appeal_accept' : 'appeal_reject',
        target: appealId,
        detail: n.isEmpty ? null : n,
        createdAt: now,
      ),
    );
    return _appeals[i];
  }

  /// Catatan audit dari alat admin langsung (menu titik tiga).
  void recordAudit(AuditEntry entry) => _audit.insert(0, entry);

  /// Tutup kasus laporan terbuka untuk konten yang sama setelah admin
  /// menindaknya langsung, supaya antrean tidak menyisakan kasus basi.
  void settleCase(
    ReportTarget target,
    String targetId,
    ModerationAction action,
    String by,
    String? note,
  ) {
    final c = _cases['${target.name}:$targetId'];
    if (c == null || c.status.isHandled) {
      return;
    }
    _cases[c.id] = c.handled(
      action: action,
      by: by,
      at: _clock(),
      note: note,
    );
  }

  /// id akun pemilik konten sebuah kasus (null bila tidak diketahui).
  String? _authorId(ReportCase c) {
    final fromRepo = resolveAuthorId?.call(c.target, c.targetId);
    if (fromRepo != null) {
      return fromRepo;
    }
    switch (c.target) {
      case ReportTarget.post:
        final p = kDummyPosts.where((x) => x.id == c.targetId).firstOrNull;
        return _dir.byUsername(p?.author)?.id;
      case ReportTarget.comment:
        final m = kDummyComments.where((x) => x.id == c.targetId).firstOrNull;
        return _dir.byUsername(m?.author)?.id;
      case ReportTarget.user:
        return _dir.byUsername(c.targetId)?.id;
      case ReportTarget.product:
      case ReportTarget.message:
        return _dir.byUsername(c.content.authorUsername)?.id;
    }
  }

  /// Salinan konten saat dilaporkan, dari data contoh bila ada.
  ReportedContent _snapshot(ReportTarget t, String id, DateTime now) {
    switch (t) {
      case ReportTarget.post:
        final p = kDummyPosts.where((x) => x.id == id).firstOrNull;
        if (p != null) {
          return ReportedContent(
            body: p.caption,
            authorUsername: p.anonymous ? null : p.author,
            isAnonymous: p.anonymous,
            imageCount: p.imageSeeds.length,
            createdAt: now.subtract(p.createdAgo),
          );
        }
      case ReportTarget.comment:
        final m = kDummyComments.where((x) => x.id == id).firstOrNull;
        if (m != null) {
          return ReportedContent(
            body: m.body,
            authorUsername: m.author,
          );
        }
      case ReportTarget.user:
        final a = _dir.byUsername(id);
        if (a != null) {
          return ReportedContent(
            title: '@${a.username}',
            body: a.bio == null ? 'Profil tanpa bio.' : 'Bio: "${a.bio}"',
            authorUsername: a.username,
          );
        }
      case ReportTarget.product:
      case ReportTarget.message:
        final fromRepo = resolveSnapshot?.call(t, id);
        if (fromRepo != null) {
          return fromRepo;
        }
    }
    return const ReportedContent(
      body: 'Salinan isi konten belum tersedia di mode pratinjau.',
    );
  }

  void _seed() {
    final data = buildDummyModeration(_clock());
    for (final c in data.cases) {
      _cases[c.id] = c;
    }
    _appeals.addAll(data.appeals);
    _audit.addAll(
      [...data.audit]..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
    );
  }
}
