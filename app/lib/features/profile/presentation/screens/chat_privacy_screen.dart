import 'package:wts/core/theme/dark_palette.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/profile_settings_providers.dart';
import '../../../../shared/widgets/app_ui.dart';
import 'package:wts/core/l10n/tr_text.dart';

/// "Siapa yang bisa chat kamu": pilih satu dari tiga opsi.
class ChatPrivacyScreen extends ConsumerWidget {
  const ChatPrivacyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(
      profileSettingsProvider.select((s) => s.chatAudience),
    );
    final controller = ref.read(profileSettingsProvider.notifier);

    return ProfileScaffold(
      backgroundColor: Colors.white.surfaceTone,
      title: 'Siapa yang bisa chat kamu',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 16),
            child: Text(
              'Atur siapa yang boleh memulai obrolan baru denganmu. '
              'Obrolan yang sudah ada tidak berubah.',
              style: pjs(14.5, color: PC.muted.textTone, height: 1.45),
            ),
          ),
          PCard(
            borderColor: Color(0xFFDDE3F3).lineTone,
            radius: 24,
            children: [
              for (final option in ChatAudience.values)
                _OptionRow(
                  option: option,
                  selected: option == current,
                  onTap: () => controller.setChatAudience(option),
                ),
            ],
          ),
          const SizedBox(height: 18),
          InfoBanner.text(
            'Kamu selalu bisa memblokir akun tertentu dari profilnya, '
            'apa pun pilihan di atas.',
          ),
        ],
      ),
    );
  }
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final ChatAudience option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: option.title,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 26,
                height: 26,
                margin: const EdgeInsets.only(top: 1),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.surfaceTone,
                  border: Border.all(
                    color: (selected ? PC.primary.lineTone : Color(0xFFCBD5E1).lineTone)
                        .lineTone,
                    width: selected ? 2 : 1.6,
                  ),
                ),
                child: selected
                    ? Center(
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: PC.primary.surfaceTone,
                            shape: BoxShape.circle,
                          ),
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      option.title,
                      style: pjs(16, w: FontWeight.w800, height: 1.3),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      option.description,
                      style: pjs(13, color: PC.muted.textTone, height: 1.4),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
