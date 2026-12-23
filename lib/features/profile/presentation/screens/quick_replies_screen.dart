import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/profile_settings_providers.dart';
import '../../../../shared/widgets/app_ui.dart';
import '../../../../shared/widgets/app_icons.dart';
import '../../../../shared/widgets/wts_menu.dart';
import '../../../../shared/widgets/glass_sheet.dart';
import '../../../../shared/widgets/wts_dialog.dart';
import 'package:wts/core/l10n/tr_text.dart';

/// Chat cepat: daftar pesan sekali ketuk. Tahan dan geser untuk mengurutkan.
class QuickRepliesScreen extends ConsumerWidget {
  const QuickRepliesScreen({super.key});

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref, {
    int? index,
    String initial = '',
  }) async {
    final text = await showGlassDialog<String>(
      context: context,
      builder: (_) => _TextDialog(
        title: index == null ? 'Tambah chat cepat' : 'Ubah chat cepat',
        hint: 'Tulis pesan',
        initial: initial,
        maxLength: ProfileSettings.quickReplyMaxLength,
      ),
    );
    if (text == null || text.trim().isEmpty) {
      return;
    }
    final c = ref.read(profileSettingsProvider.notifier);
    if (index == null) {
      c.addQuickReply(text);
    } else {
      c.editQuickReply(index, text);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final replies = ref.watch(
      profileSettingsProvider.select((s) => s.quickReplies),
    );
    final c = ref.read(profileSettingsProvider.notifier);
    final full = replies.length >= ProfileSettings.maxQuickReplies;

    return ProfileScaffold(
      backgroundColor: Colors.white,
      title: 'Chat cepat',
      bottom: PillButton(
        label: 'Tambah chat cepat',
        icon: Icons.add_rounded,
        color: const Color(0xFF2B5BF6),
        height: 54,
        onTap: full
            ? () => showSnack(
                context,
                'Maksimal ${ProfileSettings.maxQuickReplies} chat cepat',
              )
            : () => _edit(context, ref),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 10, 0, 18),
            child: Text(
              'Balas lebih cepat dengan satu ketukan. Pesan ini muncul di atas '
              'kolom pesan saat kamu mengobrol. Tahan dan geser untuk mengubah '
              'urutan.',
              style: pjs(14, color: PC.muted, height: 1.45),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 0, 0, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'PESAN SAYA',
                    style: pjs(
                      12.5,
                      w: FontWeight.w700,
                      color: PC.label,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
                Text(
                  '${replies.length} dari ${ProfileSettings.maxQuickReplies}',
                  style: pjs(13, color: PC.label),
                ),
              ],
            ),
          ),
          if (replies.isEmpty)
            PCard(
              borderColor: const Color(0xFFDDE3F3),
              children: [
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      'Belum ada chat cepat',
                      style: pjs(14, color: PC.muted),
                    ),
                  ),
                ),
              ],
            )
          else
            DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF2563EB).withValues(alpha: 0.06),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Material(
                  color: Colors.white,
                  child: ReorderableListView(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    buildDefaultDragHandles: false,
                    // ignore: deprecated_member_use
                    onReorder: c.reorderQuickReply,
                    children: [
                      for (var i = 0; i < replies.length; i++)
                        _ReplyRow(
                          key: ValueKey('qr_${i}_${replies[i]}'),
                          index: i,
                          text: replies[i],
                          last: i == replies.length - 1,
                          onEdit: () => _edit(
                            context,
                            ref,
                            index: i,
                            initial: replies[i],
                          ),
                          onDelete: () => c.removeQuickReply(i),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 18),
          InfoBanner.text(
            'Pesan dikirim apa adanya. Jangan masukkan nomor telepon atau '
            'data pribadi.',
          ),
        ],
      ),
    );
  }
}

class _ReplyRow extends StatelessWidget {
  const _ReplyRow({
    super.key,
    required this.index,
    required this.text,
    required this.last,
    required this.onEdit,
    required this.onDelete,
  });

  final int index;
  final String text;
  final bool last;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return ReorderableDelayedDragStartListener(
      index: index,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: last
              ? null
              : const Border(bottom: BorderSide(color: PC.line)),
        ),
        padding: const EdgeInsets.fromLTRB(14, 0, 4, 0),
        height: 56,
        child: Row(
          children: [
            const WIcon(
              Icons.drag_indicator_rounded,
              size: 22,
              color: Color(0xFF94A3B8),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: pjs(15.5, w: FontWeight.w700),
              ),
            ),
            Builder(
              builder: (btnContext) => IconButton(
                tooltip: 'Menu',
                icon: const WIcon(
                  Icons.more_horiz_rounded,
                  color: Color(0xFF475569),
                ),
                onPressed: () async {
                  final v = await showWtsMenu<String>(
                    btnContext,
                    items: const [
                      WtsMenuItem(
                        value: 'edit',
                        icon: Icons.edit_outlined,
                        label: 'Ubah',
                      ),
                      WtsMenuItem(
                        value: 'delete',
                        icon: Icons.delete_outline_rounded,
                        label: 'Hapus',
                        tone: WtsMenuTone.danger,
                      ),
                    ],
                  );
                  if (v == 'edit') {
                    onEdit();
                  } else if (v == 'delete') {
                    onDelete();
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Dialog satu isian teks.
class _TextDialog extends StatefulWidget {
  const _TextDialog({
    required this.title,
    required this.hint,
    required this.initial,
    required this.maxLength,
  });

  final String title;
  final String hint;
  final String initial;
  final int maxLength;

  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  late final TextEditingController _c = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WtsDialog(
      title: widget.title,
      content: TextField(
        controller: _c,
        autofocus: true,
        maxLength: widget.maxLength,
        style: pjs(15, w: FontWeight.w600),
        decoration: InputDecoration(hintText: widget.hint),
        onSubmitted: (v) => Navigator.of(context).pop(v),
      ),
      actions: [
        WtsDialogButton(
          label: 'Batal',
          style: WtsDialogButtonStyle.outlinePrimary,
          onPressed: () => Navigator.of(context).pop(),
        ),
        WtsDialogButton(
          label: 'Simpan',
          onPressed: () => Navigator.of(context).pop(_c.text),
        ),
      ],
    );
  }
}
