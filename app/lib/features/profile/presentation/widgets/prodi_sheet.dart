import 'package:wts/core/theme/dark_palette.dart';
import 'package:wts/shared/widgets/wts_overlay.dart';
import 'package:flutter/material.dart' hide Text;

import '../../../../shared/widgets/app_icons.dart';
import '../../../../shared/widgets/glass_surface.dart';
import '../../domain/prodi.dart';
import '../../../auth/presentation/widgets/auth_ui.dart';

import 'package:wts/core/l10n/tr_text.dart';

/// Sheet "Pilih Jurusan" (frosted glass) sesuai desain: judul, tombol tutup,
/// kolom cari, dan daftar jurusan dengan tanda centang pada pilihan.
Future<Prodi?> showProdiSheet(
  BuildContext context, {
  required List<Prodi> items,
  Prodi? selected,
}) {
  return showModalBottomSheet<Prodi>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    elevation: 0,
    barrierColor: kWtsBarrierColor,
    builder: (_) => _ProdiSheet(items: items, selected: selected),
  );
}

class _ProdiSheet extends StatefulWidget {
  const _ProdiSheet({required this.items, this.selected});

  final List<Prodi> items;
  final Prodi? selected;

  @override
  State<_ProdiSheet> createState() => _ProdiSheetState();
}

class _ProdiSheetState extends State<_ProdiSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final items = [
      for (final p in widget.items)
        if (q.isEmpty || p.name.toLowerCase().contains(q)) p,
    ];
    final height = MediaQuery.of(context).size.height;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: GlassSurface(
        constraints: BoxConstraints(maxHeight: height * 0.88),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: Color(0xFFD2D8E4).surfaceTone,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 16, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pilih Jurusan',
                          style: authText(
                            size: 17,
                            weight: FontWeight.w800,
                            color: AuthColors.navy,
                          ),
                        ),
                        Text(
                          'Pilih program studimu saat ini',
                          style: authText(
                            size: 12,
                            weight: FontWeight.w500,
                            color: AuthColors.slate,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Material(
                    color: Color(0xFFEFF2F8).surfaceTone,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => Navigator.of(context).pop(),
                      child: const SizedBox(
                        width: 36,
                        height: 36,
                        child: Center(
                          child: WIcon(
                            Icons.close_rounded,
                            size: 18,
                            color: AuthColors.navy,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
              child: Container(
                height: 42,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: Color(0xFFEFF2F8).surfaceTone,
                  borderRadius: BorderRadius.circular(21),
                ),
                child: Row(
                  children: [
                    const WIcon(
                      Icons.search_rounded,
                      size: 20,
                      color: AuthColors.slate,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        onChanged: (v) => setState(() => _query = v),
                        style: authText(size: 14, color: AuthColors.navy),
                        decoration: InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          hintText: 'Cari jurusan...',
                          hintStyle: authText(
                            size: 14,
                            color: AuthColors.slate,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Flexible(
              child: items.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(28),
                      child: Text(
                        'Jurusan tidak ditemukan',
                        style: authText(size: 14, color: AuthColors.slate),
                      ),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                      itemCount: items.length,
                      itemBuilder: (context, i) {
                        final p = items[i];
                        final on = p.id == widget.selected?.id;
                        return InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => Navigator.of(context).pop(p),
                          child: Container(
                            height: 46,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: (on ? const Color(0xFFE3EDFF) : null)
                                  .surfaceTone,
                              borderRadius: BorderRadius.circular(14),
                              border: on
                                  ? null
                                  : Border(
                                      bottom: BorderSide(
                                        color: Color(0xFFEDF0F6).lineTone,
                                      ),
                                    ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    p.name == 'Desain Komunikasi Visual'
                                        ? 'Desain Komunikasi Visual (DKV)'
                                        : p.name ==
                                              'Pendidikan Guru Sekolah Dasar'
                                        ? 'Pendidikan Guru Sekolah Dasar (PGSD)'
                                        : p.name,
                                    style: authText(
                                      size: 14,
                                      weight: on
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: on
                                          ? Color(0xFF2F5FE0).textTone
                                          : AuthColors.navy,
                                    ),
                                  ),
                                ),
                                if (on)
                                  WIcon(
                                    Icons.check_circle_outline_rounded,
                                    size: 20,
                                    color: Color(0xFF2F5FE0).textTone,
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
