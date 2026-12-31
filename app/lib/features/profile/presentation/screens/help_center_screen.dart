import 'package:wts/core/theme/dark_palette.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';

import '../../../../shared/widgets/app_icons.dart';
import '../../../../shared/widgets/app_ui.dart';
import '../../../../shared/widgets/wts_back_button.dart';
import 'contact_admin_screen.dart';
import 'help_data.dart';
import 'help_guide_screen.dart';
import 'package:wts/core/l10n/tr_text.dart';

const Color _kHeaderBlue = Color(0xFF2B50D8);
const Color _kBorder = Color(0xFFD9DFEF);

class _Topic {
  const _Topic(this.guideId, this.label, this.icon, this.color, this.bg, this.border);

  final String guideId;
  final String label;
  final IconData icon;
  final Color color;
  final Color bg;
  final Color border;
}

const List<_Topic> _topics = [
  _Topic('mulai', 'Panduan singkat', Icons.person_outline_rounded,
      Color(0xFF2563EB), Color(0xFFF1F4FF), Color(0xFFDCE3FA)),
  _Topic('jual', 'Jual dan beli', Icons.shopping_bag_outlined,
      Color(0xFFC2410C), Color(0xFFFFF0E6), Color(0xFFF8D9C2)),
  _Topic('cod', 'Kesepakatan dan COD', Icons.location_on_outlined,
      Color(0xFFB45309), Color(0xFFFFF9DB), Color(0xFFF5E9A8)),
  _Topic('aman', 'Keamanan akun', Icons.verified_user_outlined,
      Color(0xFF15803D), Color(0xFFEAFBF1), Color(0xFFC8F0D8)),
  _Topic('anonim', 'Postingan dan anonim', Icons.visibility_off_outlined,
      Color(0xFF7C3AED), Color(0xFFF3F1FF), Color(0xFFDDD8FA)),
  _Topic('verif', 'Verifikasi', Icons.description_outlined,
      Color(0xFFDC2626), Color(0xFFFFF0F0), Color(0xFFF8D4D4)),
];

/// Pusat Bantuan: pencarian, topik populer, pertanyaan umum, hubungi admin.
class HelpCenterScreen extends StatefulWidget {
  const HelpCenterScreen({super.key});

  @override
  State<HelpCenterScreen> createState() => _HelpCenterScreenState();
}

class _HelpCenterScreenState extends State<HelpCenterScreen> {
  final TextEditingController _query = TextEditingController();
  final FocusNode _focus = FocusNode();
  final GlobalKey _fieldKey = GlobalKey();
  int? _open = 0;
  bool _allFaq = false;

  @override
  void dispose() {
    _query.dispose();
    _focus.dispose();
    super.dispose();
  }

  bool get _searching => _query.text.trim().isNotEmpty;

  List<HelpFaq> get _results {
    final q = _query.text.trim().toLowerCase();
    return [
      for (final f in allHelpFaqs())
        if (f.question.toLowerCase().contains(q) ||
            f.answer.toLowerCase().contains(q))
          f,
    ];
  }

  void _openGuide(String id) {
    final g = kHelpGuides.firstWhere((g) => g.id == id);
    Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => HelpGuideScreen(guide: g)),
    );
  }

  Widget _searchField({required bool inHeader}) {
    return Container(
      key: _fieldKey,
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        color: Colors.white.surfaceTone,
        borderRadius: BorderRadius.circular(100),
        border: inHeader ? null : Border.all(color: Color(0xFFE9EDF7).lineTone),
      ),
      child: Row(
        children: [
          WIcon(Icons.search_rounded, size: 24, color: Color(0xFF475569).textTone),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _query,
              focusNode: _focus,
              onChanged: (_) => setState(() => _open = null),
              textInputAction: TextInputAction.search,
              style: pjs(16, w: FontWeight.w600),
              decoration: InputDecoration(
                hintText: 'Cari bantuan, topik, atau FAQ...',
                hintStyle: pjs(15, color: Color(0xFF94A3B8).textTone),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                isCollapsed: true,
              ),
            ),
          ),
          if (_searching)
            GestureDetector(
              onTap: () => setState(() {
                _query.clear();
                _open = 0;
              }),
              child: Icon(
                Icons.cancel_outlined,
                size: 26,
                color: Color(0xFF334155).textTone,
              ),
            )
          else
            WIcon(Icons.tune_rounded, size: 22, color: Color(0xFF64748B).textTone),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _searching ? _buildResults(context) : _buildHome(context);
  }

  Widget _buildResults(BuildContext context) {
    final res = _results;
    return Scaffold(
      backgroundColor: Colors.white.surfaceTone,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            Row(
              children: [
                const WtsBackButton(),
                const SizedBox(width: 10),
                Expanded(child: _searchField(inHeader: false)),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(child: Text('Hasil', style: pjs(24, w: FontWeight.w800))),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Color(0xFFE2E8FF).surfaceTone,
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Text(
                    '${res.length} Ditemukan',
                    style: pjs(14, w: FontWeight.w600, color: PC.primary.textTone),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (res.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: Text(
                    'Tidak ada hasil untuk "${_query.text.trim()}"',
                    style: pjs(14.5, color: PC.muted.textTone),
                  ),
                ),
              )
            else
              HelpFaqCard(
                faqs: res,
                openIndex: _open ?? 0,
                query: _query.text,
                onToggle: (i) => setState(
                  () => _open = (_open ?? 0) == i ? -1 : i,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHome(BuildContext context) {
    final faqs = _allFaq ? allHelpFaqs() : kHelpFaqs.take(3).toList();
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.white.surfaceTone,
        body: ListView(
          padding: EdgeInsets.zero,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            Stack(
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  bottom: 30,
                  child: Container(color: _kHeaderBlue.surfaceTone),
                ),
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const WtsBackButton(),
                            const SizedBox(width: 12),
                            Text(
                              'Pusat Bantuan',
                              style: pjs(
                                22,
                                w: FontWeight.w800,
                                color: Colors.white.textTone,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        _searchField(inHeader: true),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.auto_awesome_rounded,
                        size: 22,
                        color: PC.primary.textTone,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Topik populer',
                          style: pjs(19, w: FontWeight.w800),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => _openGuide('mulai'),
                        child: Text(
                          'Lihat semua',
                          style: pjs(14.5, w: FontWeight.w600, color: PC.primary.textTone),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  GridView.count(
                    crossAxisCount: 3,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.08,
                    children: [
                      for (final t in _topics)
                        _TopicTile(topic: t, onTap: () => _openGuide(t.guideId)),
                    ],
                  ),
                  const SizedBox(height: 26),
                  Row(
                    children: [
                      Icon(
                        Icons.help_outline_rounded,
                        size: 22,
                        color: Color(0xFF475569).textTone,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Pertanyaan umum',
                          style: pjs(19, w: FontWeight.w800),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => setState(() {
                          _allFaq = !_allFaq;
                          _open = 0;
                        }),
                        child: Text(
                          _allFaq ? 'Ringkas' : 'Semua FAQ',
                          style: pjs(14.5, w: FontWeight.w600, color: PC.primary.textTone),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  HelpFaqCard(
                    faqs: faqs,
                    openIndex: _open,
                    onToggle: (i) =>
                        setState(() => _open = _open == i ? null : i),
                  ),
                  const SizedBox(height: 22),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white.surfaceTone,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: _kBorder.lineTone),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Butuh bantuan lebih lanjut?',
                          style: pjs(18, w: FontWeight.w800),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            const _Avatars(),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                'Admin WTS · balasan dalam 1 hari kerja',
                                style: pjs(14, color: PC.muted.textTone, height: 1.4),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        PillButton(
                          label: 'Hubungi admin',
                          icon: Icons.chevron_right_rounded,
                          height: 54,
                          onTap: () => Navigator.of(context).push<void>(
                            MaterialPageRoute(
                              builder: (_) => const ContactAdminScreen(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Avatars extends StatelessWidget {
  const _Avatars();

  @override
  Widget build(BuildContext context) {
    Widget dot(String t, Color c, double left) => Positioned(
      left: left,
      child: Container(
        width: 52,
        height: 52,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: c.surfaceTone,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white.lineTone, width: 2),
        ),
        child: Text(
          t,
          style: pjs(14, w: FontWeight.w800, color: Colors.white.textTone),
        ),
      ),
    );
    return SizedBox(
      width: 52 + 28 * 2,
      height: 52,
      child: Stack(
        children: [
          dot('AD', const Color(0xFF0F766E), 0),
          dot('MO', const Color(0xFF7C3AED), 28),
          dot('WT', const Color(0xFFE11D48), 56),
        ],
      ),
    );
  }
}

class _TopicTile extends StatelessWidget {
  const _TopicTile({required this.topic, required this.onTap});

  final _Topic topic;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: topic.label,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 8, 10),
          decoration: BoxDecoration(
            color: topic.bg.surfaceTone,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: topic.border.lineTone),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.white.surfaceTone,
                  shape: BoxShape.circle,
                ),
                child: Icon(topic.icon, size: 19, color: topic.color.textTone),
              ),
              const Spacer(),
              Text(
                topic.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: pjs(13.5, w: FontWeight.w700, height: 1.25),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
