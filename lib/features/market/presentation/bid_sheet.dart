import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:wts/core/utils/format.dart';
import 'package:wts/features/market/domain/product.dart';
import 'package:wts/shared/widgets/glass_surface.dart';
import 'package:wts/shared/widgets/soft_ui.dart';
import 'package:wts/core/l10n/tr_text.dart';

/// Sheet "Tawar harga" (desain): kolom harga besar, pesan galat bila lebih
/// tinggi dari harga awal, tiga saran harga cepat, dan tombol kirim.
/// Mengembalikan harga tawaran, atau null bila ditutup.
Future<int?> showBidSheet(BuildContext context, Product product) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _BidSheet(product: product),
  );
}

String _dots(int v) {
  final s = v.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return b.toString();
}

class _RpFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return const TextEditingValue();
    final text = _dots(int.parse(digits));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

class _BidSheet extends StatefulWidget {
  const _BidSheet({required this.product});

  final Product product;

  @override
  State<_BidSheet> createState() => _BidSheetState();
}

class _BidSheetState extends State<_BidSheet> {
  late final TextEditingController _c;

  Product get _p => widget.product;

  int get _value =>
      int.tryParse(_c.text.replaceAll('.', '')) ?? 0;

  bool get _tooHigh => _value > _p.price;
  bool get _valid => _value > 0 && !_tooHigh;

  /// Saran: tiga langkah turun dari harga awal (mis. 145.000 -> 130/135/140).
  List<int> get _suggestions {
    final step = ((_p.price * 0.035) / 5000).round() * 5000;
    final s = step < 5000 ? 5000 : step;
    return [
      for (var i = 3; i >= 1; i--)
        if (_p.price - s * i >= 1000) _p.price - s * i,
    ];
  }

  @override
  void initState() {
    super.initState();
    _c = TextEditingController();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final error = _tooHigh;
    final borderColor = error ? MC.red : MC.blue;

    return Padding(
      padding: EdgeInsets.only(bottom: inset),
      child: GlassSurface(
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 10, 20, 18 + bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD2D8E4),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Tawar harga',
                style: mt(size: 18, weight: FontWeight.w800, color: MC.ink),
              ),
              const SizedBox(height: 2),
              Text(
                'Harga awal ${formatRp(_p.price)}',
                style: mt(size: 13, weight: FontWeight.w500, color: MC.slate),
              ),
              const SizedBox(height: 16),
              Container(
                height: 66,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: borderColor, width: 1.6),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Rp ',
                      style: mt(
                        size: 26,
                        weight: FontWeight.w800,
                        color: error ? MC.red : MC.ink,
                      ),
                    ),
                    IntrinsicWidth(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minWidth: 90),
                        child: TextField(
                          controller: _c,
                          autofocus: true,
                          keyboardType: TextInputType.number,
                          inputFormatters: [_RpFormatter()],
                          onChanged: (_) => setState(() {}),
                          style: mt(
                            size: 26,
                            weight: FontWeight.w800,
                            color: error ? MC.red : MC.ink,
                          ),
                          decoration: InputDecoration(
                            isDense: true,
                            border: InputBorder.none,
                            hintText: _dots(_p.price),
                            hintStyle: mt(
                              size: 26,
                              weight: FontWeight.w800,
                              color: const Color(0xFFCBD5E1),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (error)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Center(
                    child: Text(
                      'Tawaran tidak boleh lebih tinggi dari harga awal.',
                      style: mt(
                        size: 12,
                        weight: FontWeight.w500,
                        color: MC.red,
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 14),
              Row(
                children: [
                  for (final v in _suggestions) ...[
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() {
                          _c.text = _dots(v);
                          _c.selection = TextSelection.collapsed(
                            offset: _c.text.length,
                          );
                        }),
                        child: Container(
                          height: 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: softShadow(.08, 10),
                          ),
                          child: Text(
                            formatRp(v),
                            style: mt(
                              size: 13,
                              weight: FontWeight.w600,
                              color: MC.ink,
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (v != _suggestions.last) const SizedBox(width: 10),
                  ],
                ],
              ),
              const SizedBox(height: 16),
              GradientButton(
                label: 'Kirim tawaran',
                height: 54,
                fontSize: 15,
                glow: _valid,
                onTap: _valid ? () => Navigator.of(context).pop(_value) : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
