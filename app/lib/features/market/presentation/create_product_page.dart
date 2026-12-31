import 'dart:async';

import 'package:wts/core/services/upload_queue.dart';
import 'package:wts/core/theme/dark_palette.dart';

import 'package:flutter/material.dart' hide Text;
import 'package:wts/shared/widgets/app_icons.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:wts/core/theme/app_colors.dart';
import 'package:wts/core/utils/format.dart';
import 'package:wts/core/utils/guard.dart';
import 'package:wts/features/market/domain/product.dart';
import 'package:wts/shared/widgets/soft_ui.dart';

import '../../../shared/widgets/photo_source_sheet.dart';

import 'package:wts/core/l10n/tr_text.dart';

const int _kMaxPhotos = 10;
const double _kTile = 95;

/// Serah terima "Barang besar" disimpan sebagai titik temu "Luar Kampus".
const String _kBigItem = 'Luar Kampus';

/// Urutan kategori mengikuti desain; 4 pertama tampil, sisanya lewat "+".
final List<String> _kCategoryOrder = [
  for (final c in const ['IoT', 'Elektronik', 'Buku/Modul', 'Perlengkapan Kos'])
    if (kProductCategories.contains(c)) c,
  for (final c in kProductCategories)
    if (!const [
      'IoT',
      'Elektronik',
      'Buku/Modul',
      'Perlengkapan Kos',
    ].contains(c))
      c,
];

/// Satu foto di formulir (bytes yang dipilih dari galeri/kamera).
class _Photo {
  const _Photo.bytes(this.bytes);
  final Uint8List bytes;
}

/// Formulir "Posting Barang" (2 langkah). Jenis: Dijual / Disewakan / Gratis (harga Rp 0).
/// Aturan lama tetap: foto 1-5, kategori, kondisi, minus (wajib diisi bila
/// ada), harga, satuan & deposit (sewa), deskripsi, serah terima COD,
/// bisa nego / harga pas, dan pernyataan barang terlarang.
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

  /// 0 Dijual, 1 Disewakan, 2 Gratis.
  int _kind = 0;
  bool _used = true;
  bool _hasDefect = true;
  String _category = kProductCategories.first;
  bool _allCategories = false;
  String _rentUnit = kRentUnits.first;
  bool _bigItem = false;
  String _meetingPoint = kMeetingPoints.first;
  bool _negotiable = true;
  bool _agreed = false;
  bool _submitted = false;

  final ImagePicker _picker = ImagePicker();
  final List<_Photo> _selectedPhotos = [];

  bool get _isService => _category == 'Jasa';
  int get _photos => _selectedPhotos.length;
  bool get _isRent => _kind == 1;
  bool get _isFree => _kind == 2;
  bool get _hasPhoto => _photos >= 1;

  @override
  void initState() {
    super.initState();
    final failed = ref.read(uploadQueueProvider.notifier).takeFailedProduct();
    if (failed != null) _restore(failed);
  }

  /// Unggahan sebelumnya gagal: isi kembali formulir agar tidak perlu mengulang.
  void _restore(NewProductInput f) {
    _title.text = f.title;
    _desc.text = f.description;
    _kind = switch (f.listingType) {
      ListingType.rent => 1,
      ListingType.free => 2,
      _ => 0,
    };
    if (f.listingType != ListingType.free) {
      _price.text = formatThousands(f.price);
    }
    if (f.deposit != null) {
      _deposit.text = formatThousands(f.deposit!);
    }
    _category = f.category;
    _used = f.condition == ItemCondition.used;
    _hasDefect = f.defectNote != null;
    _defect.text = f.defectNote ?? '';
    _usage.text = f.usageNote ?? '';
    _rentUnit = f.rentUnit ?? _rentUnit;
    _bigItem = f.meetingPoint == _kBigItem;
    if (!_bigItem) _meetingPoint = f.meetingPoint;
    _negotiable = f.negotiable;
    _selectedPhotos.addAll([for (final b in f.photoBytesList) _Photo.bytes(b)]);
    _agreed = true;
    _step = 1;
  }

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
    final source = await pickPhotoSource(context);
    if (source == null || !mounted) return;
    try {
      final files = <XFile>[];
      if (remaining == 1 || source == ImageSource.camera) {
        final one = await _picker.pickImage(source: source, imageQuality: 85);
        if (one != null) files.add(one);
      } else {
        files.addAll(
          await _picker.pickMultiImage(imageQuality: 85, limit: remaining),
        );
      }
      if (!mounted || files.isEmpty) return;
      final loaded = <_Photo>[];
      for (final f in files.take(remaining)) {
        final bytes = await f.readAsBytes();
        if (bytes.isNotEmpty) loaded.add(_Photo.bytes(bytes));
      }
      if (!mounted || loaded.isEmpty) return;
      setState(() {
        _selectedPhotos.addAll(loaded);
      });
    } catch (_) {
      if (mounted) showSnack(context, 'Gagal membuka kamera/galeri.');
    }
  }

  void _removePhoto(int index) =>
      setState(() => _selectedPhotos.removeAt(index));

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

  bool get _needsDefect => !_isService && _used && _hasDefect;

  String? get _defectError {
    if (_needsDefect && _defect.text.trim().isEmpty) {
      return 'Isi minusnya, atau centang "Gak ada minus"';
    }
    if (_needsDefect && _defect.text.trim().length < 3) {
      return 'Minimal 3 karakter';
    }
    return null;
  }

  bool get _stepOneValid =>
      _titleError == null && _defectError == null && _hasPhoto;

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

  NewProductInput _input() {
    final bytes = [for (final p in _selectedPhotos) p.bytes];
    return NewProductInput(
      title: _title.text.trim(),
      description: _desc.text.trim(),
      price: _isFree ? 0 : parseRupiah(_price.text)!,
      listingType: _isFree
          ? ListingType.free
          : (_isRent ? ListingType.rent : ListingType.sell),
      condition: !_isService && _used
          ? ItemCondition.used
          : ItemCondition.brandNew,
      category: _category,
      meetingPoint: _bigItem ? _kBigItem : _meetingPoint,
      imageCount: _photos,
      photoBytesList: bytes,
      rentUnit: _isRent ? _rentUnit : null,
      deposit: _isRent ? parseRupiah(_deposit.text) : null,
      defectNote: _needsDefect ? _defect.text.trim() : null,
      usageNote: !_isService && _usage.text.trim().isNotEmpty
          ? _usage.text.trim()
          : null,
      negotiable: _isFree ? false : _negotiable,
    );
  }

  Future<void> _submit() async {
    setState(() => _submitted = true);
    if (!_valid) {
      showSnack(context, 'Lengkapi data yang masih kosong.');
      return;
    }
    FocusScope.of(context).unfocus();
    if (ref.read(uploadQueueProvider).product) {
      showSnack(context, 'Barang sebelumnya masih diunggah. Tunggu sebentar.');
      return;
    }
    // Halaman langsung ditutup; progres tampil di tombol "+" Market.
    unawaited(
      ref
          .read(uploadQueueProvider.notifier)
          .sendProduct(_input(), ScaffoldMessenger.of(context)),
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _step = 0);
      },
      child: Scaffold(
        backgroundColor: MC.bg.surfaceTone,
        body: SafeArea(
          child: Column(
            children: [
              MarketTitleBar(
                title: 'Posting Barang',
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
    final cats = _allCategories ? _kCategoryOrder : _kCategoryOrder.take(4);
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
                    if (_photos < _kMaxPhotos) _AddTile(onTap: _pickPhotos),
                  ],
                ),
              ),
              if (_submitted && !_hasPhoto)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    'Minimal 1 foto',
                    style: mt(size: 12, color: AppColors.danger.textTone),
                  ),
                ),
              const SizedBox(height: 16),
              _label('Pilih jenis penawaran'),
              Wrap(
                spacing: 12,
                runSpacing: 10,
                children: [
                  for (var i = 0; i < 3; i++)
                    ChoicePill(
                      label: const ['Dijual', 'Disewakan', 'Gratis'][i],
                      selected: _kind == i,
                      filled: true,
                      shadow: true,
                      horizontal: 26,
                      onTap: () => setState(() {
                        _kind = i;
                        // Gratis: harga pas; selain itu bisa nego (bawaan).
                        _negotiable = i != 2;
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              _label('Nama barang'),
              _field(
                _title,
                hint: 'mis. Lemari pakaian 2 pintu',
                maxLength: 100,
                errorText: _submitted ? _titleError : null,
              ),
              const SizedBox(height: 16),
              _label('Kategori'),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final c in cats)
                    ChoicePill(
                      label: c,
                      selected: _category == c,
                      filled: true,
                      shadow: true,
                      onTap: () => setState(() => _category = c),
                    ),
                  if (!_allCategories)
                    ChoicePill(
                      label: '+',
                      selected: false,
                      shadow: true,
                      horizontal: 18,
                      onTap: () => setState(() => _allCategories = true),
                    ),
                ],
              ),
              if (!_isService) ...[
                const SizedBox(height: 16),
                _label('Kondisi'),
                PillSegmented(
                  labels: const ['Baru', 'Second'],
                  index: _used ? 1 : 0,
                  onChanged: (i) => setState(() => _used = i == 1),
                ),
                if (_used) ...[
                  const SizedBox(height: 16),
                  CheckboxListTile(
                    value: !_hasDefect,
                    onChanged: (v) =>
                        setState(() => _hasDefect = !(v ?? false)),
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: Text(
                      'Gak ada minus',
                      style: mt(
                        size: 14,
                        weight: FontWeight.w700,
                        color: MC.ink.textTone,
                      ),
                    ),
                  ),
                ],
                if (_needsDefect) ...[
                  const SizedBox(height: 16),
                  _label('Minus apa saja?'),
                  _field(
                    _defect,
                    hint: 'mis. Lecet di sudut kiri atas pintu',
                    minLines: 2,
                    maxLines: 3,
                    errorText: _submitted ? _defectError : null,
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 8, 0, 0),
                    child: Text(
                      'Foto bagian yang minus akan tampil di halaman barang.',
                      style: mt(
                        size: 12,
                        weight: FontWeight.w500,
                        color: MC.slate.textTone,
                      ),
                    ),
                  ),
                ],
                if (_used) ...[
                  const SizedBox(height: 16),
                  _label('Catatan pemakaian (opsional)'),
                  _field(
                    _usage,
                    hint: 'mis. Dipakai 1 semester',
                    maxLength: 100,
                  ),
                ],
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
    final ph = _selectedPhotos[i];
    final broken = const AppIcon(FeatureIcons.image, color: Colors.grey);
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
                ph.bytes,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => broken,
              ),
            ),
          ),
          Positioned(
            right: 4,
            top: 4,
            child: GestureDetector(
              onTap: () => _removePhoto(i),
              child: CircleAvatar(
                radius: 10,
                backgroundColor: Colors.black54.surfaceTone,
                child: AppIcon(
                  FeatureIcons.close,
                  size: 12,
                  color: Colors.white.textTone,
                ),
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
    final codPoints = [
      for (final m in kMeetingPoints)
        if (m != _kBigItem) m,
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
      children: [
        _label(_isRent ? 'Harga sewa' : (_isFree ? 'Harga' : 'Harga jual')),
        Row(
          children: [
            Expanded(
              child: _field(
                _price,
                hint: _isFree ? 'Rp 0' : '0',
                prefix: _isFree ? null : 'Rp ',
                enabled: !_isFree,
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
        if ((_isRent && priceValue != null) || _isFree)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 0, 0),
            child: Text(
              _isFree
                  ? 'Tampil sebagai "Rp 0" secara default'
                  : 'Tampil sebagai "${formatRp(priceValue!)} / $_rentUnit"',
              style: mt(
                size: 12,
                weight: FontWeight.w500,
                color: MC.slate.textTone,
              ),
            ),
          ),
        if (_isRent) ...[
          const SizedBox(height: 16),
          _label('Deposit (opsional)'),
          _field(
            _deposit,
            hint: '0',
            prefix: 'Rp ',
            keyboard: TextInputType.number,
            formatters: [RupiahInputFormatter()],
          ),
        ],
        const SizedBox(height: 16),
        _label('Pilih jenis penawaran'),
        PillSegmented(
          labels: const ['Bisa nego', 'Harga pas'],
          index: _negotiable && !_isFree ? 0 : 1,
          onChanged: (i) => setState(() => _negotiable = i == 0),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 10, 0, 0),
          child: Text(
            'Harga pas: Pembeli tidak bisa menawar. Mereka tetap '
            'mengajukan waktu, dan tempat',
            style: mt(
              size: 12,
              weight: FontWeight.w500,
              color: MC.slate.textTone,
            ),
          ),
        ),
        const SizedBox(height: 16),
        _label('Serah terima'),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            ChoicePill(
              label: 'COD kampus',
              selected: !_bigItem,
              filled: true,
              shadow: true,
              height: 46,
              horizontal: 22,
              onTap: () => setState(() => _bigItem = false),
            ),
            ChoicePill(
              label: 'Barang besar',
              selected: _bigItem,
              filled: true,
              shadow: true,
              height: 46,
              horizontal: 22,
              onTap: () => setState(() => _bigItem = true),
            ),
          ],
        ),
        if (!_bigItem) ...[
          const SizedBox(height: 12),
          Text(
            'Titik temu COD',
            style: mt(
              size: 12.5,
              weight: FontWeight.w600,
              color: MC.slate.textTone,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final m in codPoints)
                ChoicePill(
                  label: m,
                  selected: _meetingPoint == m,
                  icon: FeatureIcons.pin,
                  shadow: true,
                  onTap: () => setState(() => _meetingPoint = m),
                ),
            ],
          ),
        ] else
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 0, 0),
            child: Text(
              'Barang besar: waktu dan tempat diatur lewat chat.',
              style: mt(
                size: 12,
                weight: FontWeight.w500,
                color: MC.slate.textTone,
              ),
            ),
          ),
        const SizedBox(height: 16),
        _label('Deskripsi'),
        _field(
          _desc,
          hint: 'Ukuran, bahan, alasan jual...',
          minLines: 4,
          maxLines: 6,
          maxLength: 2000,
          onChanged: (_) => setState(() {}),
          errorText: _submitted ? _descError : null,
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
          Text(
            'Centang pernyataan di atas untuk melanjutkan.',
            style: TextStyle(color: AppColors.danger.textTone, fontSize: 12),
          ),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: GradientButton(
            label: 'Posting barang',
            height: 48,
            glow: true,
            onTap: _submit,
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
        style: mt(
          size: 14,
          weight: FontWeight.w700,
          color: AppColors.ink.textTone,
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController c, {
    String? hint,
    String? prefix,
    String? errorText,
    int minLines = 1,
    int maxLines = 1,
    int? maxLength,
    bool bold = false,
    bool enabled = true,
    TextInputType? keyboard,
    List<TextInputFormatter>? formatters,
    ValueChanged<String>? onChanged,
  }) {
    final multi = maxLines > 1;
    return TextField(
      controller: c,
      enabled: enabled,
      minLines: minLines,
      maxLines: maxLines,
      maxLength: maxLength,
      keyboardType: keyboard ?? (multi ? TextInputType.multiline : null),
      inputFormatters: formatters,
      onChanged: onChanged ?? (_) => setState(() {}),
      style: TextStyle(
        fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
        color: AppColors.ink.textTone,
      ),
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white.surfaceTone,
        isDense: true,
        counterText: '',
        hintText: hint,
        hintStyle: TextStyle(color: MC.slateLight.textTone),
        prefixText: prefix,
        errorText: errorText,
        contentPadding: EdgeInsets.symmetric(
          horizontal: 18,
          vertical: multi ? 14 : 16,
        ),
        border: _border(MC.line),
        enabledBorder: _border(MC.line),
        disabledBorder: _border(MC.line),
        focusedBorder: _border(MC.blue, width: 1.4),
        errorBorder: _border(AppColors.danger),
        focusedErrorBorder: _border(AppColors.danger, width: 1.4),
      ),
    );
  }

  OutlineInputBorder _border(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide(color: color.lineTone, width: width),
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
          color: MC.peach.surfaceTone,
          borderRadius: BorderRadius.circular(16),
        ),
        child: AppIcon(
          FeatureIcons.image,
          size: 24,
          color: MC.orangeDeep.textTone,
        ),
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
                AppIcon(FeatureIcons.plus, size: 30, color: MC.blue.textTone),
                Text(
                  'Tambah',
                  style: mt(
                    size: 12,
                    weight: FontWeight.w700,
                    color: MC.blue.textTone,
                  ),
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
      color: Colors.white.surfaceTone,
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
          color: Colors.white.surfaceTone,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: MC.line.lineTone),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                '/ $value',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: mt(
                  size: 15,
                  weight: FontWeight.w700,
                  color: MC.ink.textTone,
                ),
              ),
            ),
            AppIcon(
              FeatureIcons.chevronDown,
              size: 20,
              color: MC.slate.textTone,
            ),
          ],
        ),
      ),
    );
  }
}
