
import 'package:flutter/material.dart';
import 'package:wts/shared/widgets/app_icons.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:wts/core/theme/app_colors.dart';
import 'package:wts/core/utils/format.dart';
import 'package:wts/core/utils/guard.dart';
import 'package:wts/features/market/domain/product.dart';
import 'package:wts/features/market/presentation/market_providers.dart';
import 'package:wts/shared/widgets/soft_ui.dart';

const int _kMaxPhotos = 10;
const double _kTile = 95;

/// Formulir "Tambah Barang" (2 langkah). Aturan, kolom, dan validasinya sama
/// dengan formulir lama: foto 1-10, jenis Jual/Sewa, kategori, kondisi,
/// kekurangan (wajib untuk barang bekas), harga, satuan & deposit (sewa),
/// deskripsi, titik temu COD, harga bisa nego, dan pernyataan barang terlarang.
class CreateProductPage extends ConsumerStatefulWidget {
  const CreateProductPage({super.key});

  @override
  ConsumerState<CreateProductPage> createState() => _CreateProductPageState();
}

class _CreateProductPageState extends ConsumerState<CreateProductPage> {
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _price = TextEditingController();
  final _deposit = TextEditingController();
  final _defect = TextEditingController();
  final _usage = TextEditingController();

  int _step = 0;
  ListingType _type = ListingType.sell;
  ItemCondition _condition = ItemCondition.used;
  String _category = kProductCategories.first;
  String _rentUnit = kRentUnits.first;
  String _meetingPoint = kMeetingPoints.first;
  bool _negotiable = true;
  bool _agreed = false;
  bool _saving = false;
  bool _submitted = false;

  final ImagePicker _picker = ImagePicker();
  final List<Uint8List> _selectedPhotos = [];

  int get _photos => _selectedPhotos.length;
  bool get _isRent => _type == ListingType.rent;
  bool get _isFree => _type == ListingType.free;

  /// Jasa: tidak ada kondisi baru/bekas dan tidak ada kekurangan barang.
  bool get _isService => _category == 'Jasa';
  bool get _isUsed => !_isService && _condition == ItemCondition.used;

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _price.dispose();
    _deposit.dispose();
    _defect.dispose();
    _usage.dispose();
    super.dispose();
  }

  Future<void> _pickPhotos() async {
    if (_photos >= _kMaxPhotos) {
      showSnack(context, 'Maksimal $_kMaxPhotos foto.');
      return;
    }
    final remaining = _kMaxPhotos - _photos;
    try {
      final files = <XFile>[];
      if (remaining == 1) {
        final one = await _picker.pickImage(
          source: ImageSource.gallery,
          maxWidth: 1600,
          maxHeight: 1600,
          imageQuality: 92,
        );
        if (one != null) files.add(one);
      } else {
        files.addAll(
          await _picker.pickMultiImage(
            maxWidth: 1600,
            maxHeight: 1600,
            imageQuality: 92,
            limit: remaining,
          ),
        );
      }
      if (!mounted || files.isEmpty) return;
      final loaded = <Uint8List>[];
      for (final f in files.take(remaining)) {
        final bytes = await f.readAsBytes();
        if (bytes.isNotEmpty) loaded.add(bytes);
      }
      if (!mounted || loaded.isEmpty) return;
      setState(() => _selectedPhotos.addAll(loaded));
    } catch (_) {
      if (mounted) showSnack(context, 'Gagal membuka galeri foto.');
    }
  }

  void _removePhoto(int index) => setState(() => _selectedPhotos.removeAt(index));

  String? get _titleError {
    final t = _title.text.trim();
    if (t.isEmpty) return 'Nama barang wajib diisi';
    if (t.length > 100) return 'Maksimal 100 karakter';
    return null;
  }

  String? get _descError {
    final t = _desc.text.trim();
    if (t.isEmpty) return 'Deskripsi wajib diisi';
    if (t.length > 2000) return 'Maksimal 2000 karakter';
    return null;
  }

  String? get _priceError {
    if (_isFree) return null;
    final v = parseRupiah(_price.text);
    if (v == null || v <= 0) return 'Harga wajib diisi';
    if (v > 100000000) return 'Maksimal Rp100.000.000';
    return null;
  }

  String? get _defectError {
    if (_isUsed && _defect.text.trim().isEmpty) {
      return 'Kekurangan barang second wajib diisi';
    }
    return null;
  }

  bool get _stepOneValid =>
      _titleError == null && _defectError == null && _photos >= 1;

  bool get _valid =>
      _stepOneValid && _descError == null && _priceError == null && _agreed;

  void _next() {
    setState(() => _submitted = true);
    if (!_stepOneValid) {
      showSnack(context, 'Lengkapi data yang masih kosong.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _step = 1;
      _submitted = false;
    });
  }

  Future<void> _submit() async {
    setState(() => _submitted = true);
    if (!_valid) {
      showSnack(context, 'Lengkapi data yang masih kosong.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    final created = await guarded(context, () {
      return ref.read(marketRepositoryProvider).createProduct(
            NewProductInput(
              title: _title.text.trim(),
              description: _desc.text.trim(),
              price: _isFree ? 0 : parseRupiah(_price.text)!,
              listingType: _type,
              condition: _isService ? ItemCondition.brandNew : _condition,
              category: _category,
              meetingPoint: _meetingPoint,
              imageCount: _photos,
              photoBytesList: List<Uint8List>.from(_selectedPhotos),
              rentUnit: _isRent ? _rentUnit : null,
              deposit: _isRent ? parseRupiah(_deposit.text) : null,
              defectNote: _isUsed ? _defect.text.trim() : null,
              usageNote: _usage.text.trim().isEmpty ? null : _usage.text.trim(),
              negotiable: _isFree ? false : _negotiable,
            ),
          );
    });
    if (!mounted) return;
    setState(() => _saving = false);
    if (created != null) {
      ref.invalidate(marketFeedProvider);
      ref.invalidate(searchFeedProvider);
      context.pop();
      showSnack(context, 'Barang berhasil diposting.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _step = 0);
      },
      child: Scaffold(
        backgroundColor: MC.bg,
        body: SafeArea(
          child: Column(
            children: [
              MarketTitleBar(
                title: 'Tambah Barang',
                onBack: () {
                  if (_step == 1) {
                    setState(() => _step = 0);
                  } else {
                    context.pop();
                  }
                },
              ),
              Expanded(child: _step == 0 ? _stepOne() : _stepTwo()),
            ],
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------- Langkah 1

  Widget _stepOne() {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
            children: [
              _label('Foto barang (maks. $_kMaxPhotos)'),
              SizedBox(
                height: _kTile,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (var i = 0; i < _photos; i++) _photoTile(i),
                    if (_photos == 0) const _EmptyCover(),
                    if (_photos < _kMaxPhotos)
                      for (var i = 0; i < (_photos == 0 ? 2 : 1); i++)
                        _AddTile(onTap: _pickPhotos),
                  ],
                ),
              ),
              if (_submitted && _photos < 1)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    'Minimal 1 foto',
                    style: mt(size: 12, color: AppColors.danger),
                  ),
                ),
              const SizedBox(height: 16),
              _label('Pilih jenis penawaran'),
              Wrap(
                spacing: 12,
                runSpacing: 10,
                children: [
                  ChoicePill(
                    label: 'Jual',
                    selected: _type == ListingType.sell,
                    filled: true,
                    shadow: true,
                    horizontal: 26,
                    onTap: () => setState(() => _type = ListingType.sell),
                  ),
                  ChoicePill(
                    label: 'Sewa',
                    selected: _type == ListingType.rent,
                    filled: true,
                    shadow: true,
                    horizontal: 26,
                    onTap: () => setState(() => _type = ListingType.rent),
                  ),
                  ChoicePill(
                    label: 'Gratis',
                    selected: _type == ListingType.free,
                    filled: true,
                    shadow: true,
                    horizontal: 26,
                    onTap: () => setState(() => _type = ListingType.free),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _label('Nama barang'),
              _input(
                _title,
                hint: 'mis. Proyektor Mini Portable',
                maxLength: 100,
                errorText: _submitted ? _titleError : null,
              ),
              const SizedBox(height: 16),
              _label('Kategori'),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final c in kProductCategories)
                    ChoicePill(
                      label: c,
                      selected: _category == c,
                      filled: true,
                      shadow: true,
                      onTap: () => setState(() => _category = c),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              if (!_isService) ...[
                _label('Kondisi'),
                PillSegmented(
                  labels: const ['Bekas', 'Baru'],
                  index: _condition == ItemCondition.used ? 0 : 1,
                  onChanged: (i) => setState(
                    () => _condition =
                        i == 0 ? ItemCondition.used : ItemCondition.brandNew,
                  ),
                ),
              ],
              if (_isUsed) ...[
                const SizedBox(height: 16),
                _label('Kekurangan barang'),
                _input(
                  _defect,
                  hint: 'mis. Baterai tahan 3 jam',
                  minLines: 2,
                  maxLines: 2,
                  errorText: _submitted ? _defectError : null,
                ),
                const SizedBox(height: 16),
                _label('Catatan pemakaian (opsional)'),
                _input(
                  _usage,
                  hint: 'mis. Dipakai 1 semester',
                  maxLength: 100,
                ),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(30, 6, 30, 14),
          child: GradientButton(
            label: 'Lanjut',
            height: 48,
            glow: true,
            onTap: _next,
          ),
        ),
      ],
    );
  }

  Widget _photoTile(int i) {
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              width: _kTile,
              height: _kTile,
              child: Image.memory(
                _selectedPhotos[i],
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const AppIcon(
                  FeatureIcons.image,
                  color: Colors.grey,
                ),
              ),
            ),
          ),
          Positioned(
            right: 4,
            top: 4,
            child: GestureDetector(
              onTap: () => _removePhoto(i),
              child: const CircleAvatar(
                radius: 10,
                backgroundColor: Colors.black54,
                child: AppIcon(FeatureIcons.close, size: 12, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------- Langkah 2

  Widget _stepTwo() {
    final priceValue = parseRupiah(_price.text);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
      children: [
        if (_isFree)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              'Barang gratis: tanpa harga dan tidak bisa ditawar. '
              'Peminat cukup meminta barang lewat chat.',
              style: mt(size: 12.5, weight: FontWeight.w500, color: MC.slate),
            ),
          ),
        if (!_isFree) ...[
        _label(_isRent ? 'Harga sewa' : 'Harga jual'),
        Row(
          children: [
            Expanded(
              child: _input(
                _price,
                hint: '0',
                prefix: 'Rp ',
                keyboard: TextInputType.number,
                formatters: [RupiahInputFormatter()],
                onChanged: (_) => setState(() {}),
                bold: true,
                errorText: _submitted ? _priceError : null,
              ),
            ),
            if (_isRent) ...[
              const SizedBox(width: 14),
              _UnitDropdown(
                value: _rentUnit,
                onChanged: (v) => setState(() => _rentUnit = v),
              ),
            ],
          ],
        ),
        ],
        if (_isRent && priceValue != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 0, 0),
            child: Text(
              'Tampil sebagai "${formatRp(priceValue)} /$_rentUnit"',
              style: mt(size: 12, weight: FontWeight.w500, color: MC.slate),
            ),
          ),
        if (_isRent) ...[
          const SizedBox(height: 16),
          _label('Deposit (opsional)'),
          _input(
            _deposit,
            hint: '0',
            prefix: 'Rp ',
            keyboard: TextInputType.number,
            formatters: [RupiahInputFormatter()],
          ),
        ],
        if (!_isFree) ...[
        const SizedBox(height: 16),
        _label('Penawaran'),
        PillSegmented(
          labels: const ['Bisa nego', 'Harga pas'],
          index: _negotiable ? 0 : 1,
          onChanged: (i) => setState(() => _negotiable = i == 0),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 10, 0, 0),
          child: Text(
            _negotiable
                ? 'Label "Harga bisa nego" akan tampil di halaman barang.'
                : 'Harga ditampilkan sebagai harga pas.',
            style: mt(size: 12, weight: FontWeight.w500, color: MC.slate),
          ),
        ),
        ],
        const SizedBox(height: 16),
        _label('Deskripsi'),
        _input(
          _desc,
          hint: 'Ceritakan kondisi, kelengkapan, dsb.',
          minLines: 4,
          maxLines: 6,
          maxLength: 2000,
          onChanged: (_) => setState(() {}),
          errorText: _submitted ? _descError : null,
        ),
        const SizedBox(height: 16),
        _label('Titik temu COD'),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final m in kMeetingPoints)
              ChoicePill(
                label: m,
                selected: _meetingPoint == m,
                icon: FeatureIcons.pin,
                shadow: true,
                onTap: () => setState(() => _meetingPoint = m),
              ),
          ],
        ),
        const SizedBox(height: 8),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: _agreed,
          onChanged: (v) => setState(() => _agreed = v ?? false),
          title: const Text(
            'Saya tidak menjual barang terlarang (narkoba, miras, '
            'rokok/vape, senjata, obat resep, soal ujian/joki, '
            'barang curian/bajakan, konten dewasa).',
            style: TextStyle(fontSize: 12.5),
          ),
        ),
        if (_submitted && !_agreed)
          const Text(
            'Centang pernyataan di atas untuk melanjutkan.',
            style: TextStyle(color: AppColors.danger, fontSize: 12),
          ),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: GradientButton(
            label: 'Posting Barang',
            height: 48,
            glow: true,
            loading: _saving,
            onTap: _saving ? null : _submit,
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------------------- Bantuan

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 2, bottom: 8),
      child: Text(
        text,
        style: mt(size: 14, weight: FontWeight.w700, color: AppColors.ink),
      ),
    );
  }

  Widget _input(
    TextEditingController c, {
    String? hint,
    String? prefix,
    String? errorText,
    int minLines = 1,
    int maxLines = 1,
    int? maxLength,
    bool bold = false,
    TextInputType? keyboard,
    List<TextInputFormatter>? formatters,
    ValueChanged<String>? onChanged,
  }) {
    final multi = maxLines > 1;
    return TextField(
      controller: c,
      minLines: minLines,
      maxLines: maxLines,
      maxLength: maxLength,
      keyboardType: keyboard ?? (multi ? TextInputType.multiline : null),
      inputFormatters: formatters,
      onChanged: onChanged ?? (_) => setState(() {}),
      style: TextStyle(
        fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
        color: AppColors.ink,
      ),
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white,
        isDense: true,
        counterText: '',
        hintText: hint,
        hintStyle: const TextStyle(color: MC.slateLight),
        prefixText: prefix,
        errorText: errorText,
        contentPadding: EdgeInsets.symmetric(
          horizontal: 18,
          vertical: multi ? 14 : 16,
        ),
        border: _border(MC.line),
        enabledBorder: _border(MC.line),
        focusedBorder: _border(MC.blue, width: 1.4),
        errorBorder: _border(AppColors.danger),
        focusedErrorBorder: _border(AppColors.danger, width: 1.4),
      ),
    );
  }

  OutlineInputBorder _border(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide(color: color, width: width),
    );
  }
}

/// Slot foto pertama yang masih kosong (peach + ikon gambar oranye).
class _EmptyCover extends StatelessWidget {
  const _EmptyCover();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: Container(
        width: _kTile,
        height: _kTile,
        decoration: BoxDecoration(
          color: MC.peach,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const AppIcon(FeatureIcons.image, size: 24, color: MC.orangeDeep),
      ),
    );
  }
}

/// Slot "+ Tambah" dengan tepi putus-putus biru.
class _AddTile extends StatelessWidget {
  const _AddTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: GestureDetector(
        onTap: onTap,
        child: CustomPaint(
          painter: _DashedRRect(color: const Color(0xFF60A5FA), radius: 16),
          child: SizedBox(
            width: _kTile,
            height: _kTile,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const AppIcon(FeatureIcons.plus, size: 30, color: MC.blue),
                Text(
                  'Tambah',
                  style: mt(size: 12, weight: FontWeight.w700, color: MC.blue),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedRRect extends CustomPainter {
  _DashedRRect({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          Radius.circular(radius),
        ).deflate(.8),
      );
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + 6), paint);
        d += 10;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRect old) =>
      old.color != color || old.radius != radius;
}

class _UnitDropdown extends StatelessWidget {
  const _UnitDropdown({required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      onSelected: onChanged,
      position: PopupMenuPosition.under,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      itemBuilder: (_) => [
        for (final u in kRentUnits)
          PopupMenuItem(
            value: u,
            child: Text('/ $u', style: mt(size: 14, weight: FontWeight.w600)),
          ),
      ],
      child: Container(
        width: 104,
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: MC.line),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                '/ $value',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: mt(size: 15, weight: FontWeight.w700, color: MC.ink),
              ),
            ),
            const AppIcon(FeatureIcons.chevronDown, size: 20, color: MC.slate),
          ],
        ),
      ),
    );
  }
}
