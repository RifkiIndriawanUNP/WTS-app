import 'package:wts/core/theme/dark_palette.dart';
import 'package:wts/shared/widgets/glass_sort_menu.dart';
import 'package:wts/shared/widgets/skeletons.dart';
import 'package:wts/shared/widgets/wts_overlay.dart';

import 'dart:math' as math;

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/home_ui.dart';
import '../../../../shared/widgets/widgets.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../comments/data/comment_repository.dart';
import '../../../comments/domain/comment.dart';
import '../../../comments/presentation/providers/comment_providers.dart';
import '../../../comments/presentation/widgets/comment_composer.dart';
import '../../../comments/presentation/widgets/comment_menu_sheet.dart';
import '../../../comments/presentation/widgets/comment_tree.dart';
import '../../../moderation/domain/report.dart';
import '../../../moderation/presentation/moderation_tools_flow.dart';
import '../../../moderation/presentation/widgets/report_sheet.dart';
import '../../domain/post.dart';
import '../providers/feed_providers.dart';
import '../../../../shared/widgets/app_icons.dart';

import 'package:wts/core/l10n/tr_text.dart';
import 'package:wts/shared/widgets/glass_surface.dart';

/// Overlay komentar ala YouTube: lembar yang naik dari bawah (± 82% layar)
/// menutupi bilah navigasi, dengan postingan masih terlihat di baliknya.
/// Tarik ke atas (header atau daftar) untuk memenuhi layar, tarik ke bawah
/// untuk mengecilkan / menutup. Ketuk X atau latar gelap untuk menutup.
/// Saat kolom komentar diketuk, lembar otomatis melebar penuh.
///
/// [onCountDelta] dipanggil tiap jumlah komentar berubah (+1 / -1) supaya
/// pemanggil bisa memperbarui salinan postingannya sendiri. Jumlah di
/// linimasa sudah diperbarui otomatis lewat [feedControllerProvider].
Future<void> showPostCommentsSheet(
  BuildContext context, {
  required Post post,
  ValueChanged<int>? onCountDelta,
}) {
  return showModalBottomSheet<void>(
    context: context,
    // Navigator akar: lembar ini menutup bilah navigasi bawah.
    useRootNavigator: true,
    isScrollControlled: true,
    // Tarik-tarik ditangani DraggableScrollableSheet di dalamnya.
    enableDrag: false,
    backgroundColor: Colors.transparent,
    elevation: 0,
    barrierColor: kWtsBarrierColor,
    builder: (_) => PostCommentsSheet(post: post, onCountDelta: onCountDelta),
  );
}

class PostCommentsSheet extends ConsumerStatefulWidget {
  const PostCommentsSheet({super.key, required this.post, this.onCountDelta});

  final Post post;
  final ValueChanged<int>? onCountDelta;

  @override
  ConsumerState<PostCommentsSheet> createState() => _PostCommentsSheetState();
}

class _PostCommentsSheetState extends ConsumerState<PostCommentsSheet> {
  /// Tinggi awal lembar (pecahan tinggi layar).
  static const double _initialSize = 0.82;

  /// Tinggi header tetap: handle + judul + garis pemisah.
  static const double _headerExtent = 80;

  List<Comment>? _comments;
  bool _loading = true;
  String? _error;
  CommentSort _sort = CommentSort.best;

  final TextEditingController _input = TextEditingController();
  final FocusNode _focus = FocusNode();
  final DraggableScrollableController _sheet = DraggableScrollableController();
  final Set<String> _expanded = {};
  Comment? _replyTo;
  Comment? _editing;
  bool _sending = false;

  /// Batas atas lembar (pecahan), diisi saat build.
  double _maxSize = 1;

  String get _postId => widget.post.id;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocusChange);
    _load();
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocusChange);
    _input.dispose();
    _focus.dispose();
    _sheet.dispose();
    super.dispose();
  }

  /// Saat mengetik, lebarkan lembar penuh supaya daftar tidak terjepit
  /// papan ketik.
  void _onFocusChange() {
    if (_focus.hasFocus && _sheet.isAttached) {
      _sheet.animateTo(
        _maxSize,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _load() async {
    if (_error != null) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final list = await ref
          .read(commentRepositoryProvider)
          .fetchComments(_postId);
      if (mounted) {
        setState(() {
          _comments = list;
          _loading = false;
        });
      }
    } on CommentException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _loading = false;
        });
      }
    }
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(glassSnackBar(message));
  }

  void _bumpCount(int delta) {
    ref.read(feedControllerProvider.notifier).patchCommentCount(_postId, delta);
    widget.onCountDelta?.call(delta);
  }

  Future<void> _voteComment(Comment comment, int direction) async {
    final list = _comments;
    if (list == null) {
      return;
    }
    int indexOf(String id) => list.indexWhere((c) => c.id == id);
    final i = indexOf(comment.id);
    if (i < 0) {
      return;
    }
    if (comment.isMine) {
      _snack('Kamu tidak bisa memberi suara pada komentarmu sendiri');
      return;
    }
    final before = list[i];
    final next = before.myVote == direction ? 0 : direction;
    setState(() => list[i] = before.withVote(next));
    try {
      final server = await ref
          .read(commentRepositoryProvider)
          .setVote(comment.id, next);
      if (mounted) {
        setState(() => list[indexOf(comment.id)] = server);
      }
    } on CommentException catch (e) {
      if (mounted) {
        setState(() => list[indexOf(comment.id)] = before);
        _snack(e.message);
      }
    }
  }

  void _startReply(Comment c) {
    setState(() {
      _replyTo = c;
      _editing = null;
      _input.clear();
    });
    _focus.requestFocus();
  }

  void _cancelMode() {
    setState(() {
      _replyTo = null;
      _editing = null;
      _input.clear();
    });
    _focus.unfocus();
  }

  Future<void> _send() async {
    final list = _comments;
    final text = _input.text;
    if (list == null || _sending || CommentRules.validateBody(text) != null) {
      return;
    }
    final repo = ref.read(commentRepositoryProvider);
    final editing = _editing;
    final reply = _replyTo;
    setState(() => _sending = true);
    try {
      if (editing != null) {
        final updated = await repo.editComment(editing.id, text);
        if (!mounted) {
          return;
        }
        setState(() {
          final i = list.indexWhere((c) => c.id == editing.id);
          if (i >= 0) {
            list[i] = updated;
          }
        });
      } else {
        final created = await repo.createComment(
          postId: _postId,
          body: text,
          parentId: reply?.id,
        );
        if (!mounted) {
          return;
        }
        setState(() {
          list.add(created);
          // Buka rantai balasan di atasnya supaya komentar baru langsung terlihat.
          var parent = created.parentId;
          while (parent != null) {
            _expanded.add(parent);
            final i = list.indexWhere((c) => c.id == parent);
            parent = i < 0 ? null : list[i].parentId;
          }
        });
        _bumpCount(1);
      }
      if (!mounted) {
        return;
      }
      setState(() {
        _replyTo = null;
        _editing = null;
        _input.clear();
      });
      _focus.unfocus();
    } on CommentException catch (e) {
      if (mounted) {
        _snack(e.message);
      }
    } finally {
      if (mounted) {
        setState(() => _sending = false);
      }
    }
  }

  Future<void> _commentMenu(Comment c) async {
    final role = moderatorRoleOf(ref);
    final action = await showCommentMenu(
      context,
      c,
      canReply: !widget.post.isClosed,
      isModerator: role.moderator,
      isAdmin: role.admin,
    );
    if (!mounted || action == null) {
      return;
    }
    switch (action) {
      case CommentMenuAction.reply:
        _startReply(c);
      case CommentMenuAction.copy:
        await Clipboard.setData(ClipboardData(text: c.body ?? ''));
        if (mounted) {
          _snack('Teks komentar disalin');
        }
      case CommentMenuAction.edit:
        if (!c.canEdit(DateTime.now())) {
          _snack('Komentar hanya bisa diubah dalam 5 menit setelah dikirim');
          return;
        }
        setState(() {
          _editing = c;
          _replyTo = null;
          _input.text = c.body ?? '';
          _input.selection = TextSelection.collapsed(
            offset: _input.text.length,
          );
        });
        _focus.requestFocus();
      case CommentMenuAction.delete:
        await _deleteComment(c);
      case CommentMenuAction.report:
        final sent = await showReportSheet(
          context,
          target: ReportTarget.comment,
          targetId: c.id,
        );
        if (sent && mounted) {
          showReportSentSnack(context);
        }
      case CommentMenuAction.modDelete:
      case CommentMenuAction.modWarn:
      case CommentMenuAction.modMute:
      case CommentMenuAction.modSanction:
      case CommentMenuAction.modReveal:
        final removed = await runContentModeration(
          context,
          ref,
          target: ReportTarget.comment,
          targetId: c.id,
          tool: switch (action) {
            CommentMenuAction.modDelete => ModTool.delete,
            CommentMenuAction.modWarn => ModTool.warn,
            CommentMenuAction.modMute => ModTool.mute,
            CommentMenuAction.modSanction => ModTool.sanction,
            _ => ModTool.reveal,
          },
        );
        if (removed && mounted) {
          await _load();
        }
    }
  }

  Future<void> _deleteComment(Comment c) async {
    final ok = await showGlassConfirm(
      context,
      title: 'Hapus komentar?',
      message: 'Komentar yang dihapus tidak bisa dikembalikan.',
      confirmLabel: 'Hapus',
      destructive: true,
    );
    if (ok != true || !mounted) {
      return;
    }
    try {
      final result = await ref
          .read(commentRepositoryProvider)
          .deleteComment(c.id);
      if (!mounted) {
        return;
      }
      final list = _comments;
      if (list == null) {
        return;
      }
      var removed = false;
      setState(() {
        final i = list.indexWhere((x) => x.id == c.id);
        if (i >= 0) {
          if (result == null) {
            list.removeAt(i);
            removed = true;
          } else {
            list[i] = result;
          }
        }
        if (_replyTo?.id == c.id || _editing?.id == c.id) {
          _replyTo = null;
          _editing = null;
          _input.clear();
        }
      });
      if (removed) {
        _bumpCount(-1);
      }
    } on CommentException catch (e) {
      if (mounted) {
        _snack(e.message);
      }
    }
  }

  Future<void> _pickSort(BuildContext button) async {
    final picked = await showGlassSortMenu<CommentSort>(
      button,
      values: CommentSort.values,
      selected: _sort,
      labelOf: (s) => s.label,
    );
    if (picked != null && mounted) {
      setState(() => _sort = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    // Batas atas: penuh layar, menyisakan bilah status di atasnya.
    _maxSize = math.min(
      1.0,
      (mq.size.height - mq.padding.top - 8) / mq.size.height,
    );
    final initial = math.min(_initialSize, _maxSize);

    return DraggableScrollableSheet(
      controller: _sheet,
      expand: false,
      initialChildSize: initial,
      // 0 = tarik sampai bawah untuk menutup lembar.
      minChildSize: 0,
      maxChildSize: _maxSize,
      snap: true,
      snapSizes: [initial],
      builder: (context, scrollController) {
        // Scaffold sendiri supaya SnackBar tampil di atas lembar ini, bukan
        // tertutup di balik layar di bawahnya.
        return Scaffold(
          backgroundColor: Colors.transparent,
          resizeToAvoidBottomInset: false,
          body: GlassSurface(
            child: Material(
              color: Colors.transparent,
              child: Stack(
                children: [
                  Positioned.fill(child: _scrollArea(scrollController)),
                  // Komposer naik mengikuti papan ketik.
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: AnimatedPadding(
                      duration: const Duration(milliseconds: 120),
                      padding: EdgeInsets.only(bottom: mq.viewInsets.bottom),
                      child: ColoredBox(
                        color: Colors.transparent,
                        child: SafeArea(
                          top: false,
                          bottom: mq.viewInsets.bottom == 0,
                          child: _composer(),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// Header (menempel di atas) + daftar komentar, satu scrollable yang
  /// memakai controller milik lembar: menarik header ataupun daftar
  /// menggeser lembar.
  Widget _scrollArea(ScrollController controller) {
    return CustomScrollView(
      controller: controller,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPersistentHeader(
          pinned: true,
          delegate: _SheetHeaderDelegate(
            extent: _headerExtent,
            child: ColoredBox(
              color: Colors.transparent,
              child: Column(
                children: [
                  _header(),
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: HomeColors.line.lineTone,
                  ),
                ],
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
          sliver: SliverToBoxAdapter(child: _content(_comments)),
        ),
      ],
    );
  }

  Widget _header() {
    final comments = _comments;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 10),
        Container(
          width: 52,
          height: 5,
          decoration: BoxDecoration(
            color: Color(0xFFD3D9E8).surfaceTone,
            borderRadius: BorderRadius.circular(5),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 8, 8),
          child: Row(
            children: [
              Text('Komentar', style: HomeText.s(18, weight: FontWeight.w700)),
              if (comments != null) ...[
                const SizedBox(width: 8),
                Text(
                  '${comments.length}',
                  style: HomeText.s(
                    15,
                    weight: FontWeight.w600,
                    color: HomeColors.muted.textTone,
                  ),
                ),
              ],
              const Spacer(),
              if (comments != null && comments.length > 1)
                Builder(
                  builder: (button) => InkWell(
                    onTap: () => _pickSort(button),
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          WIcon(
                            Icons.swap_vert_rounded,
                            size: 18,
                            color: Color(0xFF334155).textTone,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _sort.label,
                            style: HomeText.s(
                              14,
                              weight: FontWeight.w500,
                              color: Color(0xFF334155).textTone,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                tooltip: 'Tutup',
                icon: WIcon(
                  Icons.close_rounded,
                  color: HomeColors.ink.textTone,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _content(List<Comment>? comments) {
    if (_loading && comments == null) {
      return Skeleton.list(count: 3);
    }
    if (_error != null && comments == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          children: [
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: HomeText.s(14, color: HomeColors.danger.textTone),
            ),
            TextButton(onPressed: _load, child: const Text('Coba lagi')),
          ],
        ),
      );
    }
    if (comments == null || comments.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Column(
          children: [
            WIcon(
              Icons.chat_bubble_outline_rounded,
              size: 40,
              color: HomeColors.faint.textTone,
            ),
            const SizedBox(height: 8),
            Text(
              'Belum ada komentar',
              style: HomeText.s(15, weight: FontWeight.w700),
            ),
            Text(
              widget.post.isClosed
                  ? 'Komentar sudah ditutup.'
                  : 'Jadilah yang pertama berkomentar.',
              style: HomeText.s(13, color: HomeColors.muted.textTone),
            ),
          ],
        ),
      );
    }
    return CommentTree(
      nodes: buildCommentTree(comments, _sort),
      expanded: _expanded,
      onExpand: (id) => setState(() => _expanded.add(id)),
      onCollapse: (id) => setState(() => _expanded.remove(id)),
      onVote: _voteComment,
      onReply: widget.post.isClosed ? null : _startReply,
      onMenu: _commentMenu,
      onAuthorTap: (c) => openAuthorProfile(context, c.authorUsername ?? ''),
    );
  }

  Widget _composer() {
    final user = ref.watch(authControllerProvider.select((s) => s.user));
    return CommentComposer(
      controller: _input,
      focusNode: _focus,
      initials: user?.initials ?? '?',
      avatarPath: user?.avatarPath,
      username: user?.username,
      closed: widget.post.isClosed,
      sending: _sending,
      replyingTo: _replyTo?.authorLabel,
      editing: _editing != null,
      onSend: _send,
      onCancelMode: _cancelMode,
    );
  }
}

/// Header menempel dengan tinggi tetap.
class _SheetHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _SheetHeaderDelegate({required this.extent, required this.child});

  final double extent;
  final Widget child;

  @override
  double get minExtent => extent;

  @override
  double get maxExtent => extent;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => SizedBox(height: extent, child: child);

  @override
  bool shouldRebuild(covariant _SheetHeaderDelegate old) => true;
}
