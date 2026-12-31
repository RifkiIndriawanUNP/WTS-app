import 'package:wts/core/theme/dark_palette.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/glass_sheet.dart';
import '../../../auth/auth_routes.dart';
import '../../../auth/data/auth_repository.dart';
import '../../../auth/domain/user_profile.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../moderation/presentation/providers/report_providers.dart';
import '../../../moderation/presentation/screens/report_queue_screen.dart';
import '../../../moderation/presentation/providers/admin_message_providers.dart';
import '../../../moderation/presentation/screens/admin_messages_screen.dart';
import '../../../timeline/presentation/providers/feed_providers.dart';
import '../providers/profile_settings_providers.dart';
import '../../../../shared/widgets/app_ui.dart';
import 'blocked_users_screen.dart';
import 'chat_privacy_screen.dart';
import 'contact_admin_screen.dart';
import 'edit_profile_screen.dart';
import 'help_center_screen.dart';
import 'legal_menu_screen.dart';
import 'meetup_points_screen.dart';
import 'privacy_policy_screen.dart';
import 'my_reports_screen.dart';
import 'quick_replies_screen.dart';
import '../../../../shared/widgets/wts_dialog.dart';
import 'package:wts/core/l10n/tr_text.dart';

/// Versi aplikasi yang ditampilkan di Pengaturan.
const String kAppVersionLabel = '1.0';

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
    final confirmed = await showGlassDialog<bool>(
      context: context,
      builder: (ctx) => const _DeleteAccountDialog(),
    );
    if (confirmed != true || !context.mounted) {
      return;
    }
    try {
      await ref.read(authControllerProvider.notifier).deleteAccount();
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
    const border = Color(0xFFDDE3F3);

    return ProfileScaffold(
      title: 'Pengaturan',
      backgroundColor: Colors.white.surfaceTone,
      body: user == null
          ? const Center(child: Text('Silakan masuk dulu'))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
              children: [
                const SectionLabel('Akun'),
                PCard(
                  radius: 28,
                  borderColor: border,
                  children: [
                    if (user.isModerator)
                      PTile(
                        icon: Icons.shield_outlined,
                        iconColor: Color(0xFF4F46E5).textTone,
                        iconBg: Color(0xFFEEF0FF).surfaceTone,
                        title: user.isAdmin ? 'Admin' : 'Moderator',
                        subtitle: 'Peran akunmu',
                      ),
                    PTile(
                      icon: Icons.person_outline_rounded,
                      iconColor: Color(0xFF2563EB).textTone,
                      iconBg: Color(0xFFE0EBFF).surfaceTone,
                      title: 'Edit profil',
                      subtitle: 'Nama, foto, username, bio',
                      trailing: PTile.chevron,
                      onTap: () => _edit(context),
                    ),
                    PTile(
                      icon: Icons.block_rounded,
                      iconColor: Color(0xFF7C3AED).textTone,
                      iconBg: Color(0xFFF0E7FF).surfaceTone,
                      title: 'Pengguna diblokir',
                      subtitle: 'Kelola akun yang kamu blokir',
                      trailing: PTile.chevron,
                      onTap: () => _push(context, const BlockedUsersScreen()),
                    ),
                  ],
                ),
                if (user.isModerator) ...[
                  const SectionLabel('Moderasi'),
                  PCard(
                    radius: 28,
                    borderColor: border,
                    children: [
                      PTile(
                        icon: Icons.flag_outlined,
                        iconColor: Color(0xFFE11D48).textTone,
                        iconBg: Color(0xFFFFECED).surfaceTone,
                        title: 'Antrean laporan',
                        subtitle: 'Tinjau laporan konten dari pengguna',
                        trailing: const _PendingBadge(),
                        onTap: () => _push(context, const ReportQueueScreen()),
                      ),
                      if (user.isAdmin)
                        PTile(
                          icon: Icons.mail_outline_rounded,
                          iconColor: Color(0xFF9333EA).textTone,
                          iconBg: Color(0xFFF3E8FF).surfaceTone,
                          title: 'Pesan hubungi admin',
                          subtitle: 'Pesan yang dikirim pengguna',
                          trailing: const _AdminMessageBadge(),
                          onTap: () =>
                              _push(context, const AdminMessagesScreen()),
                        ),
                    ],
                  ),
                ],
                const SectionLabel('Notifikasi'),
                PCard(
                  radius: 28,
                  borderColor: border,
                  children: [
                    PTile(
                      icon: Icons.chat_bubble_outline_rounded,
                      iconColor: Color(0xFF0D9488).textTone,
                      iconBg: Color(0xFFD7F5F0).surfaceTone,
                      title: 'Chat dan kesepakatan',
                      subtitle: 'Pesan baru, tawaran, persetujuan',
                      trailing: PSwitch(
                        value: s.notifChat,
                        onChanged: c.setNotifChat,
                      ),
                    ),
                    PTile(
                      icon: Icons.notifications_none_rounded,
                      iconColor: Color(0xFFD97706).textTone,
                      iconBg: Color(0xFFFFF4C9).surfaceTone,
                      title: 'Pengingat jadwal COD',
                      subtitle: 'H-1 dan 1 jam sebelum bertemu',
                      trailing: PSwitch(
                        value: s.notifCod,
                        onChanged: c.setNotifCod,
                      ),
                    ),
                    PTile(
                      icon: Icons.person_outline_rounded,
                      iconColor: Color(0xFFDB2777).textTone,
                      iconBg: Color(0xFFFCE7F3).surfaceTone,
                      title: 'Postingan dan komentar',
                      subtitle: 'Balasan dan suara untuk postinganmu',
                      trailing: PSwitch(
                        value: s.notifPosts,
                        onChanged: c.setNotifPosts,
                      ),
                    ),
                  ],
                ),
                const SectionLabel('Transaksi COD'),
                PCard(
                  radius: 28,
                  borderColor: border,
                  children: [
                    PTile(
                      icon: Icons.bolt_rounded,
                      iconColor: Color(0xFFEA580C).textTone,
                      iconBg: Color(0xFFFFEDD5).surfaceTone,
                      title: 'Chat cepat',
                      subtitle: 'Kelola pesan sekali ketuk',
                      trailing: PTile.chevron,
                      onTap: () => _push(context, const QuickRepliesScreen()),
                    ),
                    PTile(
                      icon: Icons.location_on_outlined,
                      iconColor: Color(0xFFE11D48).textTone,
                      iconBg: Color(0xFFFFE4E6).surfaceTone,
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
                  radius: 28,
                  borderColor: border,
                  children: [
                    PTile(
                      icon: Icons.visibility_off_outlined,
                      iconColor: Color(0xFF475569).textTone,
                      iconBg: Color(0xFFE9EEF6).surfaceTone,
                      title: 'Posting anonim secara default',
                      subtitle: 'Namamu disembunyikan dari orang lain',
                      trailing: PSwitch(
                        value: s.anonymousByDefault,
                        onChanged: c.setAnonymousByDefault,
                      ),
                    ),
                    PTile(
                      icon: Icons.chat_bubble_outline_rounded,
                      iconColor: Color(0xFF0891B2).textTone,
                      iconBg: Color(0xFFCFFAFE).surfaceTone,
                      title: 'Siapa yang bisa chat kamu',
                      subtitle: s.chatAudience.title,
                      trailing: PTile.chevron,
                      onTap: () => _push(context, const ChatPrivacyScreen()),
                    ),
                  ],
                ),
                const SectionLabel('Tampilan dan bahasa'),
                PCard(
                  radius: 28,
                  borderColor: border,
                  children: [
                    PTile(
                      icon: Icons.language_rounded,
                      iconColor: Color(0xFF059669).textTone,
                      iconBg: Color(0xFFDFFBED).surfaceTone,
                      title: 'Bahasa',
                      trailing: _MiniSegmented(
                        labels: [for (final l in AppLanguage.values) l.label],
                        index: s.language.index,
                        onChanged: (i) => c.setLanguage(AppLanguage.values[i]),
                      ),
                    ),
                    PTile(
                      icon: Icons.wb_sunny_outlined,
                      iconColor: Color(0xFF4F46E5).textTone,
                      iconBg: Color(0xFFEEF0FF).surfaceTone,
                      title: 'Tema',
                      trailing: _MiniSegmented(
                        labels: [for (final t in ThemePref.values) t.label],
                        index: s.themePref.index,
                        small: true,
                        onChanged: (i) => c.setThemePref(ThemePref.values[i]),
                      ),
                    ),
                  ],
                ),
                const SectionLabel('Bantuan'),
                PCard(
                  radius: 28,
                  borderColor: border,
                  children: [
                    PTile(
                      icon: Icons.help_outline_rounded,
                      iconColor: Color(0xFF0284C7).textTone,
                      iconBg: Color(0xFFE0F2FE).surfaceTone,
                      title: 'Pusat bantuan',
                      subtitle: 'Jawaban cepat dan panduan',
                      trailing: PTile.chevron,
                      onTap: () => _push(context, const HelpCenterScreen()),
                    ),
                    PTile(
                      icon: Icons.headset_mic_outlined,
                      iconColor: Color(0xFF9333EA).textTone,
                      iconBg: Color(0xFFF3E8FF).surfaceTone,
                      title: 'Hubungi admin',
                      subtitle: 'Balasan dalam 1 hari kerja',
                      trailing: PTile.chevron,
                      onTap: () => _push(context, const ContactAdminScreen()),
                    ),
                    PTile(
                      icon: Icons.flag_outlined,
                      iconColor: Color(0xFFE11D48).textTone,
                      iconBg: Color(0xFFFFE4E6).surfaceTone,
                      title: 'Laporan saya',
                      subtitle: 'Status laporan yang pernah kamu kirim',
                      trailing: PTile.chevron,
                      onTap: () => _push(context, const MyReportsScreen()),
                    ),
                    PTile(
                      icon: Icons.description_outlined,
                      iconColor: Color(0xFFB45309).textTone,
                      iconBg: Color(0xFFFEF3C7).surfaceTone,
                      title: 'Syarat dan ketentuan',
                      trailing: PTile.chevron,
                      onTap: () => _push(context, const LegalMenuScreen()),
                    ),
                    PTile(
                      icon: Icons.shield_outlined,
                      iconColor: Color(0xFF16A34A).textTone,
                      iconBg: Color(0xFFDCFCE7).surfaceTone,
                      title: 'Kebijakan privasi',
                      trailing: PTile.chevron,
                      onTap: () => _push(context, const PrivacyPolicyScreen()),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                PillButton(
                  label: 'Keluar',
                  icon: Icons.logout_rounded,
                  color: Color(0xFFDC2626).surfaceTone,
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
                        color: Color(0xFFDC2626).textTone,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Center(
                  child: Text(
                    'WTS · versi $kAppVersionLabel',
                    style: pjs(12.5, color: Color(0xFF94A3B8).textTone),
                  ),
                ),
              ],
            ),
    );
  }
}

/// Pilihan kecil berbentuk kapsul (Bahasa, Tema).
class _MiniSegmented extends StatelessWidget {
  const _MiniSegmented({
    required this.labels,
    required this.index,
    required this.onChanged,
    this.small = false,
  });

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;
  final bool small;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Color(0xFFEEF2FB).surfaceTone,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < labels.length; i++)
            Semantics(
              button: true,
              selected: i == index,
              label: labels[i],
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: EdgeInsets.symmetric(
                    horizontal: small ? 11 : 16,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: i == index ? PC.primary.surfaceTone : Colors.transparent,
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Text(
                    labels[i],
                    style: pjs(
                      small ? 12.5 : 14,
                      w: i == index ? FontWeight.w700 : FontWeight.w600,
                      color: i == index ? Colors.white.textTone : PC.muted.textTone,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Dialog konfirmasi hapus akun: pengguna harus mengetik HAPUS.
class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog();

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final TextEditingController _typed = TextEditingController();

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  bool get _matches => _typed.text.trim().toUpperCase() == 'HAPUS';

  @override
  Widget build(BuildContext context) {
    return WtsDialog(
      icon: Icons.delete_outline_rounded,
      destructive: true,
      title: 'Hapus akun permanen?',
      message: 'Tindakan ini tidak bisa dibatalkan.',
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Color(0xFFF6F8FD).surfaceTone,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Color(0xFFDDE3F3).lineTone),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Yang akan terhapus:', style: pjs(13.5, w: FontWeight.w800)),
                  const SizedBox(height: 8),
                  for (final t in const [
                    'Profil, postingan, dan komentarmu',
                    'Produk dan chat jual beli',
                    'Daftar simpan dan pengaturanmu',
                  ])
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 4, 0, 4),
                      child: Text(t, style: pjs(13, color: PC.muted.textTone)),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Ketik HAPUS untuk melanjutkan',
                style: pjs(13, w: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _typed,
              textCapitalization: TextCapitalization.characters,
              onChanged: (_) => setState(() {}),
              style: pjs(15, w: FontWeight.w600),
              decoration: InputDecoration(
                hintText: 'HAPUS',
                hintStyle: pjs(15, color: Color(0xFF94A3B8).textTone),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: Color(0xFFDDE3F3).lineTone),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: PC.primary.lineTone),
                ),
              ),
            ),
        ],
      ),
      actions: [
        WtsDialogButton(
          label: 'Batal',
          style: WtsDialogButtonStyle.outlinePrimary,
          onPressed: () => Navigator.of(context).pop(false),
        ),
        WtsDialogButton(
          label: 'Hapus akun saya',
          style: WtsDialogButtonStyle.danger,
          onPressed: _matches ? () => Navigator.of(context).pop(true) : null,
        ),
      ],
    );
  }
}

/// Jumlah laporan menunggu di samping menu Antrean laporan.
class _PendingBadge extends ConsumerWidget {
  const _PendingBadge();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _CountBadge(ref.watch(pendingReportCountProvider).asData?.value);
  }
}

/// Jumlah pesan "Hubungi admin" yang belum selesai.
class _AdminMessageBadge extends ConsumerWidget {
  const _AdminMessageBadge();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _CountBadge(
      ref.watch(pendingAdminMessageCountProvider).asData?.value,
    );
  }
}

class _CountBadge extends StatelessWidget {
  const _CountBadge(this.n);

  final int? n;

  @override
  Widget build(BuildContext context) {
    if (n == null || n == 0) {
      return PTile.chevron;
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: AppColors.error.surfaceTone,
            borderRadius: BorderRadius.circular(100),
          ),
          child: Text(
            '$n',
            style: TextStyle(
              color: Colors.white.textTone,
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
