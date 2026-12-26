import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/session/session.dart';
import '../../../../core/supabase/supabase_providers.dart';
import '../../../../core/utils/format.dart';
import '../../../../dummy/dummy.dart';
import '../../../../shared/models/app_user.dart';
import '../../../chat/data/fake_dm_repository.dart';
import '../../../chat/data/fake_market_chat_repository.dart';
import '../../../chat/presentation/dm_providers.dart';
import '../../../chat/presentation/market_chat_providers.dart';
import '../../../market/data/fake_market_repository.dart';
import '../../../market/domain/product.dart';
import '../../../market/presentation/market_providers.dart';
import '../../../notifications/data/fake_notification_repository.dart';
import '../../../notifications/domain/app_notification.dart';
import '../../../notifications/presentation/notification_providers.dart';

import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../comments/data/fake_comment_repository.dart';
import '../../../comments/presentation/providers/comment_providers.dart';
import '../../../timeline/data/fake_post_repository.dart';
import '../../../timeline/presentation/providers/feed_providers.dart';
import '../../data/admin_tools_repository.dart';
import '../../data/fake_admin_tools_repository.dart';
import '../../data/fake_report_repository.dart';
import '../../data/report_repository.dart';
import '../../data/supabase_admin_tools_repository.dart';
import '../../data/supabase_report_repository.dart';
import '../../domain/moderation_action.dart';
import '../../domain/report.dart';
import '../../domain/report_case.dart';

// ---------------------------------------------------------------------------
// Penghubung moderasi <-> Home, Market, Chat, dan Notifikasi (repo palsu).
// Saat backend siap, semua fungsi di bawah diganti RPC server.
// ---------------------------------------------------------------------------

String? _authorOf(Ref ref, ReportTarget target, String id) {
  switch (target) {
    case ReportTarget.post:
      final posts = ref.read(postRepositoryProvider);
      return posts is FakePostRepository ? posts.authorIdOfPost(id) : null;
    case ReportTarget.comment:
      final comments = ref.read(commentRepositoryProvider);
      return comments is FakeCommentRepository
          ? comments.authorIdOfComment(id)
          : null;
    case ReportTarget.product:
      final market = ref.read(marketRepositoryProvider);
      return market is FakeMarketRepository ? market.sellerIdOf(id) : null;
    case ReportTarget.message:
      final dm = ref.read(dmRepositoryProvider);
      final fromDm = dm is FakeDmRepository ? dm.senderOfMessage(id) : null;
      if (fromDm != null) {
        return fromDm;
      }
      final chat = ref.read(marketChatRepositoryProvider);
      final fromChat = chat is FakeMarketChatRepository
          ? chat.senderOfMessage(id)
          : null;
      if (fromChat != null) {
        return fromChat;
      }
      // Pesan dari data contoh yang bukan milik akun yang sedang masuk.
      for (final t in kDummyDmThreads) {
        for (final m in t.messages) {
          if (m.id == id) {
            return DummyDirectory.instance.byUsername(m.from)?.id;
          }
        }
      }
      return null;
    case ReportTarget.user:
      return DummyDirectory.instance.byUsername(id)?.id;
  }
}

/// Turunkan/pulihkan konten di repo yang memilikinya.
void _setVisible(Ref ref, ReportTarget target, String id, bool visible) {
  switch (target) {
    case ReportTarget.post:
      final posts = ref.read(postRepositoryProvider);
      if (posts is FakePostRepository) {
        posts.setModerationHidden(id, hidden: !visible);
      }
    case ReportTarget.comment:
      final comments = ref.read(commentRepositoryProvider);
      if (!visible && comments is FakeCommentRepository) {
        comments.moderatorDelete(id).catchError((Object _) => null);
      }
    case ReportTarget.product:
      final market = ref.read(marketRepositoryProvider);
      if (market is FakeMarketRepository) {
        market.setModerationHidden(id, hidden: !visible);
      }
    case ReportTarget.message:
      if (visible) {
        return;
      }
      final dm = ref.read(dmRepositoryProvider);
      if (dm is FakeDmRepository) {
        dm.moderatorRemoveMessage(id);
      }
      final chat = ref.read(marketChatRepositoryProvider);
      if (chat is FakeMarketChatRepository) {
        chat.moderatorRemoveMessage(id);
      }
    case ReportTarget.user:
      break;
  }
}

void _onBanned(Ref ref, String accountId) {
  final posts = ref.read(postRepositoryProvider);
  if (posts is FakePostRepository) {
    posts.hideAllPostsOf(accountId);
  }
  final market = ref.read(marketRepositoryProvider);
  if (market is FakeMarketRepository) {
    market.hideAllProductsOf(accountId);
  }
}

/// Notifikasi untuk pemilik konten/akun yang ditindak.
void _notifyOwner(
  Ref ref,
  String accountId,
  String title,
  String body, {
  String? route,
}) {
  final notifs = ref.read(notificationRepositoryProvider);
  if (notifs is FakeNotificationRepository) {
    notifs.add(
      type: NotifType.system,
      category: NotifCategory.general,
      title: title,
      body: body,
      recipientId: accountId,
      route: route,
    );
  }
}

/// Notifikasi khusus admin (laporan baru, banding, auto-sembunyi).
void _alertAdmins(
  Ref ref,
  String title,
  String body,
  String route, {
  bool appeal = false,
}) {
  final notifs = ref.read(notificationRepositoryProvider);
  if (notifs is FakeNotificationRepository) {
    notifs.addForAdmins(
      type: appeal ? NotifType.appeal : NotifType.report,
      title: title,
      body: body,
      route: route,
      tag: appeal ? 'Perlu keputusan' : 'Perlu ditinjau',
    );
  }
}

ReportedContent? _snapshotOf(Ref ref, ReportTarget target, String id) {
  if (target == ReportTarget.product) {
    final market = ref.read(marketRepositoryProvider);
    final p = market.findById(id);
    if (p == null) {
      return null;
    }
    return ReportedContent(
      title: p.title,
      body: p.description,
      authorUsername: userById(p.sellerId).username,
      imageCount: p.imageCount,
      meta: '${formatRp(p.price)} - ${p.condition == ItemCondition.used ? 'Second' : 'Baru'}',
      createdAt: p.createdAt,
    );
  }
  if (target == ReportTarget.message) {
    final dm = ref.read(dmRepositoryProvider);
    final m = dm is FakeDmRepository ? dm.messageById(id) : null;
    final chat = ref.read(marketChatRepositoryProvider);
    final c = m ?? (chat is FakeMarketChatRepository ? chat.messageById(id) : null);
    if (c == null) {
      return null;
    }
    return ReportedContent(
      body: c.body ?? c.preview,
      authorUsername: c.senderId == null ? null : userById(c.senderId!).username,
      createdAt: c.createdAt,
    );
  }
  return null;
}

/// Online (Supabase). Preview/tes memakai
/// `reportRepositoryProvider.overrideWith(buildFakeReportRepository)`.
final reportRepositoryProvider = Provider<ReportRepository>((ref) {
  return SupabaseReportRepository(
    ref.watch(supabaseProvider),
    meId: ref.watch(currentUserIdProvider),
  );
});

/// Repo palsu untuk preview: tindakan moderasi menyembunyikan/memulihkan
/// konten di repo palsu Home, Market, dan Chat.
ReportRepository buildFakeReportRepository(Ref ref) {
  return FakeReportRepository(
    currentUser: () => ref.read(authControllerProvider).user,
    // Repo palsu: tindakan moderasi menyembunyikan/memulihkan konten di
    // Home, Market, dan Chat.
    onVisibilityChanged: (target, id, visible) =>
        _setVisible(ref, target, id, visible),
    resolveAuthorId: (target, id) => _authorOf(ref, target, id),
    onAccountBanned: (accountId) => _onBanned(ref, accountId),
    onAdminAlert: (title, body, route, {bool appeal = false}) =>
        _alertAdmins(ref, title, body, route, appeal: appeal),
    onNotifyOwner: (accountId, title, body, {String? route}) =>
        _notifyOwner(ref, accountId, title, body, route: route),
    resolveSnapshot: (target, id) => _snapshotOf(ref, target, id),
  );
}

/// Alat moderator/admin dari menu titik tiga (takedown, peringatan, suspend,
/// blokir, hapus komentar, buka identitas). Online (RPC `staff_act` dkk);
/// preview memakai `adminToolsRepositoryProvider.overrideWith(buildFakeAdminTools)`.
final adminToolsRepositoryProvider = Provider<AdminToolsRepository>((ref) {
  return SupabaseAdminToolsRepository(ref.watch(supabaseProvider));
});

AdminToolsRepository buildFakeAdminTools(Ref ref) {
  return FakeAdminToolsRepository(
    currentUser: () => ref.read(authControllerProvider).user,
    resolveAuthorId: (target, id) => _authorOf(ref, target, id),
    hideContent: (target, id) => _setVisible(ref, target, id, false),
    onAccountBanned: (accountId) => _onBanned(ref, accountId),
    onNotifyOwner: (accountId, title, body) =>
        _notifyOwner(ref, accountId, title, body),
    recordAudit: (entry) {
      final r = ref.read(reportRepositoryProvider);
      if (r is FakeReportRepository) {
        r.recordAudit(entry);
      }
    },
    settleCase: (target, id, action, by, note) {
      final r = ref.read(reportRepositoryProvider);
      if (r is FakeReportRepository) {
        r.settleCase(target, id, action, by, note);
      }
    },
  );
}

/// Kunci antrean: tab (menunggu/selesai) + filter jenis konten.
typedef QueueQuery = ({bool handled, ReportTarget? target});

final reportQueueProvider = FutureProvider.autoDispose
    .family<List<ReportCase>, QueueQuery>((ref, q) {
      return ref
          .watch(reportRepositoryProvider)
          .fetchQueue(handled: q.handled, target: q.target);
    });

final pendingReportCountProvider = FutureProvider.autoDispose<int>((ref) {
  return ref.watch(reportRepositoryProvider).pendingCount();
});

final reportCaseProvider = FutureProvider.autoDispose
    .family<ReportCase, String>((ref, id) {
      return ref.watch(reportRepositoryProvider).getCase(id);
    });

/// Banding: false = menunggu, true = sudah diputuskan.
final appealsProvider = FutureProvider.autoDispose.family<List<Appeal>, bool>((
  ref,
  decided,
) {
  return ref.watch(reportRepositoryProvider).fetchAppeals(decided: decided);
});
