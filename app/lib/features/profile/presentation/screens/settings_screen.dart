import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/glass_button.dart';
import '../../../../shared/widgets/glass_sheet.dart';
import '../../../../shared/widgets/glass_text_field.dart';
import '../../../auth/auth_routes.dart';
import '../../../auth/data/auth_repository.dart';
import '../../../auth/domain/user_profile.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../comments/data/fake_comment_repository.dart';
import '../../../comments/presentation/providers/comment_providers.dart';
import '../../../moderation/presentation/providers/report_providers.dart';
import '../../../moderation/presentation/screens/report_queue_screen.dart';
import '../../../timeline/data/fake_post_repository.dart';
import '../../../timeline/presentation/providers/feed_providers.dart';
import '../providers/profile_settings_providers.dart';
import '../../../../shared/widgets/app_ui.dart';
import 'blocked_users_screen.dart';
import 'chat_privacy_screen.dart';
import 'edit_profile_screen.dart';
import 'help_center_screen.dart';
import 'legal_menu_screen.dart';
import 'meetup_points_screen.dart';
import 'my_reports_screen.dart';
import 'quick_replies_screen.dart';

/// Versi tampilan (preview). Saat integrasi, ganti dengan package_info_plus.
const String kAppVersionLabel = '0.1.0 (preview)';

/// Pengaturan akun sesuai desain: Akun, Notifikasi, Transaksi, Privasi dan
/// keamanan, Tampilan, Bantuan, lalu tombol Keluar.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  void _push(BuildContext context, Widget screen) {
    Navigator.of(
      context,
    ).push<void>(MaterialPageRoute(builder: (_) => screen));
  }

  Future<void> _edit(BuildContext context) async {
    final saved = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const EditProfileScreen()));
    if (saved == true && context.mounted) {
      showSnack(context, 'Profil diperbarui');
    }
  }

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final ok = await showGlassConfirm(
      context,
      title: 'Keluar dari WTS?',
      message: 'Kamu perlu masuk lagi dengan email kampus.',
      confirmLabel: 'Keluar',
      destructive: true,
    );
    if (ok != true || !context.mounted) {
      return;
    }
    await ref.read(authControllerProvider.notifier).signOut();
    ref.invalidate(feedControllerProvider); // daftar Home tidak ikut ke sesi lain
    if (context.mounted) {
      context.go(AuthRoutes.login);
    }
  }

  Future<void> _deleteAccount(
    BuildContext context,
    WidgetRef ref,
    UserProfile user,
  ) async {
    final confirmed = await showGlassSheet<bool>(
      context: context,
      builder: (ctx) => _DeleteAccountSheet(username: user.username),
    );
    if (confirmed != true || !context.mounted) {
      return;
    }
    try {
      await ref.read(authControllerProvider.notifier).deleteAccount();
      // Repo palsu menyimpan data di memori; bersihkan seperti cascade di server.
      final posts = ref.read(postRepositoryProvider);
      if (posts is FakePostRepository) {
        posts.purgeCurrentUserData();
      }
      final comments = ref.read(commentRepositoryProvider);
      if (comments is FakeCommentRepository) {
        comments.purgeOwnComments();
      }
      ref.invalidate(feedControllerProvider);
      if (context.mounted) {
        context.go(AuthRoutes.login);
      }
    } on AuthException catch (e) {
      if (context.mounted) {
        showSnack(context, e.message);
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider.select((s) => s.user));
    final s = ref.watch(profileSettingsProvider);
    final c = ref.read(profileSettingsProvider.notifier);

    return ProfileScaffold(
      title: 'Pengaturan',
      body: user == null
          ? const Center(child: Text('Silakan masuk dulu'))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
              children: [
                const SectionLabel('Akun'),
                PCard(
                  children: [
                    PTile(
                      icon: Icons.mail_outline_rounded,
                      iconColor: PC.primary,
                      iconBg: const Color(0xFFEFF6FF),
                      title: user.email,
                      subtitle: 'Email kampus (tidak tampil ke pengguna lain)',
                    ),
                    if (user.isModerator)
                      PTile(
                        icon: Icons.shield_outlined,
                        iconColor: const Color(0xFF4F46E5),
                        iconBg: const Color(0xFFEFF2FF),
                        title: user.isAdmin ? 'Admin' : 'Moderator',
                        subtitle: 'Peran akunmu',
                      ),
                    PTile(
                      icon: Icons.person_outline_rounded,
                      iconColor: PC.primary,
                      iconBg: const Color(0xFFEFF6FF),
                      title: 'Ubah profil',
                      subtitle: 'Username, foto, jurusan, bio',
                      trailing: PTile.chevron,
                      onTap: () => _edit(context),
                    ),
                    const PTile(
                      icon: Icons.verified_user_outlined,
                      iconColor: Color(0xFF059669),
                      iconBg: Color(0xFFECFDF5),
                      title: 'Verifikasi mahasiswa',
                      trailing: StatusPill(
                        label: 'Terverifikasi',
                        fg: Color(0xFF047857),
                        bg: Color(0xFFECFDF5),
                        border: Color(0xFFBBF7D0),
                      ),
                    ),
                  ],
                ),
                if (user.isModerator) ...[
                  const SectionLabel('Moderasi'),
                  PCard(
                    children: [
                      PTile(
                        icon: Icons.flag_outlined,
                        iconColor: const Color(0xFFE11D48),
                        iconBg: const Color(0xFFFFECED),
                        title: 'Antrean laporan',
                        subtitle: 'Tinjau laporan konten dari pengguna',
                        trailing: const _PendingBadge(),
                        onTap: () => _push(context, const ReportQueueScreen()),
                      ),
                    ],
                  ),
                ],
                const SectionLabel('Notifikasi'),
                PCard(
                  children: [
                    PTile(
                      icon: Icons.chat_bubble_outline_rounded,
                      iconColor: PC.primary,
                      iconBg: const Color(0xFFEFF6FF),
                      title: 'Chat dan kesepakatan',
                      subtitle: 'Pesan baru, tawaran, persetujuan',
                      trailing: PSwitch(
                        value: s.notifChat,
                        onChanged: c.setNotifChat,
                      ),
                    ),
                    PTile(
                      icon: Icons.notifications_none_rounded,
                      iconColor: const Color(0xFFD97706),
                      iconBg: const Color(0xFFFFF7DD),
                      title: 'Pengingat jadwal COD',
                      subtitle: 'H-1 dan 1 jam sebelum bertemu',
                      trailing: PSwitch(
                        value: s.notifCod,
                        onChanged: c.setNotifCod,
                      ),
                    ),
                    PTile(
                      icon: Icons.groups_outlined,
                      iconColor: const Color(0xFF9333EA),
                      iconBg: const Color(0xFFF7EFFF),
                      title: 'Postingan dan komentar',
                      subtitle: 'Balasan dan suara untuk postinganmu',
                      trailing: PSwitch(
                        value: s.notifPosts,
                        onChanged: c.setNotifPosts,
                      ),
                    ),
                  ],
                ),
                const SectionLabel('Transaksi'),
                PCard(
                  children: [
                    PTile(
                      icon: Icons.bolt_rounded,
                      iconColor: const Color(0xFFF59E0B),
                      iconBg: const Color(0xFFFFF9DB),
                      title: 'Chat cepat',
                      subtitle: 'Kelola pesan sekali ketuk',
                      trailing: PTile.chevron,
                      onTap: () => _push(context, const QuickRepliesScreen()),
                    ),
                    PTile(
                      icon: Icons.location_on_outlined,
                      iconColor: const Color(0xFFE11D48),
                      iconBg: const Color(0xFFFFECED),
                      title: 'Titik temu favorit',
                      subtitle: s.meetupPoints.isEmpty
                          ? 'Belum ada titik temu'
                          : s.meetupPoints.first.name,
                      trailing: PTile.chevron,
                      onTap: () => _push(context, const MeetupPointsScreen()),
                    ),
                  ],
                ),
                const SectionLabel('Privasi dan keamanan'),
                PCard(
                  children: [
                    PTile(
                      icon: Icons.masks_outlined,
                      iconColor: const Color(0xFF475569),
                      iconBg: const Color(0xFFF1F5F9),
                      title: 'Posting anonim secara default',
                      subtitle: 'Namamu disembunyikan dari orang lain',
                      trailing: PSwitch(
                        value: s.anonymousByDefault,
                        onChanged: c.setAnonymousByDefault,
                      ),
                    ),
                    PTile(
                      icon: Icons.chat_bubble_outline_rounded,
                      iconColor: PC.primary,
                      iconBg: const Color(0xFFEFF6FF),
                      title: 'Siapa yang bisa chat kamu',
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            s.chatAudience.title,
                            style: pjs(13.5, color: PC.muted),
                          ),
                          const SizedBox(width: 2),
                          PTile.chevron,
                        ],
                      ),
                      onTap: () => _push(context, const ChatPrivacyScreen()),
                    ),
                    PTile(
                      icon: Icons.block_rounded,
                      iconColor: const Color(0xFFE11D48),
                      iconBg: const Color(0xFFFFECED),
                      title: 'Akun yang diblokir',
                      subtitle: 'Lihat dan buka blokir akun',
                      trailing: PTile.chevron,
                      onTap: () => _push(context, const BlockedUsersScreen()),
                    ),
                  ],
                ),
                const SectionLabel('Tampilan'),
                PCard(
                  children: [
                    PTile(
                      icon: Icons.wb_sunny_outlined,
                      iconColor: PC.primary,
                      iconBg: const Color(0xFFEFF6FF),
                      title: 'Mode gelap / terang',
                      trailing: PSwitch(
                        value: s.darkMode,
                        onChanged: c.setDarkMode,
                      ),
                    ),
                  ],
                ),
                const SectionLabel('Bantuan'),
                PCard(
                  children: [
                    PTile(
                      icon: Icons.help_outline_rounded,
                      iconColor: PC.primary,
                      iconBg: const Color(0xFFEFF6FF),
                      title: 'Pusat bantuan',
                      trailing: PTile.chevron,
                      onTap: () => _push(context, const HelpCenterScreen()),
                    ),
                    PTile(
                      icon: Icons.flag_outlined,
                      iconColor: const Color(0xFFE11D48),
                      iconBg: const Color(0xFFFFECED),
                      title: 'Laporan saya',
                      subtitle: 'Status laporan yang pernah kamu kirim',
                      trailing: PTile.chevron,
                      onTap: () => _push(context, const MyReportsScreen()),
                    ),
                    PTile(
                      icon: Icons.error_outline_rounded,
                      iconColor: const Color(0xFFD97706),
                      iconBg: const Color(0xFFFFF9DB),
                      title: 'Laporkan masalah',
                      trailing: PTile.chevron,
                      onTap: () => showSnack(
                        context,
                        'Form laporan masalah belum tersedia di versi preview',
                      ),
                    ),
                    PTile(
                      icon: Icons.visibility_outlined,
                      iconColor: const Color(0xFF4F46E5),
                      iconBg: const Color(0xFFEFF2FF),
                      title: 'Kebijakan dan ketentuan',
                      trailing: PTile.chevron,
                      onTap: () => _push(context, const LegalMenuScreen()),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                PillButton(
                  label: 'Keluar',
                  icon: Icons.logout_rounded,
                  color: PC.danger,
                  height: 56,
                  onTap: () => _signOut(context, ref),
                ),
                Center(
                  child: TextButton(
                    onPressed: () => _deleteAccount(context, ref, user),
                    child: Text(
                      'Hapus akun',
                      style: pjs(
                        13.5,
                        w: FontWeight.w700,
                        color: AppColors.error,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                Center(
                  child: Text(
                    'WTS · versi $kAppVersionLabel',
                    style: pjs(12.5, color: const Color(0xFF94A3B8)),
                  ),
                ),
              ],
            ),
    );
  }
}

/// Lembar konfirmasi hapus akun: pengguna harus mengetik username-nya.
class _DeleteAccountSheet extends StatefulWidget {
  const _DeleteAccountSheet({required this.username});

  final String username;

  @override
  State<_DeleteAccountSheet> createState() => _DeleteAccountSheetState();
}

class _DeleteAccountSheetState extends State<_DeleteAccountSheet> {
  final TextEditingController _typed = TextEditingController();

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  bool get _matches => _typed.text.trim().toLowerCase() == widget.username;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        16,
        24,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Hapus akun?',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Profil, postingan, komentar, dan chat-mu akan dihapus dan tidak bisa '
              'dikembalikan. Kamu masih bisa mendaftar lagi dengan email yang sama, '
              'tetapi sebagai akun baru.',
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
            ),
            const SizedBox(height: 16),
            GlassTextField(
              controller: _typed,
              label: 'Ketik @${widget.username} untuk konfirmasi',
              hintText: widget.username,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),
            GlassButton(
              label: 'Hapus akun permanen',
              variant: GlassButtonVariant.danger,
              onPressed: _matches
                  ? () => Navigator.of(context).pop(true)
                  : null,
            ),
            const SizedBox(height: 8),
            Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Batal'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Jumlah laporan menunggu di samping menu Antrean laporan.
class _PendingBadge extends ConsumerWidget {
  const _PendingBadge();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = ref.watch(pendingReportCountProvider).asData?.value;
    if (n == null || n == 0) {
      return PTile.chevron;
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: AppColors.error,
            borderRadius: BorderRadius.circular(100),
          ),
          child: Text(
            '$n',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ),
        PTile.chevron,
      ],
    );
  }
}
