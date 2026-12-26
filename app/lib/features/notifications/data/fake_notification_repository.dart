import 'package:wts/core/utils/fake_store.dart';
import 'package:wts/dummy/dummy.dart';
import 'package:wts/features/notifications/domain/app_notification.dart';

/// Notifikasi palsu (memori). SATU penyimpanan untuk semua akun: tiap
/// notifikasi punya penerima ([AppNotification.recipientId]) atau ditandai
/// khusus admin, dan [watch] hanya memancarkan yang boleh dilihat akun yang
/// sedang masuk. Jadi tindakan di satu akun (mis. pengguna melaporkan konten)
/// langsung muncul di notifikasi admin, dan sanksi admin muncul di akun
/// pemilik konten saat ia masuk.
class FakeNotificationRepository implements NotificationRepository {
  FakeNotificationRepository({
    required String Function() meId,
    required bool Function() isAdmin,
    DummyDirectory? directory,
  }) : _meOf = meId,
       _isAdminOf = isAdmin,
       _dir = directory ?? DummyDirectory.instance {
    _items.addAll(_seed());
  }

  final String Function() _meOf;
  final bool Function() _isAdminOf;
  final DummyDirectory _dir;
  final List<AppNotification> _items = [];
  final FakeStore _store = FakeStore();
  int _seq = 100;

  bool _mine(AppNotification n) =>
      n.visibleTo(_meOf(), isAdmin: _isAdminOf());

  List<AppNotification> _snapshot() {
    final cutoff = DateTime.now().subtract(const Duration(days: 30));
    final list =
        _items.where((n) => n.createdAt.isAfter(cutoff) && _mine(n)).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List.unmodifiable(list);
  }

  @override
  Stream<List<AppNotification>> watch() => _store.watch(
    _snapshot,
    initialDelay: const Duration(milliseconds: 400),
  );

  /// Tambah notifikasi untuk satu akun ([recipientId]). Dipanggil repo chat
  /// palsu (lawan bicara bertindak) dan alat moderasi (hasil tindakan).
  void add({
    required NotifType type,
    required NotifCategory category,
    required String title,
    required String body,
    required String recipientId,
    String? actorId,
    String? route,
    String? tag,
  }) {
    final isOffer = type == NotifType.offer;
    _items.add(
      AppNotification(
        id: 'n${_seq++}',
        type: type,
        category: category,
        title: title,
        body: body,
        createdAt: DateTime.now(),
        actorId: actorId,
        route: route,
        recipientId: recipientId,
        tag: tag ?? (isOffer ? 'Perlu tindakan' : null),
        actions: isOffer
            ? const [NotifAction.approve, NotifAction.view]
            : const [],
      ),
    );
    _store.notify();
  }

  /// Tambah notifikasi yang hanya tampil untuk admin (laporan baru, banding,
  /// konten disembunyikan otomatis).
  void addForAdmins({
    required NotifType type,
    required String title,
    required String body,
    String? route,
    String? tag,
  }) {
    _items.add(
      AppNotification(
        id: 'a${_seq++}',
        type: type,
        category: NotifCategory.moderation,
        title: title,
        body: body,
        createdAt: DateTime.now(),
        route: route,
        tag: tag,
        adminOnly: true,
      ),
    );
    _store.notify();
  }

  final Map<String, bool> _prefs = {};

  @override
  Future<Map<String, bool>> loadPrefs() async => Map.of(_prefs);

  @override
  Future<void> savePrefs(Map<String, bool> prefs) async => _prefs.addAll(prefs);

  @override
  Future<void> markRead(String id) async {
    final i = _items.indexWhere((n) => n.id == id);
    if (i < 0 || _items[i].isRead) return;
    _items[i] = _items[i].copyWith(isRead: true);
    _store.notify();
  }

  @override
  Future<void> markAllRead() async {
    for (var i = 0; i < _items.length; i++) {
      if (_mine(_items[i])) {
        _items[i] = _items[i].copyWith(isRead: true);
      }
    }
    _store.notify();
  }

  @override
  Future<void> resolve(String id) async {
    final i = _items.indexWhere((n) => n.id == id);
    if (i < 0) return;
    _items[i] = _items[i].copyWith(isRead: true, clearActions: true);
    _store.notify();
  }

  List<AppNotification> _seed() {
    final now = DateTime.now();
    final out = <AppNotification>[];
    for (final d in kDummyNotifications) {
      final recipient = d.to == null ? null : _dir.byUsername(d.to)?.id;
      if (!d.adminOnly && recipient == null) continue;
      out.add(
        AppNotification(
          id: d.id,
          type: d.type,
          category: d.category,
          title: d.title,
          body: d.body,
          createdAt: now.subtract(d.ago),
          actorId: d.actor == null ? null : _dir.byUsername(d.actor)?.id,
          route: d.route,
          isRead: d.read,
          tag: d.tag,
          actions: d.actions,
          recipientId: recipient,
          adminOnly: d.adminOnly,
        ),
      );
    }
    return out;
  }
}
