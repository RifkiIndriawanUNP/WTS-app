import 'package:wts/core/theme/dark_palette.dart';
import 'package:flutter/material.dart' hide Text;

import '../../core/l10n/tr_text.dart';
import '../../core/theme/home_ui.dart';

/// Menu urutkan Liquid Glass, dipakai bersama oleh Market dan Komentar.
/// [buttonContext] = context tombol urutkan (menu muncul di bawahnya).
Future<T?> showGlassSortMenu<T>(
  BuildContext buttonContext, {
  required List<T> values,
  required T selected,
  required String Function(T) labelOf,
  Color accent = HomeColors.blue,
}) {
  return showHomePopover<T>(
    buttonContext,
    anchor: HomeAnchor.rectOf(buttonContext),
    width: 190,
    menuHeight: values.length * 46.0 + 12,
    menu: Builder(
      builder: (ctx) => HomeMenuCard(
        children: [
          for (final v in values)
            InkWell(
              onTap: () => Navigator.of(ctx).pop(v),
              child: SizedBox(
                height: 46,
                width: double.infinity,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      labelOf(v),
                      style: HomeText.s(
                        14,
                        weight: v == selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: v == selected ? accent : HomeColors.ink.textTone,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
