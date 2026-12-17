import 'package:flutter/material.dart';

import '../../../../shared/widgets/app_ui.dart';

/// Tab profil (sendiri maupun orang lain): Postingan, Barang, Komentar.
/// Tersimpan bukan tab: dibuka dari kartu "Tersimpan" supaya tidak ada dua
/// pintu ke daftar yang sama.
enum ProfileTab {
  posts('Postingan'),
  market('Barang'),
  comments('Komentar');

  const ProfileTab(this.label);

  final String label;
}

class ProfileTabBar extends StatelessWidget {
  const ProfileTabBar({
    super.key,
    required this.tabs,
    required this.current,
    required this.onChanged,
  });

  final List<ProfileTab> tabs;
  final ProfileTab current;
  final ValueChanged<ProfileTab> onChanged;

  @override
  Widget build(BuildContext context) {
    return UnderlineTabs<ProfileTab>(
      items: tabs,
      current: current,
      labelOf: (t) => t.label,
      onChanged: onChanged,
      padding: const EdgeInsets.symmetric(horizontal: 4),
    );
  }
}
