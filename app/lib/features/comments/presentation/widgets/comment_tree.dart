import 'package:flutter/material.dart';

import '../../../../core/theme/home_ui.dart';
import '../../../../core/utils/format.dart';
import '../../../../shared/widgets/linkified_text.dart';
import '../../domain/comment.dart';
import '../../../../shared/widgets/app_icons.dart';

const Color _railColor = Color(0xFFC3CCE0);
const double _railWidth = 1.5;

/// Jarak dari atas cabang ke atas komentar anak (ruang napas antar balasan).
const double _branchTop = 8;

/// Ukuran avatar komentar balasan (tingkat 1 dan 2).
const double _replyAvatar = 28;

/// Daftar komentar berbentuk pohon (maks 3 tingkat) dengan garis cabang gaya
/// Reddit.
///
/// * Balasan tertutup secara default; tombol "Lihat N balasan" membukanya.
/// * Garis di sisi kiri balasan menyambung dari avatar induk ke tiap anak
///   lewat siku melengkung. Ketuk garis (atau ruang di kirinya) untuk menutup
///   balasan induk itu lagi.
/// * Ketuk baris nama/waktu sebuah komentar untuk mengciutkannya menjadi satu
///   baris; ketuk lagi untuk membuka.
///
/// Status buka balasan dipegang pemanggil ([expanded] + [onExpand] +
/// [onCollapse]) supaya bisa dibuka otomatis setelah membalas. Status ciut
/// per komentar dipegang widget ini sendiri.
class CommentTree extends StatefulWidget {
  const CommentTree({
    super.key,
    required this.nodes,
    required this.expanded,
    required this.onExpand,
    this.onCollapse,
    this.onVote,
    this.onReply,
    this.onMenu,
    this.onAuthorTap,
  });

  final List<CommentNode> nodes;

  /// Id komentar yang balasannya sedang terbuka.
  final Set<String> expanded;
  final ValueChanged<String> onExpand;

  /// Menutup balasan sebuah komentar (ketuk garis). Kosong = garis tidak
  /// bisa diketuk.
  final ValueChanged<String>? onCollapse;

  /// Arah suara 1 / -1 pada sebuah komentar.
  final void Function(Comment comment, int direction)? onVote;
  final ValueChanged<Comment>? onReply;
  final ValueChanged<Comment>? onMenu;

  /// Ketuk nama/foto penulis (bukan anonim) untuk membuka profilnya.
  final ValueChanged<Comment>? onAuthorTap;

  @override
  State<CommentTree> createState() => _CommentTreeState();
}

class _CommentTreeState extends State<CommentTree>
    with AutomaticKeepAliveClientMixin {
  /// Id komentar yang sedang diciutkan (hanya tampil satu baris).
  final Set<String> _folded = {};

  @override
  bool get wantKeepAlive => true;

  void _toggleFold(String id) {
    setState(() {
      if (!_folded.remove(id)) {
        _folded.add(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final node in widget.nodes)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: _Item(
              node: node,
              level: 0,
              tree: widget,
              folded: _folded,
              onToggleFold: _toggleFold,
            ),
          ),
      ],
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({
    required this.node,
    required this.level,
    required this.tree,
    required this.folded,
    required this.onToggleFold,
  });

  final CommentNode node;
  final int level;
  final CommentTree tree;
  final Set<String> folded;
  final ValueChanged<String> onToggleFold;

  @override
  Widget build(BuildContext context) {
    final c = node.comment;

    if (folded.contains(c.id)) {
      return _FoldedRow(
        comment: c,
        replies: node.descendantCount,
        onTap: () => onToggleFold(c.id),
      );
    }

    final children = node.children;
    final hasReplies = children.isNotEmpty;
    final open = hasReplies && tree.expanded.contains(c.id);
    final avatarSize = level == 0 ? 34.0 : _replyAvatar;
    final lineX = avatarSize / 2;
    final indent = lineX + 26;
    final onCollapse = tree.onCollapse;
    final VoidCallback? closeReplies = onCollapse == null
        ? null
        : () => onCollapse(c.id);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _CommentRow(
          comment: c,
          avatarSize: avatarSize,
          tree: tree,
          showRail: open,
          onRailTap: closeReplies,
          onToggleFold: () => onToggleFold(c.id),
        ),
        if (open)
          for (var i = 0; i < children.length; i++)
            _Branch(
              lineX: lineX,
              indent: indent,
              isLast: i == children.length - 1,
              onTap: closeReplies,
              child: _Item(
                node: children[i],
                level: level + 1,
                tree: tree,
                folded: folded,
                onToggleFold: onToggleFold,
              ),
            ),
        if (hasReplies && !open)
          Padding(
            padding: EdgeInsets.only(left: avatarSize + 10),
            child: _ShowReplies(
              count: node.descendantCount,
              onTap: () => tree.onExpand(c.id),
            ),
          ),
      ],
    );
  }
}

/// Satu cabang balasan: komentar anak di kanan, garis rel + siku di kiri.
/// Rel menyambung ke saudara berikutnya; saudara terakhir berhenti di siku.
class _Branch extends StatelessWidget {
  const _Branch({
    required this.lineX,
    required this.indent,
    required this.isLast,
    required this.onTap,
    required this.child,
  });

  /// Posisi x rel (tengah avatar induk).
  final double lineX;

  /// Lebar kiri yang disisakan untuk rel; anak mulai di sini.
  final double indent;
  final bool isLast;
  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Padding(
          padding: EdgeInsets.only(left: indent, top: _branchTop),
          child: child,
        ),
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          width: indent - 4,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: CustomPaint(
              painter: _BranchPainter(
                lineX: lineX,
                elbowY: _branchTop + _replyAvatar / 2,
                isLast: isLast,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _BranchPainter extends CustomPainter {
  const _BranchPainter({
    required this.lineX,
    required this.elbowY,
    required this.isLast,
  });

  final double lineX;
  final double elbowY;
  final bool isLast;

  static const double _radius = 12;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = _railColor
      ..strokeWidth = _railWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final r = _radius.clamp(0.0, elbowY);
    final path = Path()..moveTo(lineX, 0);
    if (isLast) {
      // Rel turun lalu melengkung ke kanan, berhenti di avatar anak.
      path
        ..lineTo(lineX, elbowY - r)
        ..arcToPoint(
          Offset(lineX + r, elbowY),
          radius: Radius.circular(r),
          clockwise: false,
        )
        ..lineTo(size.width, elbowY);
    } else {
      // Rel terus ke bawah (menuju saudara berikutnya) + siku ke anak ini.
      path
        ..lineTo(lineX, size.height)
        ..moveTo(lineX, elbowY - r)
        ..arcToPoint(
          Offset(lineX + r, elbowY),
          radius: Radius.circular(r),
          clockwise: false,
        )
        ..lineTo(size.width, elbowY);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _BranchPainter old) =>
      old.lineX != lineX || old.elbowY != elbowY || old.isLast != isLast;
}

/// Tombol "Lihat N balasan" (balasan sedang tertutup).
class _ShowReplies extends StatelessWidget {
  const _ShowReplies({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 20, height: _railWidth, color: _railColor),
            const SizedBox(width: 8),
            Text(
              'Lihat $count balasan',
              style: HomeText.s(
                13,
                weight: FontWeight.w600,
                color: HomeColors.blue,
              ),
            ),
            const SizedBox(width: 2),
            const WIcon(
              Icons.expand_more_rounded,
              size: 18,
              color: HomeColors.blue,
            ),
          ],
        ),
      ),
    );
  }
}

/// Komentar yang diciutkan: satu baris ringkas. Tingginya 28 agar siku cabang
/// tetap sejajar dengan tengah avatar.
class _FoldedRow extends StatelessWidget {
  const _FoldedRow({
    required this.comment,
    required this.replies,
    required this.onTap,
  });

  final Comment comment;
  final int replies;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = comment;
    final info = [
      Fmt.ago(c.createdAt, now: DateTime.now()),
      if (replies > 0) '$replies balasan',
    ].join(' · ');

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        height: _replyAvatar,
        child: Row(
          children: [
            HomeAvatar.soft(
              initials: c.authorInitials,
              imagePath: c.isAnonymousOp ? null : c.authorAvatar,
              username: c.isAnonymousOp ? null : c.authorUsername,
              size: 24,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${c.authorLabel} · $info',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: HomeText.s(13, color: HomeColors.muted),
              ),
            ),
            const WIcon(
              Icons.unfold_more_rounded,
              size: 18,
              color: HomeColors.muted,
            ),
            const SizedBox(width: 4),
          ],
        ),
      ),
    );
  }
}

/// Satu baris komentar. [tree] null = salinan statis untuk sorotan popover.
class _CommentRow extends StatefulWidget {
  const _CommentRow({
    required this.comment,
    required this.avatarSize,
    required this.tree,
    this.showRail = false,
    this.onRailTap,
    this.onToggleFold,
  });

  final Comment comment;
  final double avatarSize;
  final CommentTree? tree;

  /// Gambar rel dari bawah avatar sampai dasar baris (balasan sedang terbuka).
  final bool showRail;
  final VoidCallback? onRailTap;

  /// Ketuk baris nama/waktu: ciutkan komentar.
  final VoidCallback? onToggleFold;

  @override
  State<_CommentRow> createState() => _CommentRowState();
}

class _CommentRowState extends State<_CommentRow> {
  final GlobalKey _dotsKey = GlobalKey();

  /// Buka menu di dekat titik tiga, dengan komentar ini terangkat.
  void _openMenu() {
    final tree = widget.tree;
    final onMenu = tree?.onMenu;
    if (onMenu == null || widget.comment.isDeleted) {
      return;
    }
    final dots = _dotsKey.currentContext;
    final rowRect = HomeAnchor.rectOf(context);
    if (dots != null && rowRect != null) {
      HomeAnchor.mark(
        dots,
        row: context,
        highlight: SizedBox(
          width: rowRect.width,
          child: _CommentRow(
            comment: widget.comment,
            avatarSize: widget.avatarSize,
            tree: null,
          ),
        ),
      );
    }
    onMenu(widget.comment);
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.comment;
    final tree = widget.tree;
    final now = DateTime.now();
    final interactive = tree != null;
    final canOpenProfile =
        tree != null &&
        tree.onAuthorTap != null &&
        !c.isAnonymousOp &&
        c.authorUsername != null;
    void openProfile() => tree!.onAuthorTap!(c);

    final content = Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: canOpenProfile ? openProfile : null,
            child: HomeAvatar.soft(
              initials: c.authorInitials,
              imagePath: c.isAnonymousOp ? null : c.authorAvatar,
              username: c.isAnonymousOp ? null : c.authorUsername,
              size: widget.avatarSize,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: tree == null ? null : widget.onToggleFold,
                  child: Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 6,
                        children: [
                          GestureDetector(
                            onTap: canOpenProfile ? openProfile : null,
                            child: Text(
                              c.authorLabel,
                              style: HomeText.s(14, weight: FontWeight.w700),
                            ),
                          ),
                          if (c.isOp) const _OpBadge(),
                          Text(
                            [
                              Fmt.ago(c.createdAt, now: now),
                              if (c.isEdited) 'Diedit',
                            ].join(' · '),
                            style: HomeText.s(12, color: HomeColors.muted),
                          ),
                        ],
                      ),
                    ),
                    if (!c.isDeleted && (tree?.onMenu != null || !interactive))
                      InkResponse(
                        key: _dotsKey,
                        onTap: _openMenu,
                        radius: 20,
                        child: const Padding(
                          padding: EdgeInsets.fromLTRB(8, 0, 2, 4),
                          child: WIcon(
                            Icons.more_horiz_rounded,
                            size: 22,
                            color: HomeColors.ink,
                          ),
                        ),
                      ),
                  ],
                  ),
                ),
                const SizedBox(height: 2),
                if (c.isDeleted)
                  Text(
                    '[komentar dihapus]',
                    style: HomeText.s(
                      14,
                      color: HomeColors.muted,
                    ).copyWith(fontStyle: FontStyle.italic),
                  )
                else ...[
                  if (c.replyToLabel != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Text(
                        'Membalas ${c.replyToLabel}',
                        style: HomeText.s(
                          12.5,
                          weight: FontWeight.w600,
                          color: HomeColors.blue,
                        ),
                      ),
                    ),
                  LinkifiedText(
                    c.body ?? '',
                    style: HomeText.s(14, height: 1.4),
                  ),
                ],
                if (!c.isDeleted)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Row(
                      children: [
                        _MiniVote(comment: c, onVote: tree?.onVote),
                        const SizedBox(width: 12),
                        if (c.canReply &&
                            (tree?.onReply != null || !interactive))
                          InkWell(
                            onTap: tree?.onReply == null
                                ? null
                                : () => tree!.onReply!(c),
                            borderRadius: BorderRadius.circular(8),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 6,
                                horizontal: 2,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const WIcon(
                                    Icons.reply_rounded,
                                    size: 18,
                                    color: Color(0xFF475569),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Balas',
                                    style: HomeText.s(
                                      13,
                                      weight: FontWeight.w500,
                                      color: const Color(0xFF475569),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
    );

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onLongPress: tree != null && tree.onMenu != null && !c.isDeleted
          ? _openMenu
          : null,
      child: widget.showRail
          ? Stack(
              children: [
                content,
                // Rel dari bawah avatar ke dasar baris; lebar ketuk 24.
                Positioned(
                  left: widget.avatarSize / 2 - 12,
                  width: 24,
                  top: widget.avatarSize + 4,
                  bottom: 0,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: widget.onRailTap,
                    child: const Center(
                      child: SizedBox(
                        width: _railWidth,
                        child: ColoredBox(color: _railColor),
                      ),
                    ),
                  ),
                ),
              ],
            )
          : content,
    );
  }
}

class _OpBadge extends StatelessWidget {
  const _OpBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: HomeColors.blue.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        'OP',
        style: HomeText.s(11, weight: FontWeight.w800, color: HomeColors.blue),
      ),
    );
  }
}

class _MiniVote extends StatelessWidget {
  const _MiniVote({required this.comment, required this.onVote});

  final Comment comment;
  final void Function(Comment comment, int direction)? onVote;

  @override
  Widget build(BuildContext context) {
    final up = comment.myVote == 1;
    final down = comment.myVote == -1;
    final color = up
        ? HomeColors.blue
        : (down ? HomeColors.danger : HomeColors.ink);

    Widget arrow(
      bool pointsUp,
      bool active,
      Color activeColor,
      String tip,
      int dir,
    ) {
      return Semantics(
        button: true,
        label: tip,
        child: InkResponse(
          radius: 18,
          onTap: onVote == null ? null : () => onVote!(comment, dir),
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: _VoteArrow(
              up: pointsUp,
              filled: active,
              size: 17,
              color: active ? activeColor : const Color(0xFF475569),
            ),
          ),
        ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        arrow(
          true,
          up,
          HomeColors.blue,
          'Upvote komentar',
          1,
        ),
        Text(
          Fmt.count(comment.score),
          style: HomeText.s(13, weight: FontWeight.w700, color: color),
        ),
        arrow(
          false,
          down,
          HomeColors.danger,
          'Downvote komentar',
          -1,
        ),
      ],
    );
  }
}

/// Panah vote: kerangka saat belum dipilih, terisi penuh saat aktif.
/// (Ikon Material tidak punya varian "fill" untuk panah, jadi digambar manual.)
class _VoteArrow extends StatelessWidget {
  const _VoteArrow({
    required this.up,
    required this.filled,
    required this.size,
    required this.color,
  });

  final bool up;
  final bool filled;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _VoteArrowPainter(up: up, filled: filled, color: color),
    );
  }
}

class _VoteArrowPainter extends CustomPainter {
  _VoteArrowPainter({
    required this.up,
    required this.filled,
    required this.color,
  });

  final bool up;
  final bool filled;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const pts = <Offset>[
      Offset(0.50, 0.06),
      Offset(0.94, 0.52),
      Offset(0.66, 0.52),
      Offset(0.66, 0.94),
      Offset(0.34, 0.94),
      Offset(0.34, 0.52),
      Offset(0.06, 0.52),
    ];
    final path = Path();
    for (var i = 0; i < pts.length; i++) {
      final dy = up ? pts[i].dy : 1 - pts[i].dy;
      final o = Offset(pts[i].dx * size.width, dy * size.height);
      i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
    }
    path.close();

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeJoin = StrokeJoin.round;
    if (filled) {
      canvas.drawPath(path, Paint()..color = color);
    }
    canvas.drawPath(path, stroke);
  }

  @override
  bool shouldRepaint(_VoteArrowPainter old) =>
      old.up != up || old.filled != filled || old.color != color;
}