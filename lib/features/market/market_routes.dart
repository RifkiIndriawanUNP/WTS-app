import 'package:go_router/go_router.dart';
import 'package:wts/core/router/navigator_keys.dart';
import 'package:wts/features/market/presentation/buyer_chats_page.dart';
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
    builder: (context, state) => MarketSearchPage(
      initialFilter:
          state.extra is MarketFilter ? state.extra as MarketFilter : null,
    ),
  ),
  GoRoute(
    path: 'favorites',
    parentNavigatorKey: rootNavigatorKey,
    builder: (context, state) => const FavoritesPage(),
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
    path: 'edit/:id',
    parentNavigatorKey: rootNavigatorKey,
    builder: (context, state) =>
        CreateProductPage(editId: state.pathParameters['id']),
  ),
  GoRoute(
    path: 'product/:id/chats',
    parentNavigatorKey: rootNavigatorKey,
    builder: (context, state) =>
        BuyerChatsPage(productId: state.pathParameters['id']!),
  ),
  GoRoute(
    path: 'product/:id',
    parentNavigatorKey: rootNavigatorKey,
    builder: (context, state) =>
        ProductDetailPage(productId: state.pathParameters['id']!),
  ),
];

/// Rute lengkap /market untuk pratinjau fitur sendirian (`runFeaturePreview`).
final List<RouteBase> marketRoutes = [
  GoRoute(
    path: '/market',
    builder: (context, state) => const MarketPage(),
    routes: marketSubRoutes,
  ),
];
