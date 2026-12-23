import 'package:wts/core/theme/dark_filter.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:wts/features/market/domain/product.dart';
import 'package:wts/shared/widgets/app_icons.dart';
import 'package:wts/shared/widgets/soft_ui.dart';
import 'package:wts/core/l10n/tr_text.dart';

/// Tag Hero untuk foto ke-[index] produk [productId] (dipakai detail + viewer).
String productPhotoHeroTag(String productId, int index) =>
    'product-photo-$productId-$index';

/// Buka foto produk layar penuh: geser antar foto, cubit/ketuk dua kali untuk
/// zoom, tombol X atau tombol kembali untuk keluar.
Future<void> showProductImageViewer(
  BuildContext context, {
  required Product product,
  required int initialIndex,
  required int total,
}) {
  return Navigator.of(context, rootNavigator: true).push<void>(
    PageRouteBuilder<void>(
      opaque: false,
      barrierColor: Colors.black,
      transitionDuration: const Duration(milliseconds: 220),
      reverseTransitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (_, _, _) => _ProductImageViewer(
        product: product,
        initialIndex: initialIndex,
        total: total,
      ),
      transitionsBuilder: (_, anim, _, child) =>
          FadeTransition(opacity: anim, child: child),
    ),
  );
}

class _ProductImageViewer extends StatefulWidget {
  const _ProductImageViewer({
    required this.product,
    required this.initialIndex,
    required this.total,
  });

  final Product product;
  final int initialIndex;
  final int total;

  @override
  State<_ProductImageViewer> createState() => _ProductImageViewerState();
}

class _ProductImageViewerState extends State<_ProductImageViewer> {
  late final PageController _pageController;
  late int _index;
  bool _zoomed = false;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onZoomChanged(bool zoomed) {
    if (zoomed == _zoomed) return;
    setState(() => _zoomed = zoomed);
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          PageView.builder(
            controller: _pageController,
            itemCount: widget.total,
            // Saat foto di-zoom, geser dipakai untuk menggeser foto, bukan pindah halaman.
            physics: _zoomed
                ? const NeverScrollableScrollPhysics()
                : const PageScrollPhysics(),
            onPageChanged: (i) => setState(() {
              _index = i;
              _zoomed = false;
            }),
            itemBuilder: (_, i) => _ZoomablePhoto(
              product: widget.product,
              index: i,
              onZoomChanged: _onZoomChanged,
            ),
          ),
          Positioned(
            left: 12,
            right: 12,
            top: top + 8,
            child: Row(
              children: [
                _CircleButton(
                  icon: FeatureIcons.close,
                  onTap: () => Navigator.of(context).maybePop(),
                ),
                const Spacer(),
                if (widget.total > 1)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .16),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      '${_index + 1}/${widget.total}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  const _CircleButton({required this.icon, required this.onTap});

  final WtsIcon icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .16),
          shape: BoxShape.circle,
        ),
        child: AppIcon(icon, color: Colors.white, size: 24),
      ),
    );
  }
}

/// Satu foto yang bisa dicubit (zoom hingga 4x), digeser, dan di-zoom dengan
/// ketuk dua kali.
class _ZoomablePhoto extends StatefulWidget {
  const _ZoomablePhoto({
    required this.product,
    required this.index,
    required this.onZoomChanged,
  });

  final Product product;
  final int index;
  final ValueChanged<bool> onZoomChanged;

  @override
  State<_ZoomablePhoto> createState() => _ZoomablePhotoState();
}

class _ZoomablePhotoState extends State<_ZoomablePhoto> {
  final _controller = TransformationController();
  Offset _doubleTapAt = Offset.zero;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_notify);
  }

  @override
  void dispose() {
    _controller.removeListener(_notify);
    _controller.dispose();
    super.dispose();
  }

  void _notify() =>
      widget.onZoomChanged(_controller.value.getMaxScaleOnAxis() > 1.02);

  void _toggleZoom() {
    if (_controller.value.getMaxScaleOnAxis() > 1.02) {
      _controller.value = Matrix4.identity();
    } else {
      const scale = 2.5;
      final p = _doubleTapAt;
      _controller.value = Matrix4.identity()
        ..translateByDouble(-p.dx * (scale - 1), -p.dy * (scale - 1), 0, 1)
        ..scaleByDouble(scale, scale, 1, 1);
    }
  }

  Widget _image() {
    final p = widget.product;
    final i = widget.index;
    Widget placeholder() => const PeachPlaceholder(circle: 96, iconSize: 40);
    if (i < p.photoBytesList.length) {
      return Undarken(child: Image.memory(
        p.photoBytesList[i],
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => placeholder(),
      ));
    }
    if (i < p.imageUrls.length && p.imageUrls[i].isNotEmpty) {
      return Undarken(child: Image.network(
        p.imageUrls[i],
        fit: BoxFit.contain,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return const Center(
            child: CircularProgressIndicator(color: Colors.white),
          );
        },
        errorBuilder: (_, _, _) => placeholder(),
      ));
    }
    return AspectRatio(aspectRatio: 1, child: placeholder());
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onDoubleTapDown: (d) => _doubleTapAt = d.localPosition,
      onDoubleTap: _toggleZoom,
      child: InteractiveViewer(
        transformationController: _controller,
        minScale: 1,
        maxScale: 4,
        child: SizedBox.expand(
          child: Hero(
            tag: productPhotoHeroTag(widget.product.id, widget.index),
            child: Center(child: _image()),
          ),
        ),
      ),
    );
  }
}
