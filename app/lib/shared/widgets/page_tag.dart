import 'package:flutter/material.dart';

/// Menandai halaman agar tidak ditumpuk dua kali. Bila halaman yang sama
/// sudah ada di bawah, kembali ke sana alih-alih membuka yang baru.
class PageTag extends StatefulWidget {
  const PageTag({super.key, required this.tag, required this.child});

  final String tag;
  final Widget child;

  static final List<_PageTagState> _open = [];

  /// true = halaman [tag] ditemukan dan sudah kembali ke sana.
  static bool backTo(BuildContext context, String tag) {
    final navigator = Navigator.of(context, rootNavigator: true);
    for (final page in _open.reversed) {
      final route = page._route;
      if (page.widget.tag == tag &&
          route != null &&
          route.isActive &&
          route.navigator == navigator) {
        navigator.popUntil((r) => r == route);
        return true;
      }
    }
    return false;
  }

  @override
  State<PageTag> createState() => _PageTagState();
}

class _PageTagState extends State<PageTag> {
  ModalRoute<Object?>? _route;

  @override
  void initState() {
    super.initState();
    PageTag._open.add(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route = ModalRoute.of(context);
  }

  @override
  void dispose() {
    PageTag._open.remove(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
