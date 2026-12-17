import 'package:flutter/material.dart';

import '../../../../shared/widgets/app_ui.dart';
import '../../../../shared/widgets/app_icons.dart';

class _Topic {
  const _Topic(this.id, this.label, this.icon, this.color, this.bg);

  final String id;
  final String label;
  final IconData icon;
  final Color color;
  final Color bg;
}

class _Faq {
  const _Faq(this.topic, this.question, this.answer);

  final String topic;
  final String question;
  final String answer;
}

const List<_Topic> _topics = [
  _Topic('mulai', 'Memulai', Icons.person_outline_rounded, PC.primary,
      Color(0xFFE8F1FF)),
  _Topic('jual', 'Jual dan beli', Icons.shopping_bag_outlined,
      Color(0xFF9A3412), Color(0xFFFFF0E0)),
  _Topic('cod', 'Kesepakatan dan COD', Icons.location_on_outlined,
      Color(0xFFD97706), Color(0xFFFFF7D6)),
  _Topic('aman', 'Keamanan akun', Icons.verified_user_outlined,
      Color(0xFF059669), Color(0xFFDDFBEC)),
  _Topic('anonim', 'Postingan dan anonim', Icons.chat_bubble_outline_rounded,
      Color(0xFF7C3AED), Color(0xFFF5EDFF)),
  _Topic('verif', 'Verifikasi', Icons.description_outlined, Color(0xFFE11D48),
      Color(0xFFFFE8EA)),
];

const List<_Faq> _faqs = [
  _Faq(
    'cod',
    'Bagaimana cara COD yang aman?',
    'Bertemu di titik ramai di kampus, periksa barang dulu, lalu bayar '
        'langsung. Jangan membayar sebelum bertemu.',
  ),
  _Faq(
    'verif',
    'Kenapa akunku belum terverifikasi?',
    'Verifikasi memakai email kampus dan foto kartu mahasiswa. Pastikan foto '
        'terbaca jelas. Bila masih tertunda lebih dari 2 hari kerja, hubungi admin.',
  ),
  _Faq(
    'anonim',
    'Bisakah postingan anonim dilacak?',
    'Pengguna lain tidak bisa melihat namamu. Identitas penulis tetap '
        'tersimpan di sistem dan hanya bisa dibuka admin untuk penegakan '
        'aturan; setiap pembukaan dicatat.',
  ),
  _Faq(
    'mulai',
    'Bagaimana cara membuat postingan pertama?',
    'Buka tab Home, ketuk tombol buat postingan, pilih 1–2 tag, tulis isinya, '
        'lalu kirim.',
  ),
  _Faq(
    'jual',
    'Bagaimana cara menjual barang?',
    'Buka tab Market, pilih tambah barang, isi foto, harga, dan titik temu. '
        'Barang tampil di profilmu pada tab Barang.',
  ),
  _Faq(
    'aman',
    'Bagaimana jika akunku diretas?',
    'Segera keluar dari semua perangkat dan hubungi admin lewat tombol '
        'Hubungi admin di bawah.',
  ),
];

/// Pusat bantuan: pencarian, topik, dan pertanyaan umum.
class HelpCenterScreen extends StatefulWidget {
  const HelpCenterScreen({super.key});

  @override
  State<HelpCenterScreen> createState() => _HelpCenterScreenState();
}

class _HelpCenterScreenState extends State<HelpCenterScreen> {
  final TextEditingController _query = TextEditingController();
  String? _topic;
  int? _open = 0;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  List<_Faq> get _visible {
    final q = _query.text.trim().toLowerCase();
    return [
      for (final f in _faqs)
        if ((_topic == null || f.topic == _topic) &&
            (q.isEmpty ||
                f.question.toLowerCase().contains(q) ||
                f.answer.toLowerCase().contains(q)))
          f,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final faqs = _visible;
    return ProfileScaffold(
      title: 'Pusat bantuan',
      bottom: PillButton(
        label: 'Hubungi admin',
        icon: Icons.chat_bubble_outline_rounded,
        color: const Color(0xFF2B5BF6),
        onTap: () => showSnack(
          context,
          'Chat dengan admin belum tersedia di versi preview',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
        children: [
          Container(
            height: 54,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF2563EB).withValues(alpha: 0.06),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                const WIcon(Icons.search_rounded, color: Color(0xFF94A3B8)),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _query,
                    onChanged: (_) => setState(() => _open = null),
                    style: pjs(15, w: FontWeight.w600),
                    decoration: InputDecoration(
                      hintText: 'Cari bantuan...',
                      hintStyle: pjs(15, color: const Color(0xFF94A3B8)),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      isCollapsed: true,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SectionLabel('Topik'),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.02,
            children: [
              for (final t in _topics)
                _TopicTile(
                  topic: t,
                  selected: _topic == t.id,
                  onTap: () => setState(() {
                    _topic = _topic == t.id ? null : t.id;
                    _open = null;
                  }),
                ),
            ],
          ),
          const SectionLabel('Pertanyaan umum'),
          if (faqs.isEmpty)
            PCard(
              children: [
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      'Tidak ada hasil',
                      style: pjs(14, color: PC.muted),
                    ),
                  ),
                ),
              ],
            )
          else
            PCard(
              radius: 22,
              children: [
                for (var i = 0; i < faqs.length; i++)
                  _FaqRow(
                    faq: faqs[i],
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

class _TopicTile extends StatelessWidget {
  const _TopicTile({
    required this.topic,
    required this.selected,
    required this.onTap,
  });

  final _Topic topic;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: topic.label,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: selected ? PC.primary : Colors.transparent,
                width: 1.6,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TintIcon(
                  icon: topic.icon,
                  color: topic.color,
                  bg: topic.bg,
                  size: 40,
                  iconSize: 20,
                  radius: 12,
                ),
                const Spacer(),
                Text(
                  topic.label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: pjs(13, w: FontWeight.w800, height: 1.25),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FaqRow extends StatelessWidget {
  const _FaqRow({required this.faq, required this.open, required this.onTap});

  final _Faq faq;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      expanded: open,
      label: faq.question,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      faq.question,
                      style: pjs(15, w: FontWeight.w800, height: 1.3),
                    ),
                  ),
                  WIcon(
                    open
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: const Color(0xFF475569),
                  ),
                ],
              ),
              if (open) ...[
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Text(
                    faq.answer,
                    style: pjs(14, color: PC.muted, height: 1.5),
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
