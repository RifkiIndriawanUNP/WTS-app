import 'package:wts/core/theme/dark_palette.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/home_ui.dart';
import '../../domain/post.dart';
import '../providers/home_shortcut_providers.dart';
import '../../../../shared/widgets/app_icons.dart';
import '../../../../shared/widgets/glass_sheet.dart';
import 'package:wts/core/l10n/tr_text.dart';

/// Lembar "tanda +": tambah/lepas kategori pintasan di baris atas Home.
Future<void> showShortcutEditor(BuildContext context, List<PostTag> tags) {
  return showHomeSheet<void>(
    context,
    builder: (_) => _ShortcutEditor(tags: tags),
  );
}

class _ShortcutEditor extends ConsumerWidget {
  const _ShortcutEditor({required this.tags});

  final List<PostTag> tags;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chosen = ref.watch(homeShortcutsProvider);
    final notifier = ref.read(homeShortcutsProvider.notifier);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Kategori pintasan',
            style: HomeText.s(20, weight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'Pilih kategori yang tampil di baris atas Home. "Semua" selalu ada. '
            'Minimal ${HomeShortcutRules.minTags} kategori lain '
            '(${chosen.length} dipilih).',
            style: HomeText.s(13, color: HomeColors.muted.textTone, height: 1.4),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              // "Semua" terkunci.
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                decoration: BoxDecoration(
                  color: HomeColors.chipBg.surfaceTone,
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    WIcon(Icons.lock_outline_rounded, size: 16, color: HomeColors.muted.textTone),
                    const SizedBox(width: 6),
                    Text(
                      'Semua',
                      style: HomeText.s(15, weight: FontWeight.w600, color: HomeColors.muted.textTone),
                    ),
                  ],
                ),
              ),
              for (final t in tags)
                HomeChoiceChip(
                  label: t.name,
                  selected: chosen.contains(t.slug),
                  onTap: () {
                    final ok = notifier.toggle(t.slug);
                    if (!ok) {
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          glassSnackBar(
                            'Minimal ${HomeShortcutRules.minTags} kategori selain "Semua".',
                          ),
                        );
                    }
                  },
                ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: HomeOutlineButton(
                  label: 'Kembalikan bawaan',
                  onTap: notifier.reset,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: HomeGradientButton(
                  label: 'Selesai',
                  onTap: () => Navigator.of(context).pop(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
