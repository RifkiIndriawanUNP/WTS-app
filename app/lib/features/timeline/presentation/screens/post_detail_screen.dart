import 'package:wts/core/theme/dark_palette.dart';
import 'package:wts/shared/widgets/glass_sort_menu.dart';

import 'dart:ui' show ImageFilter;

import 'package:wts/shared/widgets/skeletons.dart';
import 'package:wts/shared/widgets/wts_back_button.dart';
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
import '../../data/post_repository.dart';
import '../../domain/post.dart';
import '../providers/feed_providers.dart';
import '../widgets/feed_states.dart';
import '../widgets/image_viewer.dart';
import '../widgets/post_actions.dart';
import '../widgets/post_card.dart';
import '../widgets/post_card_skeleton.dart';
import '../widgets/post_navigation.dart';
import '../../../../shared/widgets/app_icons.dart';
import '../../../../shared/widgets/glass_sheet.dart';

import 'package:wts/core/l10n/tr_text.dart';
import 'package:go_router/go_router.dart';
import 'package:wts/shared/widgets/common_widgets.dart'
    show EmptyState, EmptyMascots;

/// Detail postingan + komentar. [initial] (bila ada) langsung ditampilkan
/// sementara data terbaru dimuat.
class PostDetailScreen extends ConsumerStatefulWidget {
  const PostDetailScreen({super.key, required this.postId, this.initial});

  final String postId;
  final Post? initial;

  @override
  ConsumerState<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends ConsumerState<PostDetailScreen> {
  Post? _post;
  String? _postError;
  bool _postGone = false;

  List<Comment>? _comments;
  bool _commentsLoading = true;
  String? _commentsError;
  CommentSort _sort = CommentSort.best;

  final TextEditingController _input = TextEditingController();
  final FocusNode _focus = FocusNode();
  final Set<String> _expanded = {};
  Comment? _replyTo;
  Comment? _editing;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _post = widget.initial;
    _load();
  }

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    await Future.wait([_loadPost(), _loadComments()]);
  }

  Future<void> _loadPost() async {
    try {
      final fresh = await ref
          .read(postRepositoryProvider)
          .getPost(widget.postId);
      if (mounted) {
        setState(() {
          _post = fresh;
          _postError = null;
        });
      }
    } on PostException catch (e) {
      if (mounted) {
        setState(() {
          _postError = e.message;
          if (e.code == 'not_found') {
            _post = null;
            _postGone = true;
          }
        });
      }
    }
  }

  Future<void> _loadComments() async {
    if (!_commentsLoading || _commentsError != null) {
      setState(() {
        _commentsLoading = true;
        _commentsError = null;
      });
    }
    try {
      final list = await ref
          .read(commentRepositoryProvider)
          .fetchComments(widget.postId);
      if (mounted) {
        setState(() {
          _comments = list;
          _commentsLoading = false;
        });
      }
    } on CommentException catch (e) {
      if (mounted) {
        setState(() {
          _commentsError = e.message;
          _commentsLoading = false;
        });
      }
    }
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(glassSnackBar(message));
  }

  Future<void> _votePost(int direction) async {
    final before = _post;
    if (before == null) {
      return;
    }
    if (before.isMine) {
      _snack('Kamu tidak bisa memberi suara pada postinganmu sendiri');
      return;
    }
    setState(
      () => _post = before.withVote(before.myVote == direction ? 0 : direction),
    );
    try {
      final server = await ref
          .read(feedControllerProvider.notifier)
          .toggleVote(before, direction);
      if (mounted) {
        setState(() => _post = server);
      }
    } on PostException catch (e) {
      if (mounted) {
        setState(() => _post = before);
        _snack(e.message);
      }
    }
  }

  Future<void> _savePost() async {
    final before = _post;
    if (before == null) {
      return;
    }
    setState(() => _post = before.copyWith(isSaved: !before.isSaved));
    try {
      final result = await ref
          .read(feedControllerProvider.notifier)
          .toggleSave(before);
      if (mounted) {
        setState(() => _post = result);
      }
    } on PostException catch (e) {
      if (mounted) {
        setState(() => _post = before);
        _snack(e.message);
      }
    }
  }

  Future<void> _menu(Post post) async {
    final result = await showPostActions(context, ref, post);
    if (!mounted) {
      return;
    }
    switch (result.outcome) {
      case PostActionOutcome.deleted:
        Navigator.of(context).pop();
      case PostActionOutcome.edited:
      case PostActionOutcome.closed:
        if (result.post != null) {
          setState(() => _post = result.post);
        }
      case PostActionOutcome.reported:
      case PostActionOutcome.none:
        break;
    }
  }

  /// Perubahan dari penampil gambar (suara, simpan, ubah, jumlah komentar).
  /// Komentar dimuat ulang bila jumlahnya berubah (komentar ditambah dari
  /// overlay di penampil).
  void _onViewerChanged(Post updated) {
    if (!mounted) {
      return;
    }
    final countChanged = updated.commentCount != _post?.commentCount;
    setState(() => _post = updated);
    if (countChanged) {
      _loadComments();
    }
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

  void _bumpCount(int delta) {
    final p = _post;
    if (p != null) {
      _post = p.copyWith(
        commentCount: (p.commentCount + delta).clamp(0, 1 << 30),
      );
    }
    ref
        .read(feedControllerProvider.notifier)
        .patchCommentCount(widget.postId, delta);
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
          postId: widget.postId,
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
          _bumpCount(1);
        });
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
      canReply: !(_post?.isClosed ?? false),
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
          await _loadComments();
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
      setState(() {
        final i = list.indexWhere((x) => x.id == c.id);
        if (i >= 0) {
          if (result == null) {
            list.removeAt(i);
            _bumpCount(-1);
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

  static const double _barHeight = 62;

  @override
  Widget build(BuildContext context) {
    final post = _post;

    return Scaffold(
      backgroundColor: Colors.white.surfaceTone,
      body: SafeArea(
        bottom: false,
        // Isi memenuhi layar; top bar dan input mengambang di atasnya.
        child: Stack(
          children: [
            Positioned.fill(
              child: post == null
                  ? Padding(
                      padding: const EdgeInsets.only(top: _barHeight),
                      child: _body(post),
                    )
                  : _body(post),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                  child: Container(
                    height: _barHeight,
                    color: Colors.white.withValues(alpha: 0.7).surfaceTone,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        const WtsBackButton(),
                        const SizedBox(width: 12),
                        Text(
                          'Postingan',
                          style: HomeText.s(22, weight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (post != null)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: SafeArea(top: false, child: _composer(post)),
              ),
          ],
        ),
      ),
    );
  }

  Widget _composer(Post post) {
    final user = ref.watch(authControllerProvider.select((s) => s.user));
    return CommentComposer(
      controller: _input,
      focusNode: _focus,
      initials: user?.initials ?? '?',
      avatarPath: user?.avatarPath,
      username: user?.username,
      closed: post.isClosed,
      sending: _sending,
      replyingTo: _replyTo?.authorLabel,
      editing: _editing != null,
      onSend: _send,
      onCancelMode: _cancelMode,
    );
  }

  Widget _body(Post? post) {
    if (post == null) {
      if (_postGone) {
        return EmptyState(
          mascot: EmptyMascots.post,
          title: 'Postingan Tidak Tersedia',
          message:
              'Postingan yang kamu cari mungkin sudah dihapus atau tidak ada.',
          actionLabel: 'Kembali ke beranda',
          onAction: () => context.go('/home'),
        );
      }
      if (_postError != null) {
        return SingleChildScrollView(
          child: FeedError(message: _postError!, onRetry: _load),
        );
      }
      return const SingleChildScrollView(child: PostCardSkeleton());
    }

    final comments = _comments;

    return ColoredBox(
      color: Colors.white.surfaceTone,
      child: RefreshIndicator(
        onRefresh: _load,
        edgeOffset: _barHeight,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.only(
            top: _barHeight,
            bottom: 100 + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            PostCard(
              post: post,
              expanded: true,
              rounded: false,
              onAuthorTap: post.authorUsername == null
                  ? null
                  : () => openAuthorProfile(context, post.authorUsername!),
              onTagTap: (tag) => openTagSearch(context, tag),
              onVote: _votePost,
              onSave: _savePost,
              onMenu: () => _menu(post),
              onImageTap: (i) => showImageViewer(
                context,
                images: post.images,
                initialIndex: i,
                post: post,
                onChanged: _onViewerChanged,
                onDeleted: () {
                  if (mounted) {
                    Navigator.of(context).pop();
                  }
                },
              ),
            ),
            Container(
              height: 1,
              decoration: BoxDecoration(color: Color(0xFFE9EDF6).surfaceTone),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 8, 6),
              child: Row(
                children: [
                  Text(
                    'Komentar${comments == null ? '' : ' ${comments.length}'}',
                    style: HomeText.s(16, weight: FontWeight.w700),
                  ),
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
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              child: _commentsSection(post, comments),
            ),
          ],
        ),
      ),
    );
  }

  Widget _commentsSection(Post post, List<Comment>? comments) {
    if (_commentsLoading && comments == null) {
      return Skeleton.list(count: 3);
    }
    if (_commentsError != null && comments == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          children: [
            Text(
              _commentsError!,
              textAlign: TextAlign.center,
              style: HomeText.s(14, color: HomeColors.danger.textTone),
            ),
            TextButton(
              onPressed: _loadComments,
              child: const Text('Coba lagi'),
            ),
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
              post.isClosed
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
      onReply: post.isClosed ? null : _startReply,
      onMenu: _commentMenu,
      onAuthorTap: (c) => openAuthorProfile(context, c.authorUsername ?? ''),
    );
  }
}
