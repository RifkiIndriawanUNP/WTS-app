import 'package:wts/core/theme/dark_palette.dart';
import 'package:flutter/material.dart' hide Text;

import 'app_icons.dart';
import 'app_ui.dart';
import 'package:wts/core/l10n/tr_text.dart';

/// Halaman sementara untuk tab fitur yang belum dibuat. Ganti dengan layar
/// asli di `core/router/app_tabs.dart`.
class FeaturePlaceholder extends StatelessWidget {
  const FeaturePlaceholder({
    super.key,
    required this.title,
    required this.description,
    required this.icon,
    this.owner,
  });

  final String title;
  final String description;
  final WtsIcon icon;

  /// Keterangan pemilik fitur (untuk pengembang).
  final String? owner;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(32, 0, 32, 90),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: Colors.white.surfaceTone,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: AppIcon(icon, size: 28, color: PC.primary.textTone),
                ),
              ),
              const SizedBox(height: 16),
              Text(title, style: pjs(20, w: FontWeight.w800)),
              if (owner != null) ...[
                const SizedBox(height: 2),
                Text('($owner)', style: pjs(12, color: PC.muted.textTone)),
              ],
              const SizedBox(height: 10),
              Text(
                description,
                textAlign: TextAlign.center,
                style: pjs(13.5, color: PC.muted.textTone, height: 1.4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
