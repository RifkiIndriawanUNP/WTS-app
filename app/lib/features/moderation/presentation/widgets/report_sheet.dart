import 'package:wts/core/theme/dark_palette.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/home_ui.dart';
import '../../data/report_repository.dart';
import '../../domain/report.dart';
import '../providers/report_providers.dart';
import '../../../../shared/widgets/glass_sheet.dart';
import 'package:wts/core/l10n/tr_text.dart';

/// Lembar "Laporkan". Mengembalikan true bila laporan terkirim.
/// Setelah itu tampilkan pesan terima kasih (lihat [showReportSentSnack]).
Future<bool> showReportSheet(
  BuildContext context, {
  required ReportTarget target,
  required String targetId,
}) async {
  final sent = await showHomeSheet<bool>(
    context,
    builder: (ctx) => _ReportForm(target: target, targetId: targetId),
  );
  return sent ?? false;
}

void showReportSentSnack(BuildContext context) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      glassSnackBar('Terima kasih. Laporanmu akan ditinjau moderator.'),
    );
}

class _ReportForm extends ConsumerStatefulWidget {
  const _ReportForm({required this.target, required this.targetId});

  final ReportTarget target;
  final String targetId;

  @override
  ConsumerState<_ReportForm> createState() => _ReportFormState();
}

class _ReportFormState extends ConsumerState<_ReportForm> {
  final TextEditingController _note = TextEditingController();
  ReportReason? _reason;
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final reason = _reason;
    if (reason == null || _sending) {
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await ref
          .read(reportRepositoryProvider)
          .submit(
            target: widget.target,
            targetId: widget.targetId,
            reason: reason,
            note: _note.text.trim().isEmpty ? null : _note.text.trim(),
          );
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } on ReportException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _sending = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      children: [
        Text(
          'Laporkan ${widget.target.label}',
          style: HomeText.s(20, weight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          'Pilih alasan yang paling sesuai. Laporanmu rahasia, yang dilaporkan tidak tahu siapa pelapornya.',
          style: HomeText.s(13, color: HomeColors.muted.textTone, height: 1.4),
        ),
        const SizedBox(height: 12),
        for (final r in ReportReason.forTarget(widget.target))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _OptionRow(
              label: r.labelFor(widget.target),
              selected: _reason == r,
              onTap: _sending ? null : () => setState(() => _reason = r),
            ),
          ),
        const SizedBox(height: 8),
        Text('Catatan (opsional)', style: HomeText.s(16, weight: FontWeight.w700)),
        const SizedBox(height: 8),
        TextField(
          controller: _note,
          enabled: !_sending,
          minLines: 3,
          maxLines: 4,
          maxLength: ReportRules.noteMax,
          style: HomeText.s(14),
          decoration: InputDecoration(
            hintText: 'Jelaskan singkat apa yang bermasalah...',
            hintStyle: HomeText.s(13, color: HomeColors.faint.textTone),
            filled: true,
            fillColor: Colors.white.surfaceTone,
            contentPadding: const EdgeInsets.all(14),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: Color(0xFFE1E7F5).lineTone, width: 1.5),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: HomeColors.blue.lineTone, width: 1.5),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: Color(0xFFE1E7F5).lineTone, width: 1.5),
            ),
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(_error!, style: HomeText.s(13, color: HomeColors.danger.textTone)),
          ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: HomeOutlineButton(
                label: 'Batal',
                onTap: _sending ? null : () => Navigator.of(context).pop(false),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: HomeGradientButton(
                label: 'Kirim laporan',
                loading: _sending,
                onTap: _reason == null ? null : _submit,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: (selected ? HomeColors.tint : Colors.white).surfaceTone,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: (selected ? HomeColors.blue.lineTone : Color(0xFFE1E7F5).lineTone).lineTone,
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: (selected ? HomeColors.blue.lineTone : Color(0xFFD5DBEA).lineTone).lineTone,
                    width: 2.5,
                  ),
                ),
                child: selected
                    ? Center(
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: HomeColors.blue.surfaceTone,
                          ),
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(label, style: HomeText.s(15, weight: FontWeight.w700)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
