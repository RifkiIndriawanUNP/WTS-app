import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/home_ui.dart';
import '../../domain/post.dart';

/// Batas rasio gambar di kartu: paling tinggi 4:5, paling pendek 16:9.
const double kMinImageAspect = 4 / 5;
const double kMaxImageAspect = 16 / 9;

/// Rasio cadangan (gambar contoh / ukuran belum diketahui).
const double kFallbackImageAspect = 16 / 10;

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

/// Satu gambar postingan. Tanpa path = gambar contoh (gradien + ikon gambar).
/// Path http = jaringan; path lain = file lokal (Android) / blob (web).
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

/// Rasio asli gambar (lebar/tinggi). Memakai width/height dari model bila ada;
/// bila tidak, dibaca dari gambarnya sendiri. Mengembalikan null saat belum
/// diketahui.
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

/// Galeri di kartu. Tinggi mengikuti rasio foto pertama (dibatasi 4:5 sampai
/// 16:9). Beberapa gambar bisa digeser, dengan penanda "1/3" dan titik.
/// Ketuk gambar untuk membuka penampil layar penuh (ukuran asli).
class PostImageGallery extends StatefulWidget {
  const PostImageGallery({
    super.key,
    required this.images,
    this.onTap,
    this.preferThumb = false,
  });

  final List<PostImage> images;
  final ValueChanged<int>? onTap;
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
        return AspectRatio(
          aspectRatio: aspect,
          child: Stack(
            fit: StackFit.expand,
            children: [
              PageView.builder(
                controller: _controller,
                itemCount: count,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (context, i) => GestureDetector(
                  onTap: widget.onTap == null ? null : () => widget.onTap!(i),
                  child: PostImageView(
                    image: widget.images[i],
                    preferThumb: widget.preferThumb,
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
                        color: const Color(0xFF475569).withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Text(
                        '${_index + 1}/$count',
                        style: HomeText.s(
                          12,
                          weight: FontWeight.w600,
                          color: Colors.white,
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
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < count; i++)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: i == _index ? 24 : 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(
                                alpha: i == _index ? 0.95 : 0.6,
                              ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
