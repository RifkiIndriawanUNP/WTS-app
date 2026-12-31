import 'package:wts/core/theme/dark_palette.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/widgets/app_ui.dart';
import '../../../../shared/widgets/avatar_style.dart';
import '../../../../shared/widgets/glass_sheet.dart';
import '../../../../shared/widgets/user_avatar.dart';
import '../../../../shared/widgets/wts_dialog.dart';
import '../../data/block_repository.dart';
import '../providers/profile_providers.dart';

import 'package:wts/shared/widgets/common_widgets.dart' show EmptyMascots;
import 'package:wts/core/l10n/tr_text.dart';

/// Pengguna diblokir: daftar akun yang kamu blokir (dari server), bisa dibuka
/// blokirnya.
class BlockedUsersScreen extends ConsumerStatefulWidget {
  const BlockedUsersScreen({super.key});

  @override
  ConsumerState<BlockedUsersScreen> createState() => _BlockedUsersScreenState();
}

class _BlockedUsersScreenState extends ConsumerState<BlockedUsersScreen> {
  final Set<String> _busy = {};

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(glassSnackBar(message));
  }

  Future<void> _unblock(BlockedUser user) async {
    final ok = await showGlassDialog<bool>(
      context: context,
      builder: (ctx) => WtsDialog(
        icon: Icons.lock_open_rounded,
        title: 'Buka blokir @${user.username}?',
        message: 'Kalian bisa saling melihat postingan dan chat lagi.',
        actions: [
          WtsDialogButton(
            label: 'Batal',
            style: WtsDialogButtonStyle.outlinePrimary,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          WtsDialogButton(
            label: 'Buka blokir',
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy.add(user.username));
    try {
      await ref.read(blockRepositoryProvider).unblock(user.username);
      ref.invalidate(blockedUsersProvider);
      if (mounted) _snack('Blokir @${user.username} dibuka');
    } on BlockException catch (e) {
      if (mounted) _snack(e.message);
    } finally {
      if (mounted) setState(() => _busy.remove(user.username));
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(blockedUsersProvider);
    return ProfileScaffold(
      title: 'Pengguna diblokir',
      backgroundColor: Colors.white.surfaceTone,
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ListView(
          children: [
            ProfileNotice(
              icon: Icons.wifi_off_rounded,
              title: 'Gagal memuat daftar',
              message: 'Periksa koneksimu, lalu coba lagi.',
              actionLabel: 'Coba lagi',
              onAction: () => ref.invalidate(blockedUsersProvider),
            ),
          ],
        ),
        data: (blocked) => blocked.isEmpty
            ? ListView(
                children: const [
                  ProfileNotice(
                    icon: Icons.block_rounded,
                    mascot: EmptyMascots.noBlocked,
                    title: 'Belum ada pengguna diblokir',
                    message:
                        'Akun yang kamu blokir tidak bisa mengirim chat dan '
                        'komentarnya tidak tampil di postinganmu.',
                  ),
                ],
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  PCard(
                    radius: 28,
                    borderColor: Color(0xFFDDE3F3).lineTone,
                    children: [
                      for (final u in blocked)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              UserAvatar(
                                initials: AvatarStyle.initialsOf(u.username),
                                imagePath: u.avatarPath,
                                size: 40,
                                color: AvatarStyle.colorFor(u.username),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  '@${u.username}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: pjs(15.5, w: FontWeight.w700),
                                ),
                              ),
                              OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: PC.primary.textTone,
                                  side: BorderSide(color: PC.primary.lineTone),
                                  shape: const StadiumBorder(),
                                ),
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
              ),
      ),
    );
  }
}
