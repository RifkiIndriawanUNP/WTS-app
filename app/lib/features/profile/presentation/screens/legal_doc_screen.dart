import 'package:wts/core/theme/dark_palette.dart';
import 'package:flutter/material.dart' hide Text;

import '../../../../shared/widgets/app_ui.dart';
import '../../../auth/domain/legal_texts.dart';
import 'package:wts/core/l10n/tr_text.dart';

/// Halaman dokumen hukum (Syarat dan Ketentuan, Aturan Komunitas).
class LegalDocScreen extends StatelessWidget {
  const LegalDocScreen({super.key, required this.title, required this.sections});

  final String title;
  final List<LegalSection> sections;

  @override
  Widget build(BuildContext context) {
    return ProfileScaffold(
      title: title,
      backgroundColor: Colors.white.surfaceTone,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
        children: [
          Text(
            'Ringkasan draf; dokumen resmi menyusul sebelum rilis kampus.',
            style: pjs(14, color: PC.muted.textTone, height: 1.45),
          ),
          const SizedBox(height: 22),
          for (final (heading, body) in sections) ...[
            Text(heading, style: pjs(18, w: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(body, style: pjs(15.5, color: PC.muted.textTone, height: 1.55)),
            const SizedBox(height: 22),
          ],
        ],
      ),
    );
  }
}
