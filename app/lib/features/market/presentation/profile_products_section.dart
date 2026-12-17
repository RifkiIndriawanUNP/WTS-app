import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wts/core/theme/app_colors.dart';
import 'package:wts/features/market/presentation/market_providers.dart';
import 'package:wts/shared/widgets/soft_ui.dart';
import 'package:wts/features/market/presentation/product_card.dart';
import 'package:wts/shared/models/app_user.dart';
import 'package:wts/shared/widgets/app_icons.dart';

/// Isi tab "Barang" di Profil: barang aktif milik [username] dari Market
/// (penjual yang sama dengan penulis di Home).
class ProfileProductsSection extends ConsumerWidget {
  const ProfileProductsSection({
    super.key,
    required this.username,
    required this.own,
  });

  final String username;
  final bool own;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(productsProvider);
    return async.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2.4)),
      ),
      error: (e, _) => _Note(
        title: 'Gagal memuat barang',
        message: 'Coba buka lagi sebentar lagi.',
        action: 'Coba lagi',
        onAction: () => ref.invalidate(productsProvider),
      ),
      data: (all) {
        final list = [
          for (final p in all)
            if (userById(p.sellerId).username == username) p,
        ];
        if (list.isEmpty) {
          return _Note(
            title: 'Belum ada produk',
            message: own
                ? 'Barang yang kamu jual akan tampil di sini.'
                : '@$username belum menjual barang.',
            action: own ? 'Jual barang' : null,
            onAction: own ? () => context.push('/market/new') : null,
          );
        }
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: list.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              mainAxisExtent: kCardExtentPlain,
            ),
            itemBuilder: (context, i) => ProductCard(
              product: list[i],
              onTap: () => context.push('/market/product/${list[i].id}'),
            ),
          ),
        );
      },
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({
    required this.title,
    required this.message,
    this.action,
    this.onAction,
  });

  final String title;
  final String message;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 36, 28, 28),
      child: Column(
        children: [
          const AppIcon(FeatureIcons.store, size: 40, color: MC.slate),
          const SizedBox(height: 12),
          Text(
            title,
            style: mt(size: 15, weight: FontWeight.w800, color: AppColors.ink),
          ),
          const SizedBox(height: 4),
          Text(
            message,
            textAlign: TextAlign.center,
            style: mt(size: 12.5, weight: FontWeight.w500, color: MC.slate),
          ),
          if (action != null && onAction != null) ...[
            const SizedBox(height: 14),
            TextButton(onPressed: onAction, child: Text(action!)),
          ],
        ],
      ),
    );
  }
}
