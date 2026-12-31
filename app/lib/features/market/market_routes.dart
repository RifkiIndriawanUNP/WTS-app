import 'package:wts/shared/widgets/page_tag.dart';
import 'package:wts/shared/widgets/motion.dart';
import 'package:go_router/go_router.dart';
import 'package:wts/core/router/navigator_keys.dart';
import 'package:wts/features/market/presentation/create_product_page.dart';
import 'package:wts/features/market/presentation/favorites_page.dart';
import 'package:wts/features/market/presentation/market_page.dart';
import 'package:wts/features/market/presentation/market_providers.dart';
import 'package:wts/features/market/presentation/market_search_page.dart';
import 'package:wts/features/market/presentation/my_transactions_page.dart';
import 'package:wts/features/market/presentation/product_detail_page.dart';

/// Rute turunan tab /market (dipasang di bawah tab oleh `kAppTabs`).
final List<RouteBase> marketSubRoutes = [
  GoRoute(
    path: 'search',
    parentNavigatorKey: rootNavigatorKey,
    pageBuilder: (context, state) => risePage(
      state,
      MarketSearchPage(
        initialFilter: state.extra is MarketFilter
            ? state.extra as MarketFilter
            : null,
      ),
    ),
  ),
  GoRoute(
    path: 'favorites',
    parentNavigatorKey: rootNavigatorKey,
    pageBuilder: (context, state) => risePage(state, const FavoritesPage()),
  ),
  GoRoute(
    path: 'transactions',
    parentNavigatorKey: rootNavigatorKey,
    builder: (context, state) => const MyTransactionsPage(),
  ),
  GoRoute(
    path: 'new',
    parentNavigatorKey: rootNavigatorKey,
    builder: (context, state) => const CreateProductPage(),
  ),
  GoRoute(
    path: 'product/:id',
    parentNavigatorKey: rootNavigatorKey,
    pageBuilder: (context, state) => expandPage(
      state,
      PageTag(
        tag: 'product:${state.pathParameters['id']}',
        child: ProductDetailPage(productId: state.pathParameters['id']!),
      ),
    ),
  ),
];

/// Rute lengkap /market.
final List<RouteBase> marketRoutes = [
  GoRoute(
    path: '/market',
    builder: (context, state) => const MarketPage(),
    routes: marketSubRoutes,
  ),
];
