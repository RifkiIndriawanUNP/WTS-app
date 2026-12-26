import 'block_repository.dart';

/// Blokir palsu di memori (preview dan tes).
class FakeBlockRepository implements BlockRepository {
  FakeBlockRepository({List<BlockedUser> initial = const []})
    : _items = [...initial];

  final List<BlockedUser> _items;

  @override
  Future<List<BlockedUser>> fetchBlocked() async => List.unmodifiable(_items);

  @override
  Future<void> block(String username) async {
    if (_items.any((b) => b.username == username)) {
      return;
    }
    _items.insert(
      0,
      BlockedUser(username: username, blockedAt: DateTime.now()),
    );
  }

  @override
  Future<void> unblock(String username) async {
    _items.removeWhere((b) => b.username == username);
  }
}
