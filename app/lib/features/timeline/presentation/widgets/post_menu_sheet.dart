import 'package:flutter/material.dart';

import '../../../../core/theme/home_ui.dart';
import '../../domain/post.dart';

enum PostMenuAction {
  share,
  edit,
  close,
  delete,
  report,

  /// Khusus moderator/admin (menu titik tiga pada postingan orang lain).
  modTakedown,
  modWarn,
  modMute,
  modSanction,
  modReveal;

  bool get isModerator => index >= PostMenuAction.modTakedown.index;
}

/// Menu titik tiga pada postingan (popover). Semua pengguna: bagikan.
/// Pemilik: ubah / tandai selesai / hapus. Pengguna lain: laporkan.
/// Moderator/admin (postingan orang lain): + takedown, peringatan, bisukan;
/// admin: + suspend/blokir dan buka identitas penulis anonim.
/// Mengembalikan null bila ditutup.
Future<PostMenuAction?> showPostMenu(
  BuildContext context,
  Post post, {
  bool isModerator = false,
  bool isAdmin = false,
}) {
  final anchor = HomeAnchor.take();
  final canEdit = post.canEdit(DateTime.now());

  final items = <_Entry>[
    const _Entry(
      PostMenuAction.share,
      Icons.ios_share_rounded,
      'Bagikan',
      HomeColors.blue,
      Color(0xFFDCE8FF),
      Color(0xFF1E3A8A),
    ),
    if (post.isMine) ...[
      _Entry(
        PostMenuAction.edit,
        Icons.edit_outlined,
        'Ubah postingan',
        HomeColors.blue,
        const Color(0xFFDCE8FF),
        const Color(0xFF1E3A8A),
        enabled: canEdit,
      ),
      if (!post.isClosed)
        const _Entry(
          PostMenuAction.close,
          Icons.check_circle_outline_rounded,
          'Tandai selesai',
          HomeColors.blue,
          Color(0xFFDCE8FF),
          Color(0xFF1E3A8A),
        ),
      const _Entry(
        PostMenuAction.delete,
        Icons.delete_outline_rounded,
        'Hapus postingan',
        HomeColors.danger,
        HomeColors.dangerBg,
        Color(0xFF991B1B),
      ),
    ] else
      const _Entry(
        PostMenuAction.report,
        Icons.flag_outlined,
        'Laporkan',
        HomeColors.danger,
        HomeColors.dangerBg,
        Color(0xFF991B1B),
      ),
    if (isModerator && !post.isMine) ...[
      const _Entry(
        PostMenuAction.modTakedown,
        Icons.visibility_off_outlined,
        'Takedown postingan',
        HomeColors.danger,
        HomeColors.dangerBg,
        Color(0xFF991B1B),
      ),
      const _Entry(
        PostMenuAction.modWarn,
        Icons.warning_amber_rounded,
        'Beri peringatan',
        Color(0xFFD97706),
        Color(0xFFFEF3C7),
        Color(0xFF92400E),
      ),
      const _Entry(
        PostMenuAction.modMute,
        Icons.volume_off_outlined,
        'Bisukan penulis',
        Color(0xFFD97706),
        Color(0xFFFEF3C7),
        Color(0xFF92400E),
      ),
      if (isAdmin) ...[
        const _Entry(
          PostMenuAction.modSanction,
          Icons.block_rounded,
          'Suspend / blokir penulis',
          HomeColors.danger,
          HomeColors.dangerBg,
          Color(0xFF991B1B),
        ),
        if (post.isAnonymous)
          const _Entry(
            PostMenuAction.modReveal,
            Icons.person_search_rounded,
            'Lihat identitas penulis',
            HomeColors.blue,
            Color(0xFFDCE8FF),
            Color(0xFF1E3A8A),
          ),
      ],
    ],
  ];

  return showHomePopover<PostMenuAction>(
    context,
    anchor: anchor?.rect,
    width: 212,
    menuHeight: items.length * 47.0 + 12,
    menu: Builder(
      builder: (ctx) => HomeMenuCard(
        children: [
          for (var i = 0; i < items.length; i++)
            HomeMenuItem(
              icon: items[i].icon,
              label: items[i].label,
              color: items[i].color,
              tintBackground: items[i].tint,
              labelColor: items[i].labelColor,
              enabled: items[i].enabled,
              compact: true,
              divider: i < items.length - 1,
              onTap: () => Navigator.of(ctx).pop(items[i].action),
            ),
        ],
      ),
    ),
  );
}

class _Entry {
  const _Entry(
    this.action,
    this.icon,
    this.label,
    this.color,
    this.tint,
    this.labelColor, {
    this.enabled = true,
  });

  final PostMenuAction action;
  final IconData icon;
  final String label;
  final Color color;
  final Color tint;
  final Color labelColor;
  final bool enabled;
}
