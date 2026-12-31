import 'package:wts/features/auth/domain/user_profile.dart';
import 'package:wts/features/moderation/data/admin_tools_repository.dart';
import 'package:wts/features/moderation/data/report_repository.dart';
import 'package:wts/features/moderation/data/supabase_report_repository.dart';
import 'package:wts/features/moderation/domain/moderation_action.dart';
import 'package:wts/features/moderation/domain/report.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

/// Tindakan langsung staf (menu titik tiga) online.
///
/// Semua lewat RPC server yang memeriksa peran sendiri:
/// - `staff_act` (konten atau akun; satu jalur kode dengan laporan warga)
/// - `admin_restore_user` (cabut suspend/blokir; admin)
/// - `admin_reveal_author` (identitas penulis anonim; admin, tercatat audit)
/// - `admin_set_role` (naikkan jadi moderator/admin; admin, tercatat audit)
/// Aplikasi tidak menebak izin: kalau server menolak, pesannya ditampilkan.
class SupabaseAdminToolsRepository implements AdminToolsRepository {
  SupabaseAdminToolsRepository(this._client);

  final sb.SupabaseClient _client;

  static ReportException _fail(Object e) => SupabaseReportRepository.wrapError(e);

  Future<void> _staffAct(
    ReportTarget target,
    String id,
    ModerationAction action,
    String? reason,
  ) async {
    final code = serverActionOf(action);
    if (code == null) {
      throw const ReportException(
        'Aksi ini belum tersedia di server.',
        code: 'unsupported',
      );
    }
    if (action == ModerationAction.dismiss) {
      throw const ReportException('Tindakan tidak valid', code: 'invalid');
    }
    final note = reason?.trim();
    await _client.rpc<void>(
      'staff_act',
      params: {
        'p_type': target.name,
        'p_id': id,
        'p_action': code,
        'p_note': note == null || note.isEmpty ? null : note,
      },
    );
  }

  /// Staf boleh membaca `profiles` (termasuk akun yang sedang diblokir).
  Future<Map<String, dynamic>> _profileOf(String username) async {
    final row = await _client
        .from('profiles')
        .select('id, username, role, status, strike_count, suspended_until, muted_until')
        .eq('username', username)
        .maybeSingle();
    if (row == null) {
      throw const ReportException('Akun tidak ditemukan', code: 'not_found');
    }
    return row;
  }

  @override
  Future<bool> actOnContent({
    required ReportTarget target,
    required String targetId,
    required ModerationAction action,
    String? reason,
  }) async {
    try {
      if (target == ReportTarget.message || target == ReportTarget.user) {
        // Server menolak pesan (bukan konten publik); akun lewat actOnUser.
        throw const ReportException(
          'Tindakan langsung tidak tersedia untuk jenis ini. Gunakan Laporkan.',
          code: 'invalid',
        );
      }
      await _staffAct(target, targetId, action, reason);
      return action.hidesContent;
    } catch (e) {
      throw _fail(e);
    }
  }

  @override
  Future<void> actOnUser({
    required String username,
    required ModerationAction action,
    String? reason,
  }) async {
    try {
      final p = await _profileOf(username);
      await _staffAct(ReportTarget.user, '${p['id']}', action, reason);
    } catch (e) {
      throw _fail(e);
    }
  }

  @override
  Future<void> restoreUser({required String username, String? reason}) async {
    try {
      final p = await _profileOf(username);
      final note = reason?.trim();
      await _client.rpc<void>(
        'admin_restore_user',
        params: {
          'p_user': p['id'],
          'p_note': note == null || note.isEmpty ? null : note,
        },
      );
    } catch (e) {
      throw _fail(e);
    }
  }

  @override
  Future<String> revealAuthor({
    required ReportTarget target,
    required String targetId,
  }) async {
    try {
      String? postId;
      if (target == ReportTarget.post) {
        postId = targetId;
      } else if (target == ReportTarget.comment) {
        final c = await _client
            .from('comments_public')
            .select('post_id')
            .eq('id', targetId)
            .maybeSingle();
        postId = c?['post_id'] == null ? null : '${c!['post_id']}';
      }
      if (postId == null) {
        throw const ReportException('Penulis tidak diketahui', code: 'not_found');
      }
      final uid = await _client.rpc<dynamic>(
        'admin_reveal_author',
        params: {'p_post': postId},
      );
      final row = await _client
          .from('profiles')
          .select('username')
          .eq('id', '$uid')
          .maybeSingle();
      final name = row?['username'];
      if (name == null) {
        throw const ReportException('Penulis tidak diketahui', code: 'not_found');
      }
      return '$name';
    } catch (e) {
      throw _fail(e);
    }
  }

  @override
  Future<void> promote({
    required String username,
    required UserRole role,
  }) async {
    try {
      final p = await _profileOf(username);
      await _client.rpc<void>(
        'admin_set_role',
        params: {'p_user': p['id'], 'p_role': role.name},
      );
    } catch (e) {
      throw _fail(e);
    }
  }

  @override
  Future<UserModerationInfo> userInfo(String username) async {
    try {
      final p = await _profileOf(username);
      return userModerationInfoFromRow(p);
    } catch (e) {
      throw _fail(e);
    }
  }
}

UserModerationInfo userModerationInfoFromRow(Map<String, dynamic> p) {
  final until = p['suspended_until'];
  final muted = p['muted_until'] == null
      ? null
      : DateTime.parse('${p['muted_until']}').toLocal();
  return UserModerationInfo(
    username: '${p['username']}',
    role: UserRole.values.firstWhere(
      (r) => r.name == p['role'],
      orElse: () => UserRole.user,
    ),
    status: AccountStatus.values.firstWhere(
      (s) => s.name == p['status'],
      orElse: () => AccountStatus.active,
    ),
    violations: (p['strike_count'] as num?)?.toInt() ?? 0,
    suspendedUntil: until == null ? null : DateTime.parse('$until').toLocal(),
    // bisu yang sudah lewat tidak dianggap bisu lagi
    mutedUntil: muted != null && muted.isAfter(DateTime.now()) ? muted : null,
  );
}
