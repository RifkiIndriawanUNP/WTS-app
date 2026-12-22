import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wts/core/session/session.dart';
import 'package:wts/features/notifications/data/fake_notification_repository.dart';
import 'package:wts/features/notifications/domain/app_notification.dart';

/// Notifikasi palsu untuk preview (`overrideWith(buildFakeNotifications)`).
/// Hanya untuk preview/tes: aplikasi sungguhan memakai Supabase.
NotificationRepository buildFakeNotifications(Ref ref) =>
    FakeNotificationRepository(
      meId: () => ref.read(currentUserIdProvider),
      isAdmin: () => ref.read(isAdminProvider),
    );
