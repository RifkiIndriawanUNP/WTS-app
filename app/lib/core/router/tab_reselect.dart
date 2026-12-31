import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Sinyal "ikon tab yang sedang aktif diketuk lagi" dari navbar.
/// [tick] selalu naik supaya ketukan berulang di tab yang sama tetap terkirim.
class TabReselect extends Notifier<({int tab, int tick})> {
  @override
  ({int tab, int tick}) build() => (tab: -1, tick: 0);

  void fire(int tab) => state = (tab: tab, tick: state.tick + 1);
}

final tabReselectProvider = NotifierProvider<TabReselect, ({int tab, int tick})>(
  TabReselect.new,
);

const Duration _kToTopDuration = Duration(milliseconds: 350);

/// Gulir [controller] ke paling atas; selesai setelah animasinya selesai.
Future<void> scrollToTop(ScrollController controller) async {
  if (!controller.hasClients || controller.offset <= 0) return;
  await controller.animateTo(
    0,
    duration: _kToTopDuration,
    curve: Curves.easeOutCubic,
  );
}

/// Untuk tab yang cukup digulir ke atas (tanpa refresh): semua daftar vertikal
/// di dalam [child] digulir saat tab [tab] diketuk ulang, jadi halamannya
/// tidak perlu menyiapkan ScrollController sendiri.
class ScrollTopOnReselect extends ConsumerWidget {
  const ScrollTopOnReselect({
    super.key,
    required this.tab,
    required this.child,
  });

  final int tab;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(tabReselectProvider, (_, next) {
      if (next.tab != tab) return;
      void visit(Element element) {
        if (element is StatefulElement && element.state is ScrollableState) {
          final position = (element.state as ScrollableState).position;
          if (position.axis == Axis.vertical && position.pixels > 0) {
            position.animateTo(
              0,
              duration: _kToTopDuration,
              curve: Curves.easeOutCubic,
            );
          }
        }
        element.visitChildren(visit);
      }

      context.visitChildElements(visit);
    });
    return child;
  }
}
