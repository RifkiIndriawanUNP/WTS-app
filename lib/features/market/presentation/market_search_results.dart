import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wts/core/session/session.dart';
import 'package:wts/features/market/domain/product.dart';
import 'package:wts/features/market/presentation/market_providers.dart';
import 'package:wts/features/market/presentation/product_card.dart';
import 'package:wts/core/l10n/tr_text.dart';
import 'package:wts/shared/widgets/common_widgets.dart';

/// Hasil barang Market untuk pencarian global (tab Semua dan tab Market).
/// Memakai data yang sama dengan tab Market, jadi tidak ada lagi pesan
/// "Market belum tersedia".
///
/// [limit] diisi untuk tampilan ringkas di tab Semua (tanpa scroll sendiri);
/// kosong untuk tab Market (grid penuh yang bisa di-scroll).
class MarketSearchResults extends ConsumerWidget {
  const MarketSearchResults({super.key, required this.query, this.limit});

  final String query;
  final int? limit;

  static List<Product> match(List<Product> all, String query, Set<String> saved,
      String meId) {
    return applyMarketFilter(
      all,
      MarketFilter(query: query.trim()),
      saved: saved,
      meId: meId,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(productsProvider);
    final saved = ref.watch(savedProductIdsProvider);
    final meId = ref.watch(currentUserProvider).id;
    final compact = limit != null;

    return async.when(
      loading: () => Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: compact
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.4),
                )
              : const CircularProgressIndicator(),
        ),
      ),
      error: (_, _) => const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: Text('Gagal memuat barang. Coba lagi nanti.')),
      ),
      data: (all) {
        final list = match(all, query, saved, meId);
        if (list.isEmpty) {
          if (compact) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Center(
                child: Text(
                  'Tidak ada barang untuk “${query.trim()}”.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFF6B7280)),
                ),
              ),
            );
          }
          return const EmptyState(
            mascot: EmptyMascots.search,
            title: 'Pencarian Tidak Ditemukan',
            message:
                'Coba gunakan kata kunci lain atau hapus filter yang sedang aktif.',
          );
        }
        final shown = compact ? list.take(limit!).toList() : list;
        final grid = GridView.builder(
          shrinkWrap: compact,
          physics: compact ? const NeverScrollableScrollPhysics() : null,
          padding: EdgeInsets.fromLTRB(12, 4, 12, compact ? 8 : 32),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
            mainAxisExtent: kCardExtentWithPill,
          ),
          itemCount: shown.length,
          itemBuilder: (context, i) => ProductCard(
            product: shown[i],
            showTypePill: true,
            highlight: query.trim(),
            onTap: () => context.push('/market/product/${shown[i].id}'),
          ),
        );
        return grid;
      },
    );
  }
}
