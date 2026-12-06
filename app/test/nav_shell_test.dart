import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wts/core/router/app_router.dart';
import 'package:wts/core/router/app_tabs.dart';
import 'package:wts/core/router/main_shell.dart';
import 'package:wts/core/router/nav_collapse.dart';

Widget _app() => ProviderScope(
  child: MaterialApp.router(
    routerConfig: buildAppRouter(initialLocation: AppRoutes.market),
  ),
);

void main() {
  testWidgets('kerangka 5 tab: Market asli tampil di navbar penuh', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app());
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(MainShell), findsOneWidget);
    expect(find.text('WTS Market'), findsOneWidget);
    final size = tester.getSize(find.byType(GlassNavBar));
    expect(size.height, kNavHeight);
    expect(size.width, greaterThan(kNavCircle));
  });

  testWidgets('navbar menyusut jadi lingkaran lalu membesar lagi', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(MainShell)),
    );

    container.read(navCollapsedProvider.notifier).set(true);
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(GlassNavBar)), const Size(kNavCircle, kNavCircle));

    // Ketuk lingkaran = membesar lagi.
    await tester.tap(find.byType(GlassNavBar));
    await tester.pumpAndSettle();
    expect(container.read(navCollapsedProvider), isFalse);
    expect(tester.getSize(find.byType(GlassNavBar)).height, kNavHeight);
  });

  test('NavCollapsedNotifier tidak memicu perubahan bila nilai sama', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    var changes = 0;
    container.listen(navCollapsedProvider, (_, _) => changes++);
    final n = container.read(navCollapsedProvider.notifier);
    n.set(false);
    n.set(true);
    n.set(true);
    expect(changes, 1);
  });

  testWidgets('tombol aksi turun saat navbar menyusut', (tester) async {
    late double expanded;
    late double collapsed;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            expanded = navFabBottom(context, collapsed: false);
            collapsed = navFabBottom(context, collapsed: true);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(collapsed, lessThan(expanded));
  });
}
