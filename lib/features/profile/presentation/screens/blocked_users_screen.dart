import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/widgets/app_ui.dart';
import '../providers/profile_settings_providers.dart';
import 'package:wts/dummy/dummy_directory.dart';
import 'package:wts/features/chat/presentation/dm_providers.dart';
import 'package:wts/shared/widgets/common_widgets.dart' show EmptyMascots;
import 'package:wts/core/l10n/tr_text.dart';

/// Pengguna diblokir: daftar akun yang kamu blokir, bisa dibuka blokirnya.
class BlockedUsersScreen extends ConsumerWidget {
  const BlockedUsersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final blocked = ref.watch(
      profileSettingsProvider.select((s) => s.blockedUsers),
    );
    return ProfileScaffold(
      title: 'Pengguna diblokir',
      backgroundColor: Colors.white,
      body: blocked.isEmpty
          ? ListView(children: const [ProfileNotice(
              icon: Icons.block_rounded,
              mascot: EmptyMascots.noBlocked,
              title: 'Belum ada pengguna diblokir',
              message:
                  'Akun yang kamu blokir tidak bisa mengirim chat dan '
                  'komentarnya tidak tampil di postinganmu.',
            )])
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                PCard(
                  radius: 28,
                  borderColor: const Color(0xFFDDE3F3),
                  children: [
                    for (final u in blocked)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '@$u',
                                style: pjs(15.5, w: FontWeight.w700),
                              ),
                            ),
                            OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: PC.primary,
                                side: const BorderSide(color: PC.primary),
                                shape: const StadiumBorder(),
                              ),
                              onPressed: () {
                                ref
                                    .read(profileSettingsProvider.notifier)
                                    .unblockUser(u);
                                final id = DummyDirectory.instance
                                    .byUsername(u)
                                    ?.id;
                                if (id != null) {
                                  ref
                                      .read(dmRepositoryProvider)
                                      .unblockUser(id);
                                }
                              },
                              child: const Text('Buka blokir'),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
    );
  }
}
