import 'package:flutter/material.dart';

import '../../../auth/domain/user_profile.dart';
import '../../domain/public_profile.dart';
import '../../../../shared/widgets/app_ui.dart';
import '../../../../shared/widgets/app_icons.dart';
import '../../../../shared/widgets/simple_image_viewer.dart';

/// Kepala profil: sampul gradien, avatar bercincin, tombol aksi, nama,
/// lencana terverifikasi, kartu statistik, dan tiga kartu pintas.
class ProfileHeader extends StatelessWidget {
  const ProfileHeader({
    super.key,
    required this.profile,
    required this.isOwn,
    this.postCountLabel,
    this.savedCountLabel,
    this.showBack = false,
    this.onBack,
    this.onSetPhoto,
    this.onSetBanner,
    this.onEditInfo,
    this.onSettings,
    this.onShare,
    this.onReport,
    this.onBlock,
    this.isBlocked = false,
    this.onModerate,
    this.onChat,
    this.onSaved,
    this.onTransactions,
    this.onFavorites,
  });

  final PublicProfile profile;
  final bool isOwn;
  /// Hanya tampilan: diisi dari state daftar yang sudah dimuat (null = '–').
  final String? postCountLabel;
  final String? savedCountLabel;
  final bool showBack;
  final VoidCallback? onBack;
  final VoidCallback? onSetPhoto;
  final VoidCallback? onSetBanner;
  final VoidCallback? onEditInfo;
  final VoidCallback? onSettings;
  final VoidCallback? onShare;
  final VoidCallback? onReport;

  /// Blokir / buka blokir akun ini (profil orang lain).
  final VoidCallback? onBlock;
  final bool isBlocked;

  /// Alat moderasi (hanya untuk moderator/admin di profil orang lain).
  final VoidCallback? onModerate;
  final VoidCallback? onChat;
  final VoidCallback? onSaved;
  final VoidCallback? onTransactions;
  final VoidCallback? onFavorites;

  static const double _coverBody = 200;

  /// Ketuk sampul: lihat layar penuh; bila belum ada, pemilik membuka pemilih.
  VoidCallback? _bannerTap(BuildContext context) {
    final banner = profile.bannerPath;
    if (banner != null) {
      return () => showSimpleImageViewer(
        context,
        source: banner,
        title: '@${profile.username}',
        fileName: 'wts_${profile.username}_sampul',
      );
    }
    return isOwn ? onSetBanner : null;
  }

  /// Ketuk avatar: lihat layar penuh; bila belum ada foto, pemilik membuka pemilih.
  VoidCallback? _avatarTap(BuildContext context) {
    final avatar = profile.avatarPath;
    if (avatar != null) {
      return () => showSimpleImageViewer(
        context,
        source: avatar,
        title: '@${profile.username}',
        fileName: 'wts_${profile.username}_foto',
      );
    }
    return isOwn ? onSetPhoto : null;
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final coverH = top + _coverBody;
    final angkatan = profile.angkatan == null
        ? ''
        : " '${(profile.angkatan! % 100).toString().padLeft(2, '0')}";
    final subtitle =
        [
          '@${profile.username}',
          if (profile.prodiName != null) '${profile.prodiName}$angkatan',
          if (profile.prodiName == null && angkatan.isNotEmpty) angkatan.trim(),
        ].join(' · ');
    final title = profile.displayName ?? '@${profile.username}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: coverH + 46,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: coverH,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _bannerTap(context),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [Color(0xFF5A8CFC), Color(0xFFC4B5FE)],
                          ),
                        ),
                      ),
                      if (profile.bannerPath != null)
                        Image(
                          image: imageProviderFor(profile.bannerPath!),
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                    ],
                  ),
                ),
              ),
              Positioned(
                top: top + 8,
                left: 16,
                right: 16,
                child: Row(
                  children: [
                    if (showBack)
                      CircleIconButton(
                        icon: Icons.arrow_back_ios_new_rounded,
                        iconSize: 18,
                        size: 40,
                        tooltip: 'Kembali',
                        fill: Colors.white.withValues(alpha: 0.9),
                        onTap: onBack,
                      ),
                    const Spacer(),
                    if (isOwn) ...[
                      CircleIconButton(
                        icon: Icons.share_outlined,
                        size: 40,
                        iconSize: 21,
                        tooltip: 'Bagikan profil',
                        fill: Colors.white.withValues(alpha: 0.9),
                        onTap: onShare,
                      ),
                      const SizedBox(width: 12),
                    ],
                    if (isOwn)
                      CircleIconButton(
                        icon: Icons.settings_outlined,
                        size: 40,
                        iconSize: 22,
                        tooltip: 'Pengaturan',
                        fill: Colors.white.withValues(alpha: 0.9),
                        onTap: onSettings,
                      )
                    else ...[
                      if (onModerate != null) ...[
                        CircleIconButton(
                          icon: Icons.shield_outlined,
                          size: 40,
                          iconSize: 20,
                          tooltip: 'Alat moderasi',
                          fill: Colors.white.withValues(alpha: 0.9),
                          onTap: onModerate,
                        ),
                        const SizedBox(width: 12),
                      ],
                      if (onBlock != null) ...[
                        CircleIconButton(
                          icon: isBlocked
                              ? Icons.lock_open_rounded
                              : Icons.block_rounded,
                          size: 40,
                          iconSize: 20,
                          tooltip: isBlocked ? 'Buka blokir' : 'Blokir pengguna',
                          fill: Colors.white.withValues(alpha: 0.9),
                          onTap: onBlock,
                        ),
                        const SizedBox(width: 12),
                      ],
                      CircleIconButton(
                        icon: Icons.flag_outlined,
                        size: 40,
                        iconSize: 21,
                        tooltip: 'Laporkan pengguna',
                        fill: Colors.white.withValues(alpha: 0.9),
                        onTap: onReport,
                      ),
                    ],
                  ],
                ),
              ),
              Positioned(
                left: 20,
                top: coverH - 38,
                child: ProfileAvatar(
                  initials: profile.initials,
                  imagePath: profile.avatarPath,
                  color: ProfileAvatar.colorFor(profile.username, own: isOwn),
                  size: 84,
                  onTap: _avatarTap(context),
                ),
              ),
              if (isOwn)
                Positioned(
                  right: 16,
                  top: coverH - 60,
                  child: CircleIconButton(
                    icon: Icons.photo_camera_outlined,
                    size: 36,
                    iconSize: 18,
                    tooltip: 'Ubah sampul',
                    fill: Colors.white.withValues(alpha: 0.9),
                    onTap: onSetBanner,
                  ),
                ),
              if (isOwn)
                Positioned(
                  left: 20 + 84 - 30,
                  top: coverH - 38 + 84 - 30,
                  child: CircleIconButton(
                    icon: Icons.photo_camera_outlined,
                    size: 30,
                    iconSize: 15,
                    tooltip: 'Ubah foto profil',
                    fill: Colors.white,
                    onTap: onSetPhoto,
                  ),
                ),
              Positioned(
                right: 20,
                top: coverH - 18,
                child: isOwn
                    ? _OutlineAction(
                        icon: Icons.edit_outlined,
                        label: 'Edit profil',
                        onTap: onEditInfo,
                      )
                    : _SolidAction(
                        icon: Icons.chat_bubble_outline_rounded,
                        label: 'Chat',
                        onTap: onChat,
                      ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: pjs(24, w: FontWeight.w800),
                    ),
                  ),
                  if (profile.isOfficial) ...[
                    const SizedBox(width: 6),
                    const WIcon(
                      Icons.verified_rounded,
                      size: 20,
                      color: PC.primary,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 4),
              Text(subtitle, style: pjs(14, color: PC.muted)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  const StatusPill(
                    label: 'Akun kampus terverifikasi',
                    icon: Icons.check_circle_outline_rounded,
                    fg: Color(0xFF047857),
                    bg: Color(0xFFECFDF5),
                    border: Color(0xFFBBF7D0),
                  ),
                  if (profile.role == UserRole.admin)
                    const StatusPill(
                      label: 'Admin',
                      fg: Color(0xFF9A3412),
                      bg: Color(0xFFFFEDD5),
                    )
                  else if (profile.role == UserRole.moderator)
                    const StatusPill(
                      label: 'Moderator',
                      fg: Color(0xFF3730A3),
                      bg: Color(0xFFE0E7FF),
                    ),
                ],
              ),
              if (profile.bio != null && profile.bio!.trim().isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  profile.bio!,
                  style: pjs(14, color: PC.ink, height: 1.4),
                ),
              ],
              const SizedBox(height: 14),
              _StatsCard(profile: profile, postCountLabel: postCountLabel),
            ],
          ),
        ),
        if (isOwn)
          Padding(
            padding: const EdgeInsets.fromLTRB(30, 18, 30, 0),
            child: Row(
              children: [
                Expanded(
                  child: _ShortcutTile(
                    icon: Icons.bookmark_border_rounded,
                    iconColor: const Color(0xFF4F46E5),
                    bg: const Color(0xFFEEF0FF),
                    title: 'Tersimpan',
                    caption: savedCountLabel ?? '0 postingan',
                    onTap: onSaved,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: _ShortcutTile(
                    icon: Icons.shopping_bag_outlined,
                    iconColor: const Color(0xFF9A3412),
                    bg: const Color(0xFFFCEDDE),
                    title: 'Transaksi aktif',
                    caption: '0 aktif',
                    onTap: onTransactions,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: _ShortcutTile(
                    icon: Icons.favorite_border_rounded,
                    iconColor: const Color(0xFFE11D48),
                    bg: const Color(0xFFFCEBEB),
                    title: 'Favorit',
                    caption: '0 barang',
                    onTap: onFavorites,
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 18),
      ],
    );
  }
}

class _OutlineAction extends StatelessWidget {
  const _OutlineAction({required this.icon, required this.label, this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: Colors.white,
        shape: const StadiumBorder(
          side: BorderSide(color: PC.primary, width: 1.2),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                WIcon(icon, size: 17, color: PC.primary),
                const SizedBox(width: 7),
                Text(
                  label,
                  style: pjs(13.5, w: FontWeight.w700, color: PC.primary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SolidAction extends StatelessWidget {
  const _SolidAction({required this.icon, required this.label, this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: PC.primary,
        elevation: 3,
        shadowColor: PC.primary.withValues(alpha: 0.4),
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                WIcon(icon, size: 18, color: Colors.white),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: pjs(14.5, w: FontWeight.w700, color: Colors.white),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatsCard extends StatelessWidget {
  const _StatsCard({required this.profile, this.postCountLabel});

  final PublicProfile profile;
  final String? postCountLabel;

  @override
  Widget build(BuildContext context) {
    Widget cell(String value, String label) => Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(value, style: pjs(17, w: FontWeight.w800)),
          const SizedBox(height: 3),
          Text(label, style: pjs(13, color: PC.muted)),
        ],
      ),
    );
    final divider = Container(
      width: 1,
      height: 34,
      color: const Color(0xFFE3E9F2),
    );
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE6ECF4)),
      ),
      child: Row(
        children: [
          cell(postCountLabel ?? '0', 'Postingan'),
          divider,
          cell('0', 'Terjual'),
          divider,
          cell('${profile.joinedAt.year}', 'Bergabung'),
        ],
      ),
    );
  }
}

class _ShortcutTile extends StatelessWidget {
  const _ShortcutTile({
    required this.icon,
    required this.iconColor,
    required this.bg,
    required this.title,
    required this.caption,
    this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final Color bg;
  final String title;
  final String caption;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: title,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                WIcon(icon, size: 20, color: iconColor),
                const SizedBox(height: 16),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: pjs(13.5, w: FontWeight.w800, height: 1.2),
                ),
                const SizedBox(height: 2),
                Text(
                  caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: pjs(12, color: PC.muted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
