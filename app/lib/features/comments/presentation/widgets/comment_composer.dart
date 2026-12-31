import 'package:wts/core/theme/dark_palette.dart';
import 'package:flutter/material.dart' hide Text;

import '../../../../core/theme/home_ui.dart';
import '../../domain/comment.dart';
import '../../../../shared/widgets/app_icons.dart';
import 'package:wts/core/l10n/tr_text.dart';

/// Bilah tulis komentar di dasar layar detail: kapsul putih berbayang dengan
/// avatar, kolom ketik, dan tombol kirim. Menampung mode balas / ubah
/// (baris kecil di atas input) dan keadaan "komentar ditutup".
class CommentComposer extends StatelessWidget {
  const CommentComposer({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.initials,
    this.avatarPath,
    this.username,
    this.closed = false,
    this.sending = false,
    this.replyingTo,
    this.editing = false,
    required this.onSend,
    required this.onCancelMode,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String initials;
  final String? avatarPath;
  final String? username;
  final bool closed;
  final bool sending;

  /// Nama yang sedang dibalas (null = komentar utama).
  final String? replyingTo;
  final bool editing;
  final VoidCallback onSend;
  final VoidCallback onCancelMode;

  @override
  Widget build(BuildContext context) {
    final modeLabel = editing
        ? 'Mengubah komentar'
        : (replyingTo != null ? 'Membalas $replyingTo' : null);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
      child: Material(
        color: Colors.white.surfaceTone,
        elevation: 0,
        borderRadius: BorderRadius.circular(30),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: Color(0xFFE3E8F5).lineTone),
          ),
          padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
          child: closed
              ? Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 4,
                  ),
                  child: Row(
                    children: [
                      WIcon(
                        Icons.lock_outline_rounded,
                        color: HomeColors.muted.textTone,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Komentar ditutup',
                        style: HomeText.s(14, color: HomeColors.muted.textTone),
                      ),
                    ],
                  ),
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (modeLabel != null)
                      Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.fromLTRB(12, 2, 2, 2),
                        decoration: BoxDecoration(
                          color: HomeColors.softBlue.withValues(alpha: 0.6).surfaceTone,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          children: [
                            WIcon(
                              editing
                                  ? Icons.edit_outlined
                                  : Icons.reply_rounded,
                              size: 16,
                              color: HomeColors.blue.textTone,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                modeLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: HomeText.s(
                                  12.5,
                                  weight: FontWeight.w600,
                                  color: HomeColors.ink.textTone,
                                ),
                              ),
                            ),
                            // Tombol 'x' pembatal: area ketuk 36x36.
                            Tooltip(
                              message: editing
                                  ? 'Batal mengubah'
                                  : 'Batalkan balasan',
                              child: InkResponse(
                                onTap: sending ? null : onCancelMode,
                                radius: 20,
                                child: Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: Colors.white.surfaceTone,
                                    shape: BoxShape.circle,
                                  ),
                                  // Icon bawaan Flutter (bukan WIcon) agar
                                  // pasti tergambar dengan warna yang jelas.
                                  child: Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                    color: Color(0xFF1E293B).textTone,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        HomeAvatar.soft(
                          initials: initials,
                          imagePath: avatarPath,
                          username: username,
                          size: 38,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: controller,
                            focusNode: focusNode,
                            enabled: !sending,
                            minLines: 1,
                            maxLines: 5,
                            maxLength: CommentRules.bodyMax,
                            textCapitalization: TextCapitalization.sentences,
                            keyboardType: TextInputType.multiline,
                            style: HomeText.s(15),
                            buildCounter:
                                (
                                  context, {
                                  required currentLength,
                                  required isFocused,
                                  required maxLength,
                                }) => currentLength >= (maxLength ?? 0) - 100
                                ? Text('$currentLength/$maxLength')
                                : null,
                            decoration: InputDecoration(
                              hintText: 'Tambah komentar...',
                              hintStyle: HomeText.s(
                                15,
                                color: HomeColors.faint.textTone,
                              ),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              filled: false,
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 10,
                              ),
                            ),
                          ),
                        ),
                        ValueListenableBuilder<TextEditingValue>(
                          valueListenable: controller,
                          builder: (context, value, _) {
                            final ok =
                                CommentRules.validateBody(value.text) == null;
                            return Tooltip(
                              message: editing
                                  ? 'Simpan perubahan'
                                  : 'Kirim komentar',
                              child: Material(
                                color: HomeColors.softBlue.surfaceTone,
                                shape: const CircleBorder(),
                                child: InkWell(
                                  customBorder: const CircleBorder(),
                                  onTap: ok && !sending ? onSend : null,
                                  child: SizedBox(
                                    width: 42,
                                    height: 42,
                                    child: Center(
                                      child: sending
                                          ? const SizedBox(
                                              width: 18,
                                              height: 18,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                              ),
                                            )
                                          : WIcon(
                                              editing
                                                  ? Icons.check_rounded
                                                  : Icons.send_rounded,
                                              size: 22,
                                              color: ok
                                                  ? HomeColors.blue.textTone
                                                  : HomeColors.blue.textTone
                                                        .withValues(alpha: 0.5),
                                            ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}