import 'package:wts/core/theme/dark_palette.dart';
import 'package:flutter/material.dart' hide Text;

import '../../../auth/domain/legal_texts.dart';
import 'legal_doc_screen.dart';
import '../../../../shared/widgets/app_ui.dart';
import 'privacy_policy_screen.dart';
import 'package:wts/core/l10n/tr_text.dart';

/// Kebijakan & ketentuan: pintu ke tiga dokumen.
class LegalMenuScreen extends StatelessWidget {
  const LegalMenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ProfileScaffold(
      backgroundColor: Colors.white.surfaceTone,
      title: 'Kebijakan & ketentuan',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        children: [
          PCard(
            borderColor: Color(0xFFDDE3F3).lineTone,
            radius: 26,
            children: [
              PTile(
                icon: Icons.lock_outline_rounded,
                iconColor: PC.primary.textTone,
                iconBg: Color(0xFFE6F0FE).surfaceTone,
                title: 'Kebijakan privasi',
                subtitle: 'Diperbarui 25 Nov 2026',
                trailing: PTile.chevron,
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => const PrivacyPolicyScreen(),
                  ),
                ),
              ),
              PTile(
                icon: Icons.description_outlined,
                iconColor: Color(0xFFB45309).textTone,
                iconBg: Color(0xFFFEF3C7).surfaceTone,
                title: 'Ketentuan layanan',
                subtitle: 'Aturan memakai WTS',
                trailing: PTile.chevron,
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => const LegalDocScreen(
                      title: 'Syarat dan Ketentuan',
                      sections: kTermsSections,
                    ),
                  ),
                ),
              ),
              PTile(
                icon: Icons.chat_bubble_outline_rounded,
                iconColor: Color(0xFF059669).textTone,
                iconBg: Color(0xFFDFFBED).surfaceTone,
                title: 'Aturan komunitas',
                subtitle: 'Postingan, komentar, dan transaksi',
                trailing: PTile.chevron,
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => const LegalDocScreen(
                      title: 'Aturan Komunitas',
                      sections: kCommunitySections,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
            child: Text(
              'Dengan memakai WTS, kamu menyetujui kebijakan dan '
              'ketentuan di atas.',
              style: pjs(13.5, color: PC.muted.textTone, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}
