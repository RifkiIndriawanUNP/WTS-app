import 'package:wts/core/theme/dark_palette.dart';
import 'package:wts/shared/widgets/skeletons.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:wts/shared/widgets/common_widgets.dart' show EmptyMascots;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/format.dart';
import '../../domain/my_report.dart';
import '../providers/my_reports_providers.dart';
import '../../../../shared/widgets/app_ui.dart';
import 'package:wts/core/l10n/tr_text.dart';

enum _ReportFilter {
  all('Semua'),
  processing('Diproses'),
  done('Selesai');

  const _ReportFilter(this.label);

  final String label;
}

/// Laporan saya: status laporan yang pernah dikirim pengguna.
class MyReportsScreen extends ConsumerStatefulWidget {
  const MyReportsScreen({super.key});

  @override
  ConsumerState<MyReportsScreen> createState() => _MyReportsScreenState();
}

class _MyReportsScreenState extends ConsumerState<MyReportsScreen> {
  _ReportFilter _filter = _ReportFilter.all;

  bool _match(MyReport r) => switch (_filter) {
    _ReportFilter.all => true,
    _ReportFilter.processing => !r.status.isDone,
    _ReportFilter.done => r.status.isDone,
  };

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(myReportsProvider);
    return ProfileScaffold(
      backgroundColor: Colors.white.surfaceTone,
      title: 'Laporan saya',
      body: Column(
        children: [
          UnderlineTabs<_ReportFilter>(
            items: _ReportFilter.values,
            current: _filter,
            labelOf: (f) => f.label,
            onChanged: (f) => setState(() => _filter = f),
          ),
          Expanded(
            child: async.when(
              loading: () => Skeleton.list(),
              error: (_, _) => ProfileNotice(
                icon: Icons.cloud_off_rounded,
                title: 'Gagal memuat',
                message: 'Laporanmu tidak bisa dimuat sekarang.',
                actionLabel: 'Coba lagi',
                onAction: () => ref.invalidate(myReportsProvider),
              ),
              data: (all) {
                final items = all.where(_match).toList();
                if (items.isEmpty) {
                  return const ProfileNotice(
                    icon: Icons.flag_outlined,
                    mascot: EmptyMascots.noReports,
                    title: 'Belum ada laporan',
                    message: 'Laporan yang kamu kirim akan muncul di sini.',
                  );
                }
                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  children: [
                    PCard(
                      borderColor: Color(0xFFDDE3F3).lineTone,
                      radius: 22,
                      children: [for (final r in items) _ReportRow(report: r)],
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportRow extends StatelessWidget {
  const _ReportRow({required this.report});

  final MyReport report;

  @override
  Widget build(BuildContext context) {
    final (Color fg, Color bg) = switch (report.status) {
      MyReportStatus.reviewing => (
        const Color(0xFF92400E),
        const Color(0xFFFEF3C7),
      ),
      MyReportStatus.actioned => (
        const Color(0xFF15803D),
        const Color(0xFFDCFCE7),
      ),
      MyReportStatus.dismissed => (
        const Color(0xFF475569),
        const Color(0xFFE2E8F0),
      ),
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${report.code} · ${report.kind}',
                  style: pjs(13.5, w: FontWeight.w700, color: PC.primary.textTone),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: bg.surfaceTone,
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(
                  report.status.label,
                  style: pjs(12.5, w: FontWeight.w800, color: fg),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(report.title, style: pjs(17, w: FontWeight.w800, height: 1.3)),
          const SizedBox(height: 4),
          Text(
            'Alasan: ${report.reason} · ${Fmt.ago(report.createdAt)}',
            style: pjs(13, color: PC.muted.textTone, height: 1.4),
          ),
          if (report.note != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Color(0xFFF1F5F9).surfaceTone,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                report.note!,
                style: pjs(13.5, color: Color(0xFF334155).textTone, height: 1.4),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
