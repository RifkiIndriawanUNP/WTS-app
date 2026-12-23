import 'package:flutter/material.dart' hide Text;
import 'package:wts/core/theme/dark_filter.dart';
import 'package:wts/shared/widgets/common_widgets.dart' show EmptyMascots;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wts/core/theme/app_colors.dart';
import 'package:wts/core/utils/guard.dart';
import 'package:wts/features/market/domain/product.dart';
import 'package:wts/features/market/presentation/market_providers.dart';
import 'package:wts/shared/widgets/dialogs.dart';
import 'package:wts/shared/widgets/wts_menu.dart';
import 'package:wts/shared/widgets/soft_ui.dart';
import 'package:wts/features/market/presentation/product_card.dart';
import 'package:wts/shared/models/app_user.dart';
import 'package:wts/shared/widgets/app_icons.dart';
import 'package:wts/core/l10n/tr_text.dart';

/// Isi tab "Barang" di Profil: barang milik [username] dari Market
/// (penjual yang sama dengan penulis di Home). Pemilik melihat filter status
/// (Semua / Dijual / Dipesan / Terjual) dan menu titik tiga di tiap kartu.
class ProfileProductsSection extends ConsumerStatefulWidget {
  const ProfileProductsSection({
    super.key,
    required this.username,
    required this.own,
  });

  final String username;
  final bool own;

  @override
  ConsumerState<ProfileProductsSection> createState() =>
      _ProfileProductsSectionState();
}

class _ProfileProductsSectionState
    extends ConsumerState<ProfileProductsSection> {
  /// 0 Semua, 1 Dijual, 2 Dipesan, 3 Terjual.
  int _filter = 0;

  bool _match(Product p) {
    switch (_filter) {
      case 1:
        return p.status == ProductStatus.available;
      case 2:
        return p.status == ProductStatus.booked;
      case 3:
        return p.status == ProductStatus.sold;
      default:
        return true;
    }
  }

  Future<void> _menu(BuildContext btnContext, Product p) async {
    final v = await showWtsMenu<String>(
      btnContext,
      items: const [
        WtsMenuItem(
          value: 'edit',
          icon: Icons.edit_outlined,
          label: 'Edit detail produk',
        ),
        WtsMenuItem(
          value: 'delete',
          icon: Icons.delete_outline_rounded,
          label: 'Hapus produk',
          tone: WtsMenuTone.danger,
        ),
      ],
    );
    if (v == null || !mounted) return;
    if (v == 'edit') {
      context.push('/market/edit/${p.id}');
      return;
    }
    final ok = await confirmDialog(
      context,
      title: 'Hapus produk?',
      message: 'Produk akan dihapus dan chat terkait ditutup.',
      confirmLabel: 'Hapus',
      destructive: true,
    );
    if (!ok || !mounted) return;
    final done = await guarded(context, () async {
      await ref.read(marketRepositoryProvider).deleteProduct(p.id);
      return true;
    });
    if (done == true && mounted) showSnack(context, 'Produk dihapus.');
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(productsProvider);
    return async.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2.4)),
      ),
      error: (e, _) => _Note(
        mascot: EmptyMascots.offline,
        title: 'Gagal memuat barang',
        message: 'Coba buka lagi sebentar lagi.',
        action: 'Coba lagi',
        onAction: () => ref.invalidate(productsProvider),
      ),
      data: (all) {
        final mine = [
          for (final p in all)
            if (userById(p.sellerId).username == widget.username) p,
        ];
        final list = widget.own ? mine.where(_match).toList() : mine;
        final chips = ['Semua ${mine.length}', 'Dijual', 'Dipesan', 'Terjual'];
        return Column(
          children: [
            if (widget.own && mine.isNotEmpty)
              SizedBox(
                height: 54,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                  children: [
                    for (var i = 0; i < chips.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: ChoicePill(
                          label: chips[i],
                          selected: _filter == i,
                          filled: true,
                          shadow: true,
                          horizontal: 16,
                          height: 38,
                          onTap: () => setState(() => _filter = i),
                        ),
                      ),
                  ],
                ),
              ),
            if (mine.isEmpty)
              _Note(
                mascot: EmptyMascots.product,
                title: 'Belum ada produk',
                message: widget.own
                    ? 'Barang yang kamu jual akan tampil di sini.'
                    : '@${widget.username} belum menjual barang.',
                action: widget.own ? 'Jual barang' : null,
                onAction: widget.own ? () => context.push('/market/new') : null,
              )
            else if (list.isEmpty)
              const _Note(
                mascot: EmptyMascots.search,
                title: 'Tidak ada barang',
                message: 'Belum ada barang dengan status ini.',
              )
            else
              Padding(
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
                  itemBuilder: (context, i) {
                    final p = list[i];
                    final card = ProductCard(
                      product: p,
                      onTap: () => context.push('/market/product/${p.id}'),
                    );
                    if (!widget.own) return card;
                    return Stack(
                      children: [
                        Positioned.fill(child: card),
                        Positioned(
                          right: 8,
                          top: 8,
                          child: Builder(
                            builder: (btn) => GestureDetector(
                              onTap: () => _menu(btn, p),
                              child: Container(
                                width: 30,
                                height: 30,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: .92),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.more_vert_rounded,
                                  size: 18,
                                  color: MC.ink,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({
    required this.mascot,
    required this.title,
    required this.message,
    this.action,
    this.onAction,
  });

  final String mascot;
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
          Undarken(
            child: Image.asset(
              mascot,
              width: 190,
              fit: BoxFit.contain,
              errorBuilder: (_, error, _) {
                debugPrint('Maskot gagal dimuat: $mascot ($error)');
                return const AppIcon(FeatureIcons.store, size: 40, color: MC.slate);
              },
            ),
          ),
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
