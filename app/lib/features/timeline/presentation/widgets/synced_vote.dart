import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/post.dart';
import '../../data/post_repository.dart';
import '../providers/feed_providers.dart';
import 'post_card.dart';

/// Vote untuk daftar di luar Home: menyimpan suara sendiri dan menyinkronkan
/// lewat [feedControllerProvider].
class SyncedVote extends ConsumerStatefulWidget {
  const SyncedVote(this.post, {super.key, this.compact = false});

  final Post post;

  /// true = ikon dan angka lebih kecil, untuk daftar ringkas.
  final bool compact;

  @override
  ConsumerState<SyncedVote> createState() => _SyncedVoteState();
}

class _SyncedVoteState extends ConsumerState<SyncedVote> {
  late Post _post = widget.post;

  @override
  void didUpdateWidget(SyncedVote old) {
    super.didUpdateWidget(old);
    if (old.post != widget.post) _post = widget.post;
  }

  void _snack(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  Future<void> _vote(int direction) async {
    final before = _post;
    if (before.isMine) {
      _snack('Kamu tidak bisa memberi suara pada postinganmu sendiri');
      return;
    }
    setState(
      () => _post = before.withVote(before.myVote == direction ? 0 : direction),
    );
    try {
      final server = await ref
          .read(feedControllerProvider.notifier)
          .toggleVote(before, direction);
      if (mounted) setState(() => _post = server);
    } on PostException catch (e) {
      if (mounted) {
        setState(() => _post = before);
        _snack(e.message);
      }
    }
  }

  @override
  Widget build(BuildContext context) => VotePill(
    score: _post.score,
    myVote: _post.myVote,
    onVote: _vote,
    plain: !widget.compact,
    decorated: false,
  );
}
