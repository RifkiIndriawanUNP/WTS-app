import 'package:wts/shared/widgets/wts_viewer_bar.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wts/core/session/session.dart';
import 'package:wts/core/theme/home_ui.dart'
    show HomeAnchor, HomeColors, HomeMenuCard, HomeMenuItem, showHomePopover;
import 'package:wts/features/market/presentation/market_providers.dart';
import 'package:wts/features/moderation/domain/report.dart';
import 'package:wts/features/moderation/presentation/widgets/report_sheet.dart';
import 'package:wts/shared/widgets/app_icons.dart';
import 'package:wts/shared/widgets/glass_sheet.dart';
import 'package:wts/features/market/domain/product.dart';
import 'package:wts/shared/widgets/soft_ui.dart';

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
  final GlobalKey _moreKey = GlobalKey();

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

  /// Menu opsi foto, muncul di bawah tombol titik tiga.
  Future<void> _showOptions(WidgetRef ref) async {
    final button = _moreKey.currentContext;
    if (button == null) return;
    final product = widget.product;
    final saved = ref.read(savedProductIdsProvider).contains(product.id);
    final own = product.sellerId == ref.read(currentUserProvider).id;
    final items = <(String, IconData, String)>[
      (
        'save',
        saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
        saved ? 'Hapus favorit' : 'Favoritkan',
      ),
      ('copy', Icons.link_rounded, 'Salin tautan'),
      if (!own) ('report', Icons.flag_outlined, 'Laporkan'),
    ];
    final action = await showHomePopover<String>(
      button,
      anchor: HomeAnchor.rectOf(button),
      width: 220,
      menuHeight: items.length * 45.0 + 12,
      menu: Builder(
        builder: (ctx) => HomeMenuCard(
          children: [
            for (final (value, icon, label) in items)
              HomeMenuItem(
                icon: icon,
                label: label,
                color: value == 'report' ? HomeColors.danger : HomeColors.blue,
                labelColor: value == 'report'
                    ? HomeColors.danger
                    : Colors.black,
                divider: value != items.last.$1,
                onTap: () => Navigator.of(ctx).pop(value),
              ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case 'save':
        ref.read(savedProductIdsProvider.notifier).toggle(product.id);
      case 'copy':
        final messenger = ScaffoldMessenger.of(context);
        await Clipboard.setData(
          ClipboardData(text: 'wts://product/${product.id}'),
        );
        messenger.showSnackBar(glassSnackBar('Tautan produk disalin'));
      case 'report':
        final sent = await showReportSheet(
          context,
          target: ReportTarget.product,
          targetId: product.id,
        );
        if (sent && mounted) showReportSentSnack(context);
    }
  }

  @override
  Widget build(BuildContext context) {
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
            itemBuilder: (_, i) => Consumer(
              builder: (_, ref, _) => GestureDetector(
                onLongPress: () {
                  HapticFeedback.vibrate();
                  _showOptions(ref);
                },
                child: _ZoomablePhoto(
                  product: widget.product,
                  index: i,
                  onZoomChanged: _onZoomChanged,
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: WtsViewerBar(
              index: _index,
              total: widget.total,
              onClose: () => Navigator.of(context).maybePop(),
              trailing: Consumer(
                builder: (_, ref, _) => KeyedSubtree(
                  key: _moreKey,
                  child: WtsViewerButton(
                    icon: WtsIcons.ellipsis,
                    label: 'Opsi lainnya',
                    onTap: () => _showOptions(ref),
                  ),
                ),
              ),
            ),
          ),
        ],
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
      return Image.memory(
        p.photoBytesList[i],
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => placeholder(),
      );
    }
    if (i < p.imageUrls.length && p.imageUrls[i].isNotEmpty) {
      return Image.network(
        p.imageUrls[i],
        fit: BoxFit.contain,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return const Center(
            child: CircularProgressIndicator(color: Colors.white),
          );
        },
        errorBuilder: (_, _, _) => placeholder(),
      );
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
