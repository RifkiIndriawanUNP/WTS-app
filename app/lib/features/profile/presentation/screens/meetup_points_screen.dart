import 'package:wts/core/theme/dark_palette.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/profile_settings_providers.dart';
import '../../../../shared/widgets/app_ui.dart';
import '../../../../shared/widgets/app_icons.dart';
import '../../../../shared/widgets/wts_menu.dart';
import '../../../../shared/widgets/glass_sheet.dart';
import '../../../../shared/widgets/wts_dialog.dart';

import 'package:wts/core/l10n/tr_text.dart';

/// Titik temu favorit untuk COD. Yang pertama = utama.
class MeetupPointsScreen extends ConsumerWidget {
  const MeetupPointsScreen({super.key});

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    int index,
    MeetupPoint point,
  ) async {
    final name = TextEditingController(text: point.name);
    final detail = TextEditingController(text: point.detail);
    final saved = await showGlassDialog<bool>(
      context: context,
      builder: (ctx) => WtsDialog(
        title: 'Ubah titik temu',
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              maxLength: 40,
              decoration: const InputDecoration(labelText: 'Nama tempat'),
            ),
            TextField(
              controller: detail,
              maxLength: 60,
              decoration: const InputDecoration(labelText: 'Keterangan'),
            ),
          ],
        ),
        actions: [
          WtsDialogButton(
            label: 'Batal',
            style: WtsDialogButtonStyle.outlinePrimary,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          WtsDialogButton(
            label: 'Simpan',
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );
    final n = name.text.trim();
    final d = detail.text.trim();
    name.dispose();
    detail.dispose();
    if (saved == true && n.isNotEmpty) {
      ref
          .read(profileSettingsProvider.notifier)
          .editMeetupPoint(index, MeetupPoint(name: n, detail: d));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final points = ref.watch(
      profileSettingsProvider.select((s) => s.meetupPoints),
    );
    final c = ref.read(profileSettingsProvider.notifier);

    return ProfileScaffold(
      backgroundColor: Colors.white.surfaceTone,
      title: 'Titik temu favorit',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 6, 2, 18),
            child: Text(
              'Titik ramai di kampus yang sering kamu pakai untuk COD. '
              'Muncul paling atas saat mengajukan kesepakatan.',
              style: pjs(14.5, color: PC.muted.textTone, height: 1.45),
            ),
          ),
          if (points.isEmpty)
            PCard(
              borderColor: Color(0xFFDDE3F3).lineTone,
              children: [
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      'Belum ada titik temu',
                      style: pjs(14, color: PC.muted.textTone),
                    ),
                  ),
                ),
              ],
            )
          else
            PCard(
              borderColor: Color(0xFFDDE3F3).lineTone,
              children: [
                for (var i = 0; i < points.length; i++)
                  _PointRow(
                    point: points[i],
                    primary: i == 0,
                    onMakePrimary: () => c.makePrimaryMeetupPoint(i),
                    onEdit: () => _edit(context, ref, i, points[i]),
                    onDelete: () => c.removeMeetupPoint(i),
                  ),
              ],
            ),
          const SizedBox(height: 18),
          InfoBanner.text(
            'Pilih tempat yang ramai dan terang, serta temui pembeli di '
            'siang hari.',
          ),
        ],
      ),
    );
  }
}

class _PointRow extends StatelessWidget {
  const _PointRow({
    required this.point,
    required this.primary,
    required this.onMakePrimary,
    required this.onEdit,
    required this.onDelete,
  });

  final MeetupPoint point;
  final bool primary;
  final VoidCallback onMakePrimary;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 6, 14),
      child: Row(
        children: [
          TintIcon(
            icon: Icons.location_on_outlined,
            color: Color(0xFFE11D48).textTone,
            bg: Color(0xFFFFE8EA).surfaceTone,
            size: 48,
            radius: 14,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        point.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: pjs(15.5, w: FontWeight.w800),
                      ),
                    ),
                    if (primary) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Color(0xFFE3EBFF).surfaceTone,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'UTAMA',
                          style: pjs(
                            10.5,
                            w: FontWeight.w800,
                            color: Color(0xFF2F4FD6).textTone,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  point.detail,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: pjs(12.5, color: PC.muted.textTone),
                ),
              ],
            ),
          ),
          Builder(
            builder: (btnContext) => IconButton(
              tooltip: 'Menu',
              icon: WIcon(
                Icons.more_horiz_rounded,
                color: Color(0xFF94A3B8).textTone,
              ),
              onPressed: () async {
                final v = await showWtsMenu<String>(
                  btnContext,
                  items: [
                    if (!primary)
                      const WtsMenuItem(
                        value: 'primary',
                        icon: Icons.star_outline_rounded,
                        label: 'Jadikan utama',
                      ),
                    const WtsMenuItem(
                      value: 'edit',
                      icon: Icons.edit_outlined,
                      label: 'Ubah',
                    ),
                    const WtsMenuItem(
                      value: 'delete',
                      icon: Icons.delete_outline_rounded,
                      label: 'Hapus',
                      tone: WtsMenuTone.danger,
                    ),
                  ],
                );
                switch (v) {
                  case 'primary':
                    onMakePrimary();
                  case 'edit':
                    onEdit();
                  case 'delete':
                    onDelete();
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}
