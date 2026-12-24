import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/widgets/app_ui.dart';
import '../../../../shared/widgets/avatar_style.dart';
import '../../../../shared/widgets/user_avatar.dart';
import '../../data/block_repository.dart';
import '../providers/profile_providers.dart';

/// "Akun yang diblokir": daftar akun yang kublokir, dengan tombol Buka blokir.
class BlockedUsersScreen extends ConsumerStatefulWidget {
  const BlockedUsersScreen({super.key});

  @override
  ConsumerState<BlockedUsersScreen> createState() => _BlockedUsersScreenState();
}

class _BlockedUsersScreenState extends ConsumerState<BlockedUsersScreen> {
  final Set<String> _busy = {};

  Future<void> _unblock(BlockedUser user) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Buka blokir @${user.username}?'),
        content: const Text(
          'Kalian bisa saling melihat postingan dan chat lagi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Buka blokir'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) {
      return;
    }
    setState(() => _busy.add(user.username));
    try {
      await ref.read(blockRepositoryProvider).unblock(user.username);
      ref.invalidate(blockedUsersProvider);
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text('Blokir @${user.username} dibuka')),
          );
      }
    } on BlockException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) {
        setState(() => _busy.remove(user.username));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(blockedUsersProvider);
    return ProfileScaffold(
      title: 'Akun yang diblokir',
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  e is BlockException ? e.message : 'Gagal memuat daftar.',
                  textAlign: TextAlign.center,
                  style: pjs(14.5, color: PC.muted),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => ref.invalidate(blockedUsersProvider),
                  child: const Text('Coba lagi'),
                ),
              ],
            ),
          ),
        ),
        data: (items) {
          if (items.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  'Kamu belum memblokir siapa pun.\n'
                  'Blokir akun dari tombol di profilnya.',
                  textAlign: TextAlign.center,
                  style: pjs(14.5, color: PC.muted, height: 1.45),
                ),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 16),
                child: Text(
                  'Akun yang kamu blokir tidak bisa melihat atau menghubungimu, '
                  'dan sebaliknya.',
                  style: pjs(14.5, color: PC.muted, height: 1.45),
                ),
              ),
              PCard(
                radius: 24,
                children: [
                  for (final u in items)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                      child: Row(
                        children: [
                          UserAvatar(
                            initials: AvatarStyle.initialsOf(u.username),
                            imagePath: u.avatarPath,
                            size: 44,
                            glass: false,
                            color: AvatarStyle.colorFor(u.username),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              '@${u.username}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: pjs(15, w: FontWeight.w700),
                            ),
                          ),
                          OutlinedButton(
                            onPressed: _busy.contains(u.username)
                                ? null
                                : () => _unblock(u),
                            child: const Text('Buka blokir'),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
