import 'package:flutter_test/flutter_test.dart';
import 'package:wts/features/auth/domain/user_profile.dart';
import 'package:wts/features/moderation/data/report_repository.dart';
import 'package:wts/features/moderation/data/supabase_admin_tools_repository.dart';
import 'package:wts/features/moderation/data/supabase_report_repository.dart';

void main() {
  test('userModerationInfoFromRow membaca peran, status, dan strike', () {
    final i = userModerationInfoFromRow({
      'username': 'budi',
      'role': 'moderator',
      'status': 'suspended',
      'strike_count': 2,
      'suspended_until': '2026-12-30T00:00:00Z',
    });
    expect(i.username, 'budi');
    expect(i.role, UserRole.moderator);
    expect(i.status, AccountStatus.suspended);
    expect(i.violations, 2);
    expect(i.suspendedUntil, isNotNull);
    expect(i.isRestricted, isTrue);
    expect(i.isMuted, isFalse);
  });

  test('muted_until: masa depan = bisu, sudah lewat = tidak bisu', () {
    final future = DateTime.now().add(const Duration(days: 2)).toUtc().toIso8601String();
    final past = DateTime.now().subtract(const Duration(days: 2)).toUtc().toIso8601String();
    final a = userModerationInfoFromRow({'username': 'a', 'muted_until': future});
    final b = userModerationInfoFromRow({'username': 'b', 'muted_until': past});
    expect(a.isMuted, isTrue);
    expect(b.isMuted, isFalse);
  });

  test('nilai tak dikenal jatuh ke bawaan yang aman', () {
    final i = userModerationInfoFromRow({'username': 'x', 'role': '?', 'status': '?'});
    expect(i.role, UserRole.user);
    expect(i.status, AccountStatus.active);
    expect(i.violations, 0);
  });

  test('wrapError mempertahankan ReportException dan memetakan sisanya', () {
    const e = ReportException('x', code: 'forbidden');
    expect(identical(SupabaseReportRepository.wrapError(e), e), isTrue);
    final other = SupabaseReportRepository.wrapError(StateError('putus'));
    expect(other.code, 'network');
  });
}
