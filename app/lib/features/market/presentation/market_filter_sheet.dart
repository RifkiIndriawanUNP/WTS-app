import 'package:wts/core/theme/dark_palette.dart';
import 'package:wts/shared/widgets/glass_surface.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wts/core/theme/app_colors.dart';
import 'package:wts/core/utils/format.dart';
import 'package:wts/features/market/domain/product.dart';
import 'package:wts/features/market/presentation/market_providers.dart';
import 'package:wts/shared/widgets/soft_ui.dart';
import 'package:wts/core/l10n/tr_text.dart';

typedef MarketFilterProvider =
    NotifierProvider<MarketFilterNotifier, MarketFilter>;

/// Bottom sheet "Filter". [provider] menentukan filter mana yang diubah
/// (beranda: [marketFilterProvider], pencarian: [searchFilterProvider]).
Future<void> showMarketFilterSheet(
  BuildContext context,
  MarketFilterProvider provider,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    builder: (_) => MarketFilterSheet(provider: provider),
  );
}

class MarketFilterSheet extends ConsumerStatefulWidget {
  const MarketFilterSheet({super.key, required this.provider});

  final MarketFilterProvider provider;

  @override
  ConsumerState<MarketFilterSheet> createState() => _MarketFilterSheetState();
}

class _MarketFilterSheetState extends ConsumerState<MarketFilterSheet> {
  late MarketFilter _draft;
  late final TextEditingController _min;
  late final TextEditingController _max;

  @override
  void initState() {
    super.initState();
    _draft = ref.read(widget.provider);
    _min = TextEditingController(
      text: _draft.minPrice == null ? '' : formatThousands(_draft.minPrice!),
    );
    _max = TextEditingController(
      text: _draft.maxPrice == null ? '' : formatThousands(_draft.maxPrice!),
    );
  }

  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  void _apply() {
    ref
        .read(widget.provider.notifier)
        .replace(
          _draft.copyWith(
            minPrice: parseRupiah(_min.text),
            maxPrice: parseRupiah(_max.text),
          ),
        );
    Navigator.of(context, rootNavigator: true).pop();
  }

  void _reset() {
    setState(() {
      _draft = _draft.copyWith(
        category: null,
        type: null,
        condition: null,
        meetingPoint: null,
        minPrice: null,
        maxPrice: null,
        onlyAvailable: false,
        onlyNegotiable: false,
        onlyFixedPrice: false,
        onlyMine: false,
        sort: MarketSort.newest,
      );
      _min.clear();
      _max.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * .92;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;

    void upd(MarketFilter Function(MarketFilter) f) =>
        setState(() => _draft = f(_draft));

    return GlassSurface(
      child: Container(
        constraints: BoxConstraints(maxHeight: maxHeight),
        padding: EdgeInsets.only(bottom: keyboard),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 5,
              decoration: BoxDecoration(
                color: Color(0xFFCBD5E1).surfaceTone,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 2),
                      child: Text(
                        'Filter',
                        style: mt(
                          size: 18,
                          weight: FontWeight.w800,
                          color: AppColors.ink.textTone,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    _Section(
                      'Jenis',
                      _wrap([
                        _pill(
                          'Semua',
                          _draft.type == null,
                          () => upd(
                            (d) => d.copyWith(type: null),
                          ),
                        ),
                        _pill(
                          'Dijual',
                          _draft.type == ListingType.sell,
                          () => upd(
                            (d) => d.copyWith(
                              type: ListingType.sell,
                            ),
                          ),
                        ),
                        _pill(
                          'Disewakan',
                          _draft.type == ListingType.rent,
                          () => upd(
                            (d) => d.copyWith(
                              type: ListingType.rent,
                            ),
                          ),
                        ),
                        _pill(
                          'Gratis',
                          _draft.type == ListingType.free,
                          () => upd((d) => d.copyWith(type: ListingType.free)),
                        ),
                      ]),
                    ),
                    _Section(
                      'Kategori',
                      _wrap([
                        _pill(
                          'Semua',
                          _draft.category == null,
                          () => upd((d) => d.copyWith(category: null)),
                        ),
                        for (final c in kProductCategories)
                          _pill(
                            c,
                            _draft.category == c,
                            () => upd((d) => d.copyWith(category: c)),
                          ),
                      ]),
                    ),
                    _Section(
                      'Kondisi',
                      _wrap([
                        _pill(
                          'Semua',
                          _draft.condition == null,
                          () => upd((d) => d.copyWith(condition: null)),
                        ),
                        _pill(
                          'Baru',
                          _draft.condition == ItemCondition.brandNew,
                          () => upd(
                            (d) =>
                                d.copyWith(condition: ItemCondition.brandNew),
                          ),
                        ),
                        _pill(
                          'Second',
                          _draft.condition == ItemCondition.used,
                          () => upd(
                            (d) => d.copyWith(condition: ItemCondition.used),
                          ),
                        ),
                      ]),
                    ),
                    _Section(
                      'Harga',
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(child: _priceField('Minimum', _min)),
                          const SizedBox(
                            width: 28,
                            child: Padding(
                              padding: EdgeInsets.only(bottom: 16),
                              child: Center(child: Text('-')),
                            ),
                          ),
                          Expanded(child: _priceField('Maksimum', _max)),
                        ],
                      ),
                    ),
                    _Section(
                      'Penawaran',
                      _wrap([
                        _pill(
                          'Semua',
                          !_draft.onlyNegotiable && !_draft.onlyFixedPrice,
                          () => upd(
                            (d) => d.copyWith(
                              onlyNegotiable: false,
                              onlyFixedPrice: false,
                            ),
                          ),
                        ),
                        _pill(
                          'Bisa nego',
                          _draft.onlyNegotiable,
                          () => upd(
                            (d) => d.copyWith(
                              onlyNegotiable: true,
                              onlyFixedPrice: false,
                            ),
                          ),
                        ),
                        _pill(
                          'Harga pas',
                          _draft.onlyFixedPrice,
                          () => upd(
                            (d) => d.copyWith(
                              onlyNegotiable: false,
                              onlyFixedPrice: true,
                            ),
                          ),
                        ),
                      ]),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(14, 10, 14, 12 + bottom),
              child: Row(
                children: [
                  Expanded(
                    child: OutlineBlueButton(
                      label: 'Atur Ulang',
                      height: 48,
                      onTap: _reset,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GradientButton(
                      label: 'Terapkan',
                      height: 48,
                      onTap: _apply,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _wrap(List<Widget> children) =>
      Wrap(spacing: 10, runSpacing: 10, children: children);

  Widget _pill(String label, bool selected, VoidCallback onTap) {
    return ChoicePill(
      label: label,
      selected: selected,
      onTap: onTap,
      height: 38,
      horizontal: 18,
      fontSize: 13,
      fillColor: MC.orangeDeep.surfaceTone,
    );
  }

  Widget _priceField(String label, TextEditingController c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 6),
          child: Text(
            label,
            style: mt(
              size: 12,
              weight: FontWeight.w500,
              color: MC.slate.textTone,
            ),
          ),
        ),
        TextField(
          controller: c,
          keyboardType: TextInputType.number,
          inputFormatters: [
            RupiahInputFormatter(),
            LengthLimitingTextInputFormatter(13),
          ],
          style: mt(
            size: 14,
            weight: FontWeight.w700,
            color: AppColors.ink.textTone,
          ),
          decoration: InputDecoration(
            isDense: true,
            prefixText: 'Rp ',
            prefixStyle: mt(
              size: 14,
              weight: FontWeight.w700,
              color: AppColors.ink.textTone,
            ),
            hintText: '0',
            hintStyle: mt(
              size: 14,
              weight: FontWeight.w500,
              color: MC.slateLight.textTone,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 17,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: MC.line.lineTone),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: MC.blue.lineTone, width: 1.4),
            ),
          ),
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.child);

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 2, bottom: 10),
            child: Text(
              title,
              style: mt(
                size: 14,
                weight: FontWeight.w700,
                color: AppColors.ink.textTone,
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}
