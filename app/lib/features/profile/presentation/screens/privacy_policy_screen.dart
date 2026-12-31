import 'package:wts/core/theme/dark_palette.dart';
import 'package:flutter/material.dart' hide Text;

import '../../../../shared/widgets/app_ui.dart';
import '../../../../shared/widgets/app_icons.dart';
import 'package:wts/core/l10n/tr_text.dart';

class _Section {
  const _Section(this.title, this.items);

  final String title;

  /// (label tebal, isi). Label boleh kosong.
  final List<(String, String)> items;
}

const List<_Section> _sections = [
  _Section('Data yang kami kumpulkan', [
    ('Akun', 'nama, jurusan, angkatan, dan foto profil.'),
    ('Verifikasi', 'foto kartu mahasiswa, hanya untuk memastikan kamu mahasiswa.'),
    ('Aktivitas', 'postingan, komentar, chat, dan kesepakatan.'),
    ('Perangkat', 'jenis perangkat dan versi aplikasi, untuk memperbaiki masalah.'),
  ]),
  _Section('Cara kami memakai datamu', [
    ('Layanan', 'menjalankan postingan, chat, dan transaksi antar mahasiswa.'),
    ('Keamanan', 'mencegah penipuan dan menegakkan aturan komunitas.'),
    ('Perbaikan', 'memahami masalah teknis agar aplikasi makin stabil.'),
  ]),
  _Section('Postingan anonim', [
    ('Tampilan', 'namamu tidak muncul ke pengguna lain.'),
    (
      'Sistem',
      'identitas penulis tetap tersimpan dan hanya dapat dibuka admin untuk '
          'penegakan aturan; setiap pembukaan dicatat.',
    ),
  ]),
  _Section('Siapa yang bisa melihat datamu', [
    ('Pengguna lain', 'hanya profil publik: username, jurusan, bio, dan foto.'),
    ('Email kampus', 'tidak pernah ditampilkan ke pengguna lain.'),
    ('Admin', 'hanya untuk moderasi dan bantuan, dengan pencatatan akses.'),
  ]),
  _Section('Penyimpanan dan penghapusan', [
    ('Penyimpanan', 'akun yang tidak masuk selama 6 bulan akan dihapus.'),
    (
      'Penghapusan',
      'kamu dapat menghapus akunmu kapan saja dari Pengaturan; profil, '
          'postingan, komentar, dan chat ikut dihapus.',
    ),
  ]),
];

/// Kebijakan Privasi: ringkasan singkat + isi kebijakan yang bisa dibuka.
class PrivacyPolicyScreen extends StatefulWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  State<PrivacyPolicyScreen> createState() => _PrivacyPolicyScreenState();
}

class _PrivacyPolicyScreenState extends State<PrivacyPolicyScreen> {
  int? _open = 0;

  @override
  Widget build(BuildContext context) {
    return ProfileScaffold(
      backgroundColor: Colors.white.surfaceTone,
      title: 'Kebijakan Privasi',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
        children: [
          const SectionLabel('Ringkasan singkat'),
          PCard(
            borderColor: Color(0xFFDDE3F3).lineTone,
            radius: 26,
            divided: false,
            children: [
              _SummaryRow(
                icon: Icons.verified_user_outlined,
                color: Color(0xFF059669).textTone,
                bg: Color(0xFFE5F8EE).surfaceTone,
                text:
                    'Kami hanya meminta data yang perlu untuk memastikan kamu '
                    'mahasiswa dan transaksi berjalan aman.',
              ),
              _SummaryRow(
                icon: Icons.visibility_outlined,
                color: Color(0xFF9333EA),
                bg: Color(0xFFF5EDFF).surfaceTone,
                text:
                    'Postingan anonim tidak menampilkan namamu ke pengguna lain.',
              ),
              _SummaryRow(
                icon: Icons.lock_person_outlined,
                color: PC.primary.textTone,
                bg: Color(0xFFE8F1FF).surfaceTone,
                text:
                    'Kami tidak menjual datamu, dan alamat rumahmu tidak '
                    'pernah disimpan atau ditampilkan.',
              ),
            ],
          ),
          const SectionLabel('Isi kebijakan'),
          PCard(
            borderColor: Color(0xFFDDE3F3).lineTone,
            radius: 22,
            children: [
              for (var i = 0; i < _sections.length; i++)
                _PolicyRow(
                  number: i + 1,
                  section: _sections[i],
                  open: _open == i,
                  onTap: () => setState(() => _open = _open == i ? null : i),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.icon,
    required this.color,
    required this.bg,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final Color bg;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          TintIcon(
            icon: icon,
            color: color,
            bg: bg,
            size: 42,
            iconSize: 21,
            radius: 14,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              text,
              style: pjs(13.5, w: FontWeight.w500, height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}

class _PolicyRow extends StatelessWidget {
  const _PolicyRow({
    required this.number,
    required this.section,
    required this.open,
    required this.onTap,
  });

  final int number;
  final _Section section;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      expanded: open,
      label: section.title,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Color(0xFFE0EBFF).surfaceTone,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$number',
                      style: pjs(12.5, w: FontWeight.w800, color: PC.primary.textTone),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      section.title,
                      style: pjs(15.5, w: FontWeight.w800),
                    ),
                  ),
                  WIcon(
                    open
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: Color(0xFF475569).textTone,
                  ),
                ],
              ),
              if (open) ...[
                const SizedBox(height: 14),
                for (final (label, body) in section.items)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(6, 0, 8, 14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          margin: const EdgeInsets.only(top: 8, right: 12),
                          decoration: BoxDecoration(
                            color: PC.primary.surfaceTone,
                            shape: BoxShape.circle,
                          ),
                        ),
                        Expanded(
                          child: Text.rich(
                            TextSpan(
                              style: pjs(14, color: PC.muted.textTone, height: 1.5),
                              children: [
                                TextSpan(
                                  text: '$label: ',
                                  style: pjs(
                                    14,
                                    w: FontWeight.w800,
                                    color: PC.ink.textTone,
                                    height: 1.5,
                                  ),
                                ),
                                TextSpan(text: body),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
