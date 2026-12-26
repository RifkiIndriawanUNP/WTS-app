import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/home_ui.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/utils/image_downloader.dart';
import '../../data/post_repository.dart';
import '../../domain/post.dart';
import '../providers/feed_providers.dart';
import 'post_actions.dart';
import 'post_comments_sheet.dart';
import 'post_image_gallery.dart';
import '../../../../shared/widgets/app_icons.dart';

/// Penampil gambar layar penuh ala media sosial: latar hitam, ukuran asli
/// (tidak dipotong), geser antar gambar, cubit / ketuk dua kali untuk
/// memperbesar, ketuk sekali untuk menyembunyikan kontrol, tarik ke bawah
/// untuk menutup.
///
/// Bila [post] diberikan, penampil juga menampilkan panel info di bawah
/// (penulis, caption, suara, komentar, simpan) serta tombol titik tiga di
/// atas. Aksinya berjalan lewat [feedControllerProvider]; hasil terbaru
/// dilaporkan lewat [onChanged], dan [onDeleted] dipanggil setelah postingan
/// dihapus dari menu (penampil sudah menutup dirinya).
Future<void> showImageViewer(
  BuildContext context, {
  required List<PostImage> images,
  int initialIndex = 0,
  Post? post,
  ValueChanged<Post>? onChanged,
  VoidCallback? onDeleted,
}) {
  return Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder<void>(
      opaque: false,
      barrierColor: Colors.transparent,
      pageBuilder: (context, animation, secondary) => ImageViewer(
        images: images,
        initialIndex: initialIndex,
        post: post,
        onChanged: onChanged,
        onDeleted: onDeleted,
      ),
      transitionsBuilder: (context, animation, secondary, child) =>
          FadeTransition(opacity: animation, child: child),
    ),
  );
}

class ImageViewer extends ConsumerStatefulWidget {
  const ImageViewer({
    super.key,
    required this.images,
    this.initialIndex = 0,
    this.post,
    this.onChanged,
    this.onDeleted,
  });

  final List<PostImage> images;
  final int initialIndex;
  final Post? post;
  final ValueChanged<Post>? onChanged;
  final VoidCallback? onDeleted;

  @override
  ConsumerState<ImageViewer> createState() => _ImageViewerState();
}

class _ImageViewerState extends ConsumerState<ImageViewer> {
  late final PageController _controller = PageController(
    initialPage: widget.initialIndex,
  );
  late int _index = widget.initialIndex;
  late Post? _post = widget.post;
  bool _chrome = true;
  bool _zoomed = false;
  bool _captionOpen = false;
  double _dragY = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _close() => Navigator.of(context).pop();

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _download() async {
    final path = widget.images[_index].path;
    if (path == null) {
      return;
    }
    _snack('Mengunduh…');
    final message = await ImageDownloader.save(path, fileName: 'wts');
    if (mounted) {
      _snack(message);
    }
  }

  void _publish(Post p) {
    widget.onChanged?.call(p);
    if (mounted) {
      setState(() => _post = p);
    }
  }

  Future<void> _vote(int direction) async {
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
      _publish(server);
    } on PostException catch (e) {
      if (mounted) {
        setState(() => _post = before);
        _snack(e.message);
      }
    }
  }

  Future<void> _save() async {
    final before = _post;
    if (before == null) {
      return;
    }
    setState(() => _post = before.copyWith(isSaved: !before.isSaved));
    try {
      final result = await ref
          .read(feedControllerProvider.notifier)
          .toggleSave(before);
      _publish(result);
    } on PostException catch (e) {
      if (mounted) {
        setState(() => _post = before);
        _snack(e.message);
      }
    }
  }

  void _openComments() {
    final p = _post;
    if (p == null) {
      return;
    }
    showPostCommentsSheet(
      context,
      post: p,
      onCountDelta: (delta) {
        final cur = _post;
        if (cur == null) {
          return;
        }
        _publish(
          cur.copyWith(
            commentCount: (cur.commentCount + delta).clamp(0, 1 << 30),
          ),
        );
      },
    );
  }

  Future<void> _menu(Post post) async {
    final result = await showPostActions(context, ref, post);
    if (!mounted) {
      return;
    }
    switch (result.outcome) {
      case PostActionOutcome.deleted:
        final done = widget.onDeleted;
        Navigator.of(context).pop();
        done?.call();
      case PostActionOutcome.edited:
      case PostActionOutcome.closed:
        if (result.post != null) {
          _publish(result.post!);
        }
      case PostActionOutcome.reported:
      case PostActionOutcome.none:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.images.length;
    final fade = (1 - (_dragY.abs() / 400)).clamp(0.3, 1.0);
    final post = _post;

    return Scaffold(
      backgroundColor: Colors.black.withValues(alpha: fade),
      body: Stack(
        children: [
          // Gambar memenuhi layar; info di bawah hanya menumpang di atasnya.
          Positioned.fill(
            child: GestureDetector(
              onTap: () => setState(() => _chrome = !_chrome),
              onVerticalDragUpdate: _zoomed
                  ? null
                  : (d) => setState(() => _dragY += d.delta.dy),
              onVerticalDragEnd: _zoomed
                  ? null
                  : (d) {
                      if (_dragY.abs() > 120 ||
                          (d.primaryVelocity ?? 0).abs() > 900) {
                        _close();
                      } else {
                        setState(() => _dragY = 0);
                      }
                    },
              child: Transform.translate(
                offset: Offset(0, _dragY),
                child: PageView.builder(
                  controller: _controller,
                  itemCount: count,
                  physics: _zoomed
                      ? const NeverScrollableScrollPhysics()
                      : const PageScrollPhysics(),
                  onPageChanged: (i) => setState(() {
                    _index = i;
                    _zoomed = false;
                  }),
                  itemBuilder: (context, i) => _ZoomPage(
                    image: widget.images[i],
                    onZoomChanged: (z) {
                      if (z != _zoomed) {
                        setState(() => _zoomed = z);
                      }
                    },
                  ),
                ),
              ),
            ),
          ),
          // Bilah atas: keluar, penanda halaman, titik tiga.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 150),
              opacity: _chrome ? 1 : 0,
              child: IgnorePointer(
                ignoring: !_chrome,
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                    child: Row(
                      children: [
                        HomeCircleButton(
                          icon: Icons.close_rounded,
                          iconSize: 24,
                          size: 44,
                          tooltip: 'Tutup',
                          onTap: _close,
                        ),
                        const Spacer(),
                        if (count > 1)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              borderRadius: BorderRadius.circular(100),
                            ),
                            child: Text(
                              '${_index + 1}/$count',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        if (widget.images[_index].path != null) ...[
                          const SizedBox(width: 10),
                          HomeCircleButton(
                            icon: Icons.download_rounded,
                            iconSize: 24,
                            size: 44,
                            tooltip: 'Unduh gambar',
                            onTap: _download,
                          ),
                        ],
                        if (post != null) ...[
                          const SizedBox(width: 10),
                          Builder(
                            builder: (btnContext) => HomeCircleButton(
                              icon: Icons.more_horiz_rounded,
                              iconSize: 24,
                              size: 44,
                              tooltip: 'Menu postingan',
                              onTap: () {
                                HomeAnchor.mark(btnContext);
                                _menu(post);
                              },
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Info di bawah: tanpa kartu, hanya foto profil, teks, dan ikon
          // putih di atas gradien gelap tipis agar tetap terbaca.
          if (post != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 150),
                opacity: _chrome ? fade : 0,
                child: IgnorePointer(
                  ignoring: !_chrome,
                  child: _ViewerInfo(
                    post: post,
                    captionOpen: _captionOpen,
                    onToggleCaption: () =>
                        setState(() => _captionOpen = !_captionOpen),
                    onVote: _vote,
                    onComment: _openComments,
                    onSave: _save,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Warna aksi aktif yang cukup terang di atas latar gelap.
const Color _upOnDark = Color(0xFF8BAEFF);
const Color _downOnDark = Color(0xFFFF9A9A);

/// Info postingan di dasar penampil: penulis, caption, suara, komentar,
/// simpan. Tanpa kartu; teks dan ikon putih di atas gradien gelap.
class _ViewerInfo extends StatelessWidget {
  const _ViewerInfo({
    required this.post,
    required this.captionOpen,
    required this.onToggleCaption,
    required this.onVote,
    required this.onComment,
    required this.onSave,
  });

  final Post post;
  final bool captionOpen;
  final VoidCallback onToggleCaption;
  final ValueChanged<int> onVote;
  final VoidCallback onComment;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final maxCaption = MediaQuery.sizeOf(context).height * 0.3;
    final up = post.myVote == 1;
    final down = post.myVote == -1;
    final scoreColor = up ? _upOnDark : (down ? _downOnDark : Colors.white);

    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x00000000), Color(0xB3000000), Color(0xE6000000)],
          stops: [0, 0.45, 1],
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 56, 8, 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  HomeAvatar(
                    initials: post.authorInitials,
                    imagePath: post.authorAvatar,
                    anonymous: post.isAnonymous,
                    username: post.authorUsername,
                    size: 38,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                post.authorLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: HomeText.s(
                                  15,
                                  weight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            if (post.isOfficial) ...[
                              const SizedBox(width: 4),
                              const WIcon(
                                Icons.verified_rounded,
                                size: 15,
                                color: _upOnDark,
                              ),
                            ],
                          ],
                        ),
                        Text(
                          [
                            if (post.authorProdi != null) post.authorProdi!,
                            Fmt.ago(post.createdAt, now: now),
                            if (post.isEdited) 'Diedit',
                          ].join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: HomeText.s(
                            12.5,
                            color: Colors.white.withValues(alpha: 0.72),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: _CaptionText(
                  post: post,
                  open: captionOpen,
                  onToggle: onToggleCaption,
                  maxHeight: maxCaption,
                ),
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  _InfoAction(
                    icon: Icons.arrow_upward_rounded,
                    color: up ? _upOnDark : Colors.white,
                    tooltip: 'Upvote',
                    onTap: () => onVote(1),
                  ),
                  Text(
                    Fmt.count(post.score),
                    style: HomeText.s(
                      15,
                      weight: FontWeight.w700,
                      color: scoreColor,
                    ),
                  ),
                  _InfoAction(
                    icon: Icons.arrow_downward_rounded,
                    color: down ? _downOnDark : Colors.white,
                    tooltip: 'Downvote',
                    onTap: () => onVote(-1),
                  ),
                  const SizedBox(width: 10),
                  _InfoAction(
                    icon: Icons.chat_bubble_outline_rounded,
                    color: Colors.white,
                    tooltip: 'Komentar',
                    label: Fmt.count(post.commentCount),
                    onTap: onComment,
                  ),
                  const Spacer(),
                  _InfoAction(
                    icon: post.isSaved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    color: post.isSaved ? _upOnDark : Colors.white,
                    tooltip: post.isSaved ? 'Hapus dari simpanan' : 'Simpan',
                    iconSize: 26,
                    onTap: onSave,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ikon (dengan angka opsional) tanpa latar, area ketuk minimal 44.
class _InfoAction extends StatelessWidget {
  const _InfoAction({
    required this.icon,
    required this.color,
    required this.tooltip,
    required this.onTap,
    this.label,
    this.iconSize = 23,
  });

  final IconData icon;
  final Color color;
  final String tooltip;
  final VoidCallback onTap;
  final String? label;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tooltip,
      child: InkResponse(
        onTap: onTap,
        radius: 24,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              WIcon(icon, size: iconSize, color: color),
              if (label != null) ...[
                const SizedBox(width: 6),
                Text(
                  label!,
                  style: HomeText.s(
                    15,
                    weight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 6),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Caption: 3 baris, lalu "Selengkapnya" bila lebih panjang. Saat dibuka,
/// teks bisa digulir di dalam batas tinggi [maxHeight].
class _CaptionText extends StatelessWidget {
  const _CaptionText({
    required this.post,
    required this.open,
    required this.onToggle,
    required this.maxHeight,
  });

  final Post post;
  final bool open;
  final VoidCallback onToggle;
  final double maxHeight;

  static const int _collapsedLines = 3;

  @override
  Widget build(BuildContext context) {
    final parts = post.parts;
    final base = HomeText.s(14.5, height: 1.4, color: Colors.white);
    final span = TextSpan(
      style: base,
      children: [
        if (parts.title != null)
          TextSpan(
            text: '${parts.title}\n',
            style: base.copyWith(fontWeight: FontWeight.w700),
          ),
        TextSpan(text: parts.body),
      ],
    );

    return LayoutBuilder(
      builder: (context, c) {
        final probe = TextPainter(
          text: span,
          maxLines: _collapsedLines,
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: c.maxWidth);
        final overflow = probe.didExceedMaxLines;
        probe.dispose();

        final text = Text.rich(
          span,
          maxLines: open ? null : _collapsedLines,
          overflow: open ? TextOverflow.clip : TextOverflow.ellipsis,
        );
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (open)
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: maxHeight),
                child: SingleChildScrollView(child: text),
              )
            else
              text,
            if (overflow)
              InkWell(
                onTap: onToggle,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    open ? 'Lebih sedikit' : 'Selengkapnya',
                    style: HomeText.s(
                      13,
                      weight: FontWeight.w700,
                      color: Colors.white.withValues(alpha: 0.72),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ZoomPage extends StatefulWidget {
  const _ZoomPage({required this.image, required this.onZoomChanged});

  final PostImage image;
  final ValueChanged<bool> onZoomChanged;

  @override
  State<_ZoomPage> createState() => _ZoomPageState();
}

class _ZoomPageState extends State<_ZoomPage>
    with SingleTickerProviderStateMixin {
  final TransformationController _tc = TransformationController();
  Offset _doubleTapAt = Offset.zero;

  @override
  void dispose() {
    _tc.dispose();
    super.dispose();
  }

  void _toggleZoom() {
    final zoomed = _tc.value.getMaxScaleOnAxis() > 1.05;
    if (zoomed) {
      _tc.value = Matrix4.identity();
    } else {
      const scale = 2.5;
      final p = _doubleTapAt;
      // ignore: deprecated_member_use
      _tc.value = Matrix4.identity()
        // ignore: deprecated_member_use
        ..translate(-p.dx * (scale - 1), -p.dy * (scale - 1))
        // ignore: deprecated_member_use
        ..scale(scale);
    }
    widget.onZoomChanged(!zoomed);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onDoubleTapDown: (d) => _doubleTapAt = d.localPosition,
      onDoubleTap: _toggleZoom,
      child: InteractiveViewer(
        transformationController: _tc,
        minScale: 1,
        maxScale: 5,
        onInteractionEnd: (_) =>
            widget.onZoomChanged(_tc.value.getMaxScaleOnAxis() > 1.05),
        child: SizedBox.expand(
          child: widget.image.path == null
              ? Center(
                  child: AspectRatio(
                    aspectRatio: 4 / 3,
                    child: PostImageView(image: widget.image),
                  ),
                )
              : PostImageView(image: widget.image, fit: BoxFit.contain),
        ),
      ),
    );
  }
}
