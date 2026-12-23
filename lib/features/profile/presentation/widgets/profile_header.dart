import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:wts/core/theme/dark_filter.dart';
import 'package:wts/shared/widgets/wts_back_button.dart';

import '../../../auth/domain/user_profile.dart';
import '../../domain/public_profile.dart';
import '../../../../shared/widgets/app_ui.dart';
import '../../../../shared/widgets/app_icons.dart';
import 'package:wts/core/l10n/tr_text.dart';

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
    this.onEditInfo,
    this.onSettings,
    this.onShare,
    this.onReport,
    this.onModerate,
    this.onChat,
    this.onSaved,
    this.onTransactions,
    this.onFavorites,
    this.transactionCountLabel,
    this.favoriteCountLabel,
  });

  final PublicProfile profile;
  final bool isOwn;
  /// Hanya tampilan: diisi dari state daftar yang sudah dimuat (null = '–').
  final String? postCountLabel;
  final String? savedCountLabel;
  final bool showBack;
  final VoidCallback? onBack;
  final VoidCallback? onSetPhoto;
  final VoidCallback? onEditInfo;
  final VoidCallback? onSettings;
  final VoidCallback? onShare;
  final VoidCallback? onReport;

  /// Alat moderasi (hanya untuk moderator/admin di profil orang lain).
  final VoidCallback? onModerate;
  final VoidCallback? onChat;
  final VoidCallback? onSaved;
  final VoidCallback? onTransactions;
  final VoidCallback? onFavorites;
  final String? transactionCountLabel;
  final String? favoriteCountLabel;

  static const double _coverBody = 200;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final coverH = top + _coverBody;
    final angkatan = profile.angkatan == null
        ? ''
        : " '${(profile.angkatan! % 100).toString().padLeft(2, '0')}";
    final subtitle =
        '@${profile.username} · ${profile.prodiName ?? 'Belum diisi'}$angkatan';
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
                child: ProfileCover(path: profile.coverPath),
              ),
              Positioned(
                top: top + 8,
                left: 16,
                right: 16,
                child: Row(
                  children: [
                    if (showBack)
                      WtsBackButton(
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
                  onTap: isOwn ? onSetPhoto : null,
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
              if (profile.role == UserRole.admin ||
                  profile.role == UserRole.moderator) ...[
                const SizedBox(height: 10),
                StatusPill(
                  label: profile.role == UserRole.admin ? 'Admin' : 'Moderator',
                  fg: profile.role == UserRole.admin
                      ? const Color(0xFF9A3412)
                      : const Color(0xFF3730A3),
                  bg: profile.role == UserRole.admin
                      ? const Color(0xFFFFEDD5)
                      : const Color(0xFFE0E7FF),
                ),
              ],
              if (profile.bio != null && profile.bio!.trim().isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  profile.bio!,
                  style: pjs(14, color: PC.ink, height: 1.4),
                ),
              ],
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
                    iconColor: const Color(0xFF2563EB),
                    bg: const Color(0xFFE9EEFF),
                    title: 'Tersimpan',
                    caption: savedCountLabel ?? '0 postingan',
                    onTap: onSaved,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: _ShortcutTile(
                    icon: Icons.shopping_bag_outlined,
                    iconColor: const Color(0xFFEA580C),
                    bg: const Color(0xFFFDE9D8),
                    title: 'Transaksi Aktif',
                    caption: transactionCountLabel ?? '0 aktif',
                    onTap: onTransactions,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: _ShortcutTile(
                    icon: Icons.favorite_border_rounded,
                    iconColor: const Color(0xFFDC2626),
                    bg: const Color(0xFFFBE8E6),
                    title: 'Favorit',
                    caption: favoriteCountLabel ?? '0 barang',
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
            padding: const EdgeInsets.fromLTRB(6, 16, 6, 14),
            child: Column(
              children: [
                WIcon(icon, size: 26, color: iconColor),
                const SizedBox(height: 14),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: pjs(13.5, w: FontWeight.w800, height: 1.2),
                ),
                const SizedBox(height: 2),
                Text(
                  caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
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

/// Sampul profil: foto bila ada, selain itu gradien biru-ungu.
class ProfileCover extends StatelessWidget {
  const ProfileCover({super.key, this.path, this.radius = 0});

  final String? path;
  final double radius;

  static const _gradient = DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF5A8CFC), Color(0xFFC4B5FE)],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final p = path;
    Widget child = _gradient;
    if (p != null && p.isNotEmpty) {
      Widget err(BuildContext c, Object e, StackTrace? s) => _gradient;
      child = Undarken(
        child: (kIsWeb || p.startsWith('http'))
            ? Image.network(p, fit: BoxFit.cover, errorBuilder: err)
            : Image.file(File(p), fit: BoxFit.cover, errorBuilder: err),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox.expand(child: child),
    );
  }
}
