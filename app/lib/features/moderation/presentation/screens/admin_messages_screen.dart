import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:wts/core/l10n/tr_text.dart';
import 'package:wts/core/supabase/failure.dart';
import 'package:wts/core/theme/dark_palette.dart';

import '../../../../core/theme/home_ui.dart' show openAuthorProfile;
import '../../../../shared/widgets/app_ui.dart';
import '../../../../shared/widgets/glass_sheet.dart';
import '../../../chat/presentation/chat_ui.dart' show dayShort, dotClock;
import '../../../chat/presentation/open_dm.dart';
import '../../data/admin_message_repository.dart';
import '../providers/admin_message_providers.dart';

/// Daftar pesan "Hubungi admin" (khusus admin; dijaga juga oleh RLS).
class AdminMessagesScreen extends ConsumerWidget {
  const AdminMessagesScreen({super.key});

  Future<void> _reload(WidgetRef ref) async {
    ref.invalidate(pendingAdminMessageCountProvider);
    ref.invalidate(adminMessagesProvider);
    try {
      await ref.read(adminMessagesProvider.future);
    } catch (_) {
      // Galat sudah ditampilkan oleh layar.
    }
  }

  Future<void> _open(
    BuildContext context,
    WidgetRef ref,
    AdminMessage m,
  ) async {
    final choice = await showGlassSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(m.topic, style: pjs(18, w: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(
                '@${m.username} · ${dayShort(m.createdAt)} · ${dotClock(m.createdAt)}',
                style: pjs(12.5, color: PC.muted.textTone),
              ),
              const SizedBox(height: 14),
              SelectableText(m.body, style: pjs(14.5, height: 1.45)),
              if (m.deviceInfo != null) ...[
                const SizedBox(height: 10),
                Text(
                  m.deviceInfo!,
                  style: pjs(12, color: PC.muted.textTone),
                ),
              ],
              const SizedBox(height: 18),
              PCard(
                radius: 16,
                children: [
                  _action(ctx, 'profile', Icons.person_outline_rounded,
                      'Lihat profil'),
                  _action(ctx, 'chat', Icons.chat_bubble_outline_rounded,
                      'Balas lewat chat'),
                  _action(
                    ctx,
                    'toggle',
                    m.isHandled
                        ? Icons.replay_rounded
                        : Icons.check_circle_outline_rounded,
                    m.isHandled ? 'Buka lagi' : 'Tandai selesai',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (choice == null || !context.mounted) return;
    switch (choice) {
      case 'profile':
        openAuthorProfile(context, m.username);
      case 'chat':
        await openDirectMessage(context, m.username);
      case 'toggle':
        try {
          await ref
              .read(adminMessageRepositoryProvider)
              .setHandled(m.id, !m.isHandled);
          await _reload(ref);
        } on Failure catch (e) {
          if (context.mounted) showSnack(context, e.message);
        }
    }
  }

  Widget _action(BuildContext ctx, String value, IconData icon, String label) =>
      PTile(
        icon: icon,
        iconColor: const Color(0xFF2563EB).textTone,
        iconBg: const Color(0xFFE0EBFF).surfaceTone,
        title: label,
        onTap: () => Navigator.of(ctx).pop(value),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(adminMessagesProvider);
    return ProfileScaffold(
      title: 'Pesan hubungi admin',
      backgroundColor: Colors.white.surfaceTone,
      body: RefreshIndicator(
        onRefresh: () => _reload(ref),
        child: async.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ListView(
            children: [
              ProfileNotice(
                icon: Icons.cloud_off_rounded,
                title: 'Gagal memuat',
                message: e is Failure ? e.message : 'Coba lagi nanti.',
                actionLabel: 'Coba lagi',
                onAction: () => _reload(ref),
              ),
            ],
          ),
          data: (items) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              if (items.isEmpty)
                const ProfileNotice(
                  icon: Icons.mark_email_read_outlined,
                  title: 'Belum ada pesan',
                  message: 'Pesan dari "Hubungi admin" akan tampil di sini.',
                )
              else
                PCard(
                  radius: 24,
                  children: [
                    for (final m in items)
                      PTile(
                        icon: m.isHandled
                            ? Icons.check_rounded
                            : Icons.mail_outline_rounded,
                        iconColor: (m.isHandled
                                ? const Color(0xFF64748B)
                                : const Color(0xFF9333EA))
                            .textTone,
                        iconBg: (m.isHandled
                                ? const Color(0xFFE9EEF6)
                                : const Color(0xFFF3E8FF))
                            .surfaceTone,
                        title: '${m.topic} · @${m.username}',
                        subtitle:
                            '${m.body.replaceAll('\n', ' ').characters.take(60)}'
                            '${m.body.characters.length > 60 ? '…' : ''}\n'
                            '${dayShort(m.createdAt)} · ${dotClock(m.createdAt)}'
                            '${m.isHandled ? ' · Selesai' : ''}',
                        trailing: PTile.chevron,
                        onTap: () => _open(context, ref, m),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
