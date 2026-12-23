import 'package:flutter/material.dart' hide Text;

import '../../../../core/theme/home_ui.dart';
import '../../../../core/theme/dark_filter.dart';
import '../../../../shared/widgets/app_icons.dart';
import '../../../../shared/widgets/common_widgets.dart' show EmptyMascots;
import 'package:wts/core/l10n/tr_text.dart';

/// Keadaan kosong feed (belum ada postingan / tidak ada yang cocok dengan filter).
class FeedEmpty extends StatelessWidget {
  const FeedEmpty({super.key, required this.filtered, this.onReset});

  final bool filtered;
  final VoidCallback? onReset;

  @override
  Widget build(BuildContext context) {
    return _Message(
      mascot: filtered ? EmptyMascots.search : EmptyMascots.noPosts,
      icon: filtered ? Icons.filter_alt_off_outlined : Icons.forum_outlined,
      title: filtered
          ? 'Tidak ada postingan yang cocok'
          : 'Linimasa masih sepi',
      message: filtered
          ? 'Coba ganti tag atau filter, atau jadi yang pertama memposting.'
          : 'Jadilah yang pertama membagikan sesuatu untuk teman kampusmu.',
      action: filtered && onReset != null
          ? SizedBox(
              width: 200,
              child: HomeGradientButton(label: 'Reset filter', onTap: onReset),
            )
          : null,
    );
  }
}

/// Keadaan error memuat feed pertama.
class FeedError extends StatelessWidget {
  const FeedError({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return _Message(
      mascot: EmptyMascots.offline,
      icon: Icons.cloud_off_rounded,
      title: 'Linimasa gagal dimuat',
      message: message,
      action: SizedBox(
        width: 200,
        child: HomeGradientButton(label: 'Coba lagi', onTap: onRetry),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.mascot,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final String mascot;
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(32, 56, 32, 40),
      child: Column(
        children: [
          Undarken(
            child: Image.asset(
              mascot,
              width: 190,
              fit: BoxFit.contain,
              errorBuilder: (_, error, _) {
                debugPrint('Maskot gagal dimuat: $mascot ($error)');
                return WIcon(icon, size: 52, color: HomeColors.faint);
              },
            ),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: HomeText.s(17, weight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: HomeText.s(
              14,
              color: HomeColors.muted,
              height: 1.45,
            ),
          ),
          if (action != null) ...[const SizedBox(height: 20), action!],
        ],
      ),
    );
  }
}
