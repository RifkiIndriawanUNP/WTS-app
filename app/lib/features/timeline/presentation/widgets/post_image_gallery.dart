import 'package:wts/core/theme/dark_palette.dart';

import 'dart:io';

import 'package:wts/shared/widgets/liquid_glass.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Text;

import '../../../../core/theme/home_ui.dart';
import '../../domain/post.dart';

import 'package:wts/core/l10n/tr_text.dart';

const double kMinImageAspect = 4 / 5;
const double kMaxImageAspect = 16 / 9;

/// Rasio cadangan mendekati gambar referensi (~1.08).
const double kFallbackImageAspect = 1.08;

ImageProvider? _providerFor(PostImage image, {bool thumb = false}) {
  final path = thumb ? (image.thumbPath ?? image.path) : image.path;
  if (path == null) {
    return null;
  }
  if (kIsWeb || path.startsWith('http')) {
    return NetworkImage(path);
  }
  return FileImage(File(path));
}

class PostImageView extends StatelessWidget {
  const PostImageView({
    super.key,
    required this.image,
    this.fit = BoxFit.cover,
    this.preferThumb = false,
  });

  final PostImage image;
  final BoxFit fit;

  /// Pakai thumbnail bila ada (daftar/feed). Penampil layar penuh: false.
  final bool preferThumb;

  @override
  Widget build(BuildContext context) {
    const placeholder = HomeImagePlaceholder();
    final provider = _providerFor(image, thumb: preferThumb);
    if (provider == null) {
      return placeholder;
    }
    return Image(
      image: provider,
      fit: fit,
      errorBuilder: (c, e, s) => placeholder,
    );
  }
}

final Map<String, double> _aspectCache = <String, double>{};

class _AspectResolver extends StatefulWidget {
  const _AspectResolver({required this.image, required this.builder});

  final PostImage image;
  final Widget Function(BuildContext context, double? aspect) builder;

  @override
  State<_AspectResolver> createState() => _AspectResolverState();
}

class _AspectResolverState extends State<_AspectResolver> {
  double? _aspect;
  ImageStream? _stream;
  ImageStreamListener? _listener;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  @override
  void didUpdateWidget(covariant _AspectResolver old) {
    super.didUpdateWidget(old);
    if (old.image.path != widget.image.path) {
      _detach();
      _aspect = null;
      _resolve();
    }
  }

  void _resolve() {
    final img = widget.image;
    if (img.width != null && img.height != null && img.height! > 0) {
      _aspect = img.width! / img.height!;
      return;
    }
    final path = img.path;
    if (path == null) {
      return;
    }
    final cached = _aspectCache[path];
    if (cached != null) {
      _aspect = cached;
      return;
    }
    final provider = _providerFor(img);
    if (provider == null) {
      return;
    }
    final stream = provider.resolve(const ImageConfiguration());
    final listener = ImageStreamListener((info, _) {
      final a = info.image.width / info.image.height;
      _aspectCache[path] = a;
      if (mounted) {
        setState(() => _aspect = a);
      }
    }, onError: (_, _) {});
    _stream = stream;
    _listener = listener;
    stream.addListener(listener);
  }

  void _detach() {
    if (_listener != null) {
      _stream?.removeListener(_listener!);
    }
    _stream = null;
    _listener = null;
  }

  @override
  void dispose() {
    _detach();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _aspect);
}

class PostImageGallery extends StatefulWidget {
  const PostImageGallery({
    super.key,
    required this.images,
    this.onTap,
    this.onLongPress,
    this.borderRadius = 14,
    this.preferThumb = false,
  });

  /// Gambar ditahan: indeks, posisi di layar, dan rasio asli gambar.
  final void Function(int index, Rect rect, double aspect)? onLongPress;

  final List<PostImage> images;
  final ValueChanged<int>? onTap;
  final double borderRadius;
  final bool preferThumb;

  @override
  State<PostImageGallery> createState() => _PostImageGalleryState();
}

class _PostImageGalleryState extends State<PostImageGallery> {
  final PageController _controller = PageController();
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.images.length;

    return _AspectResolver(
      image: widget.images.first,
      builder: (context, natural) {
        final aspect = (natural ?? kFallbackImageAspect).clamp(
          kMinImageAspect,
          kMaxImageAspect,
        );
        return ClipRRect(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          child: AspectRatio(
            aspectRatio: aspect,
            child: Stack(
              fit: StackFit.expand,
              children: [
                PageView.builder(
                  controller: _controller,
                  itemCount: count,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (context, i) => Builder(
                    builder: (page) => GestureDetector(
                      onTap: widget.onTap == null
                          ? null
                          : () => widget.onTap!(i),
                      onLongPress: widget.onLongPress == null
                          ? null
                          : () {
                              final rect = HomeAnchor.rectOf(page);
                              if (rect == null) return;
                              final img = widget.images[i];
                              final w = img.width, h = img.height;
                              widget.onLongPress!(
                                i,
                                rect,
                                w != null && h != null && h > 0
                                    ? w / h
                                    : _aspectCache[img.path] ?? aspect,
                              );
                            },
                      child: PostImageView(
                        image: widget.images[i],
                        preferThumb: widget.preferThumb,
                      ),
                    ),
                  ),
                ),
                if (count > 1) ...[
                  Positioned(
                    top: 12,
                    right: 12,
                    child: IgnorePointer(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF334155)
                              .withValues(alpha: 0.1)
                              .surfaceTone,
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: Text(
                          '${_index + 1}/$count',
                          style: HomeText.s(
                            12,
                            weight: FontWeight.w600,
                            color: Colors.white.textTone,
                            height: 1.15,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 12,
                    left: 0,
                    right: 0,
                    child: IgnorePointer(
                      child: Center(
                        child: LiquidGlassDots(
                          count: count,
                          currentIndex: _index,
                          dotSize: 4, // bawaan 6
                          activeWidth: 12, // bawaan 20
                          gap: 4, // bawaan 6
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
