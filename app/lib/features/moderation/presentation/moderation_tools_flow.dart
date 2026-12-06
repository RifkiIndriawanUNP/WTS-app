import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/widgets/app_ui.dart';
import '../../auth/domain/user_profile.dart';
import '../../auth/presentation/providers/auth_providers.dart';
import '../data/admin_tools_repository.dart';
import '../data/report_repository.dart';
import '../domain/moderation_action.dart';
import '../domain/report.dart';
import 'providers/report_providers.dart';
import 'widgets/moderation_action_sheet.dart';

/// Alat moderator/admin dari menu titik tiga. Satu alur untuk postingan dan
/// komentar: pilih tindakan -> isi alasan -> kirim ke [AdminToolsRepository].
enum ModTool { takedown, delete, warn, mute, sanction, reveal }

/// Menjalankan [tool] pada konten [target]/[targetId]. Mengembalikan true bila
/// konten ikut disembunyikan/dihapus (UI perlu membuangnya dari daftar).
/// Galat ditampilkan sebagai snackbar; tidak melempar.
Future<bool> runContentModeration(
  BuildContext context,
  WidgetRef ref, {
  required ReportTarget target,
  required String targetId,
  required ModTool tool,
}) async {
  final repo = ref.read(adminToolsRepositoryProvider);
  try {
    if (tool == ModTool.reveal) {
      final name = await repo.revealAuthor(target: target, targetId: targetId);
      if (context.mounted) {
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Identitas penulis'),
            content: Text('@$name\n\nPembukaan identitas ini tercatat di audit.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Tutup'),
              ),
            ],
          ),
        );
      }
      return false;
    }

    final ModerationAction? action;
    switch (tool) {
      case ModTool.takedown:
        action = ModerationAction.hide;
      case ModTool.delete:
        action = ModerationAction.delete;
      case ModTool.warn:
        action = ModerationAction.warn;
      case ModTool.mute:
        action = await showModerationChooser(
          context,
          title: 'Bisukan penulis',
          actions: const [
            ModerationAction.mute1,
            ModerationAction.mute3,
            ModerationAction.mute7,
          ],
        );
      case ModTool.sanction:
        action = await showModerationChooser(
          context,
          title: 'Suspend / blokir penulis',
          actions: const [
            ModerationAction.suspend3,
            ModerationAction.suspend7,
            ModerationAction.suspend30,
            ModerationAction.ban,
          ],
        );
      case ModTool.reveal:
        action = null;
    }
    if (action == null || !context.mounted) {
      return false;
    }
    final reason = await showModerationActionSheet(context, action);
    if (reason == null || !context.mounted) {
      return false;
    }
    final hidden = await repo.actOnContent(
      target: target,
      targetId: targetId,
      action: action,
      reason: reason,
    );
    if (context.mounted) {
      showSnack(context, 'Tindakan "${action.label}" dilakukan');
    }
    return hidden;
  } on ReportException catch (e) {
    if (context.mounted) {
      showSnack(context, e.message);
    }
    return false;
  }
}

/// Pilih satu tindakan dari daftar (mis. lama bisu / jenis sanksi).
Future<ModerationAction?> showModerationChooser(
  BuildContext context, {
  required String title,
  required List<ModerationAction> actions,
}) {
  return showModalBottomSheet<ModerationAction>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.white,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(title, style: pjs(18, w: FontWeight.w800)),
            const SizedBox(height: 10),
            PCard(
              radius: 16,
              children: [
                for (final a in actions)
                  InkWell(
                    onTap: () => Navigator.of(ctx).pop(a),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            a.label,
                            style: pjs(
                              15,
                              w: FontWeight.w700,
                              color: a.destructive ? PC.danger : PC.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            a.description,
                            style: pjs(12.5, color: PC.muted),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

/// Peran pengguna saat ini (untuk menampilkan menu khusus staf).
({bool moderator, bool admin}) moderatorRoleOf(WidgetRef ref) {
  final user = ref.read(authControllerProvider).user;
  return (moderator: user?.isModerator ?? false, admin: user?.isAdmin ?? false);
}

/// Alat moderasi pada akun (dari profil orang lain): status saat ini,
/// peringatan, bisu, suspend/blokir, dan mencabut sanksi (admin).
Future<void> showUserModerationTools(
  BuildContext context,
  WidgetRef ref, {
  required String username,
}) async {
  final repo = ref.read(adminToolsRepositoryProvider);
  final role = moderatorRoleOf(ref);
  final UserModerationInfo info;
  try {
    info = await repo.userInfo(username);
  } on ReportException catch (e) {
    if (context.mounted) {
      showSnack(context, e.message);
    }
    return;
  }
  if (!context.mounted) {
    return;
  }
  final isStaff = info.role != UserRole.user;
  final statusText = switch (info.status) {
    AccountStatus.banned => 'Diblokir',
    AccountStatus.suspended => 'Ditangguhkan',
    AccountStatus.active => info.isMuted ? 'Dibisukan' : 'Aktif',
  };

  final choice = await showModalBottomSheet<String>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.white,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text('@${info.username}', style: pjs(18, w: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(
              'Status: $statusText - ${info.violations} pelanggaran tercatat',
              style: pjs(13, color: PC.muted),
            ),
            const SizedBox(height: 12),
            if (isStaff)
              InfoBanner.text('Akun staf tidak bisa ditindak dari sini.')
            else
              PCard(
                radius: 16,
                children: [
                  _ToolRow(
                    label: 'Beri peringatan',
                    onTap: () => Navigator.of(ctx).pop('warn'),
                  ),
                  _ToolRow(
                    label: 'Bisukan',
                    onTap: () => Navigator.of(ctx).pop('mute'),
                  ),
                  if (role.admin)
                    _ToolRow(
                      label: 'Suspend / blokir',
                      danger: true,
                      onTap: () => Navigator.of(ctx).pop('sanction'),
                    ),
                  if (role.admin && (info.isRestricted || info.isMuted))
                    _ToolRow(
                      label: 'Cabut sanksi (pulihkan akun)',
                      onTap: () => Navigator.of(ctx).pop('restore'),
                    ),
                ],
              ),
          ],
        ),
      ),
    ),
  );
  if (choice == null || !context.mounted) {
    return;
  }
  try {
    if (choice == 'restore') {
      await repo.restoreUser(username: username);
      if (context.mounted) {
        showSnack(context, 'Sanksi @$username dicabut');
      }
      return;
    }
    final ModerationAction? action = switch (choice) {
      'warn' => ModerationAction.warn,
      'mute' => await showModerationChooser(
        context,
        title: 'Bisukan @$username',
        actions: const [
          ModerationAction.mute1,
          ModerationAction.mute3,
          ModerationAction.mute7,
        ],
      ),
      'sanction' => await showModerationChooser(
        context,
        title: 'Suspend / blokir @$username',
        actions: const [
          ModerationAction.suspend3,
          ModerationAction.suspend7,
          ModerationAction.suspend30,
          ModerationAction.ban,
        ],
      ),
      _ => null,
    };
    if (action == null || !context.mounted) {
      return;
    }
    final reason = await showModerationActionSheet(context, action);
    if (reason == null || !context.mounted) {
      return;
    }
    await repo.actOnUser(username: username, action: action, reason: reason);
    if (context.mounted) {
      showSnack(context, 'Tindakan "${action.label}" dilakukan');
    }
  } on ReportException catch (e) {
    if (context.mounted) {
      showSnack(context, e.message);
    }
  }
}

/// Alat staf pada satu konten di Market/Chat (barang atau pesan): takedown,
/// peringatan, bisukan, suspend/blokir pemilik, dan alat akun lengkap.
/// Hanya dipanggil untuk moderator/admin; mengembalikan true bila konten
/// ikut diturunkan (UI menutup halamannya).
Future<bool> showContentModerationTools(
  BuildContext context,
  WidgetRef ref, {
  required ReportTarget target,
  required String targetId,
  required String authorUsername,
  required String contentLabel,
}) async {
  final role = moderatorRoleOf(ref);
  if (!role.moderator) {
    return false;
  }
  final choice = await showModalBottomSheet<ModTool?>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.white,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text('Moderasi $contentLabel', style: pjs(18, w: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(
              'Pemilik: @$authorUsername',
              style: pjs(13, color: PC.muted),
            ),
            const SizedBox(height: 12),
            PCard(
              radius: 16,
              children: [
                _ToolRow(
                  label: 'Takedown $contentLabel',
                  danger: true,
                  onTap: () => Navigator.of(ctx).pop(ModTool.takedown),
                ),
                _ToolRow(
                  label: 'Beri peringatan',
                  onTap: () => Navigator.of(ctx).pop(ModTool.warn),
                ),
                _ToolRow(
                  label: 'Bisukan pemilik',
                  onTap: () => Navigator.of(ctx).pop(ModTool.mute),
                ),
                if (role.admin)
                  _ToolRow(
                    label: 'Suspend / blokir pemilik',
                    danger: true,
                    onTap: () => Navigator.of(ctx).pop(ModTool.sanction),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  if (choice == null || !context.mounted) {
    return false;
  }
  return runContentModeration(
    context,
    ref,
    target: target,
    targetId: targetId,
    tool: choice,
  );
}

class _ToolRow extends StatelessWidget {
  const _ToolRow({required this.label, required this.onTap, this.danger = false});

  final String label;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: pjs(
                  15,
                  w: FontWeight.w700,
                  color: danger ? PC.danger : PC.ink,
                ),
              ),
            ),
            PTile.chevron,
          ],
        ),
      ),
    );
  }
}
