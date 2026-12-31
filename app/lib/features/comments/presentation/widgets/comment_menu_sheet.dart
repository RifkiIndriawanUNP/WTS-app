import 'package:wts/core/theme/dark_palette.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/home_ui.dart';
import '../../../../shared/widgets/hold_menu.dart';
import '../../domain/comment.dart';

enum CommentMenuAction {
  reply,
  copy,
  edit,
  delete,
  report,

  /// Khusus moderator/admin (menu titik tiga pada komentar orang lain).
  modDelete,
  modWarn,
  modMute,
  modSanction,
  modReveal;

  bool get isModerator => index >= CommentMenuAction.modDelete.index;
}

/// Menu komentar (popover). Muncul di dekat tombol titik tiga saat diketuk,
/// atau saat komentar ditekan lama; komentar yang dipilih tampil terangkat.
///
/// Komentar sendiri: Ubah (5 menit pertama) / Salin teks / Hapus.
/// Komentar orang lain: Balas / Salin teks / Laporkan.
/// Moderator/admin (komentar orang lain): + hapus komentar, peringatan,
/// bisukan; admin: + suspend/blokir dan buka identitas OP anonim.
Future<CommentMenuAction?> showCommentMenu(
  BuildContext context,
  Comment comment, {
  bool canReply = true,
  bool isModerator = false,
  bool isAdmin = false,
}) {
  final anchor = HomeAnchor.take();
  final canEdit = comment.canEdit(DateTime.now());

  final items = <_Item>[
    if (comment.isMine)
      _Item(
        CommentMenuAction.edit,
        Icons.edit_outlined,
        'Ubah komentar',
        enabled: canEdit,
      )
    else if (canReply && comment.canReply)
      const _Item(CommentMenuAction.reply, Icons.reply_rounded, 'Balas'),
    const _Item(
      CommentMenuAction.copy,
      Icons.content_copy_rounded,
      'Salin teks',
    ),
    if (comment.isMine)
      const _Item(
        CommentMenuAction.delete,
        Icons.delete_outline_rounded,
        'Hapus komentar',
        danger: true,
      )
    else
      const _Item(
        CommentMenuAction.report,
        Icons.flag_outlined,
        'Laporkan komentar',
        danger: true,
      ),
    if (isModerator && !comment.isMine) ...[
      if (!comment.isDeleted)
        const _Item(
          CommentMenuAction.modDelete,
          Icons.delete_outline_rounded,
          'Hapus komentar (moderasi)',
          danger: true,
        ),
      const _Item(
        CommentMenuAction.modWarn,
        Icons.warning_amber_rounded,
        'Beri peringatan',
      ),
      const _Item(
        CommentMenuAction.modMute,
        Icons.volume_off_outlined,
        'Bisukan penulis',
      ),
      if (isAdmin) ...[
        const _Item(
          CommentMenuAction.modSanction,
          Icons.block_rounded,
          'Suspend / blokir penulis',
          danger: true,
        ),
        if (comment.isAnonymousOp)
          const _Item(
            CommentMenuAction.modReveal,
            Icons.person_search_rounded,
            'Lihat identitas penulis',
          ),
      ],
    ],
  ];

  Widget? highlight;
  Rect? highlightRect;
  if (anchor != null && anchor.highlight != null && anchor.rowRect != null) {
    highlightRect = anchor.rowRect!.inflate(6);
    highlight = Padding(
      padding: const EdgeInsets.all(6),
      child: anchor.highlight,
    );
  }

  if (highlight != null && highlightRect != null) {
    return showHoldMenu<CommentMenuAction>(
      context,
      target: highlightRect,
      placement: HoldPlacement.below,
      preview: Material(
        color: Colors.white.surfaceTone,
        borderRadius: BorderRadius.circular(14),
        child: highlight,
      ),
      actions: [
        for (final i in items)
          HoldAction(
            i.action,
            i.icon,
            i.label,
            danger: i.danger,
            enabled: i.enabled,
          ),
      ],
    );
  }

  return showHomePopover<CommentMenuAction>(
    context,
    anchor: anchor?.rect,
    width: 224,
    menuHeight: items.length * 46.0 + 12,
    menu: Builder(
      builder: (ctx) => HomeMenuCard(
        children: [
          for (var i = 0; i < items.length; i++)
            HomeMenuItem(
              icon: items[i].icon,
              label: items[i].label,
              color: items[i].danger ? HomeColors.danger : HomeColors.blue.textTone,
              labelColor: items[i].danger ? HomeColors.danger.textTone : Colors.black.textTone,
              enabled: items[i].enabled,
              divider: i < items.length - 1,
              onTap: () => Navigator.of(ctx).pop(items[i].action),
            ),
        ],
      ),
    ),
  );
}

class _Item {
  const _Item(
    this.action,
    this.icon,
    this.label, {
    this.danger = false,
    this.enabled = true,
  });

  final CommentMenuAction action;
  final IconData icon;
  final String label;
  final bool danger;
  final bool enabled;
}
