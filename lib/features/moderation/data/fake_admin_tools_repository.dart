import '../../../dummy/dummy.dart';
import '../../auth/domain/user_profile.dart';
import '../domain/moderation_action.dart';
import '../domain/report.dart';
import 'admin_tools_repository.dart';
import 'report_repository.dart';

/// Implementasi palsu: mengubah [DummyDirectory] (status akun) dan
/// menyembunyikan konten lewat callback repo postingan/komentar, jadi efeknya
/// langsung terlihat di seluruh app (Home, profil, masuk, antrean moderasi).
class FakeAdminToolsRepository implements AdminToolsRepository {
  FakeAdminToolsRepository({
    required this.currentUser,
    required this.resolveAuthorId,
    required this.hideContent,
    required this.onAccountBanned,
    required this.recordAudit,
    required this.settleCase,
    this.onNotifyOwner,
    this.latency = const Duration(milliseconds: 400),
    DummyDirectory? directory,
  }) : _dir = directory ?? DummyDirectory.instance;

  final UserProfile? Function() currentUser;
  final String? Function(ReportTarget target, String targetId)
  resolveAuthorId;

  /// Sembunyikan/hapus konten di repo postingan/komentar.
  final void Function(ReportTarget target, String targetId) hideContent;
  final void Function(String accountId) onAccountBanned;
  final void Function(AuditEntry entry) recordAudit;

  /// Tutup kasus laporan terbuka untuk konten yang sama (bila ada).
  final void Function(
    ReportTarget target,
    String targetId,
    ModerationAction action,
    String by,
    String? note,
  )
  settleCase;

  /// Beri tahu pemilik konten/akun yang ditindak (masuk ke Notifikasinya).
  final void Function(String accountId, String title, String body)?
  onNotifyOwner;
  final Duration latency;
  final DummyDirectory _dir;

  UserProfile _actor() {
    final u = currentUser();
    if (u == null || !u.isModerator) {
      throw const ReportException('Khusus moderator', code: 'forbidden');
    }
    return u;
  }

  void _check(UserProfile actor, ModerationAction action, String? reason) {
    if (action == ModerationAction.dismiss) {
      throw const ReportException('Tindakan tidak valid', code: 'invalid');
    }
    if (action.adminOnly && !actor.isAdmin) {
      throw const ReportException(
        'Tindakan ini khusus admin',
        code: 'forbidden',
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
  }

  void _checkTarget(UserProfile actor, String accountId) {
    if (accountId == actor.id) {
      throw const ReportException(
        'Kamu tidak bisa menindak dirimu sendiri',
        code: 'own_content',
      );
    }
    final role = _dir.byId(accountId)?.role ?? UserRole.user;
    if (role == UserRole.admin ||
        (role == UserRole.moderator && !actor.isAdmin)) {
      throw const ReportException(
        'Akun staf tidak bisa ditindak dari sini',
        code: 'forbidden',
      );
    }
  }

  void _tell(
    String accountId,
    ModerationAction action,
    String reason, {
    required bool content,
  }) {
    final tail = reason.isEmpty ? '' : ' Alasan: $reason';
    onNotifyOwner?.call(
      accountId,
      'Tindakan moderator: ${action.label}',
      (content
              ? 'Kontenmu ditinjau moderator.'
              : 'Akunmu ditinjau moderator.') +
          tail,
    );
  }

  void _apply(UserProfile actor, ModerationAction action, String accountId) {
    _dir.applyAction(action, accountId);
    if (action == ModerationAction.ban) {
      onAccountBanned(accountId);
    }
  }

  @override
  Future<bool> actOnContent({
    required ReportTarget target,
    required String targetId,
    required ModerationAction action,
    String? reason,
  }) async {
    await Future<void>.delayed(latency);
    final actor = _actor();
    _check(actor, action, reason);
    final authorId = resolveAuthorId(target, targetId);
    if (authorId == null) {
      throw const ReportException(
        'Konten sudah tidak tersedia',
        code: 'not_found',
      );
    }
    _checkTarget(actor, authorId);
    final r = (reason ?? '').trim();
    if (action.hidesContent) {
      hideContent(target, targetId);
    }
    _apply(actor, action, authorId);
    recordAudit(
      AuditEntry(
        actor: actor.username,
        action: action.name,
        target: '${target.name}:$targetId',
        detail: r.isEmpty ? null : r,
        createdAt: DateTime.now(),
      ),
    );
    settleCase(target, targetId, action, actor.username, r.isEmpty ? null : r);
    _tell(authorId, action, r, content: true);
    return action.hidesContent;
  }

  @override
  Future<void> actOnUser({
    required String username,
    required ModerationAction action,
    String? reason,
  }) async {
    await Future<void>.delayed(latency);
    final actor = _actor();
    _check(actor, action, reason);
    final account = _dir.byUsername(username);
    if (account == null) {
      throw const ReportException('Pengguna tidak ditemukan', code: 'not_found');
    }
    _checkTarget(actor, account.id);
    final r = (reason ?? '').trim();
    _apply(actor, action, account.id);
    _tell(account.id, action, r, content: false);
    recordAudit(
      AuditEntry(
        actor: actor.username,
        action: action.name,
        target: 'user:$username',
        detail: r.isEmpty ? null : r,
        createdAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<void> restoreUser({required String username, String? reason}) async {
    await Future<void>.delayed(latency);
    final actor = _actor();
    if (!actor.isAdmin) {
      throw const ReportException('Tindakan ini khusus admin', code: 'forbidden');
    }
    final account = _dir.byUsername(username);
    if (account == null) {
      throw const ReportException('Pengguna tidak ditemukan', code: 'not_found');
    }
    _dir.lift(account.id);
    _dir.unmute(account.id);
    recordAudit(
      AuditEntry(
        actor: actor.username,
        action: 'restore',
        target: 'user:$username',
        detail: (reason ?? '').trim().isEmpty ? null : reason!.trim(),
        createdAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<String> revealAuthor({
    required ReportTarget target,
    required String targetId,
  }) async {
    await Future<void>.delayed(latency);
    final actor = _actor();
    if (!actor.isAdmin) {
      throw const ReportException('Tindakan ini khusus admin', code: 'forbidden');
    }
    final name = _dir.usernameOf(resolveAuthorId(target, targetId));
    if (name == null) {
      throw const ReportException('Penulis tidak diketahui', code: 'not_found');
    }
    recordAudit(
      AuditEntry(
        actor: actor.username,
        action: 'reveal_author',
        target: '${target.name}:$targetId',
        createdAt: DateTime.now(),
      ),
    );
    return name;
  }

  @override
  Future<UserModerationInfo> userInfo(String username) async {
    await Future<void>.delayed(latency);
    _actor();
    final account = _dir.byUsername(username);
    if (account == null) {
      throw const ReportException('Pengguna tidak ditemukan', code: 'not_found');
    }
    return UserModerationInfo(
      username: account.username,
      role: account.role,
      status: _dir.statusOf(account.id),
      violations: _dir.violationsOf(account.id),
      suspendedUntil: _dir.suspendedUntilOf(account.id),
      mutedUntil: _dir.mutedUntilOf(account.id),
    );
  }
}
