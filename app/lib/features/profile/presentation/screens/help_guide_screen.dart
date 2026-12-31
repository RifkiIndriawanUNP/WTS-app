import 'package:wts/core/theme/dark_palette.dart';
import 'package:flutter/material.dart' hide Text;

import '../../../../shared/widgets/app_ui.dart';
import 'help_data.dart';
import 'package:wts/core/l10n/tr_text.dart';

const Color _kBorder = Color(0xFFD9DFEF);
const Color _kPale = Color(0xFFF0F4FF);

/// Banner topik: gambar dari asset, dipotong lebar seperti desain.
class HelpBanner extends StatelessWidget {
  const HelpBanner({super.key, required this.asset});

  final String asset;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: AspectRatio(
        aspectRatio: 2.4,
        child: Image.asset(
            asset,
            fit: BoxFit.cover,
            alignment: Alignment.center,
            width: double.infinity,
          ),
      ),
    );
  }
}

/// Isi jawaban: kotak pucat dengan ikon di kiri (atau kotak hijau "Penting").
class HelpAnswerBox extends StatelessWidget {
  const HelpAnswerBox({super.key, required this.faq});

  final HelpFaq faq;

  @override
  Widget build(BuildContext context) {
    final callout = faq.callout;
    if (callout != null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Color(0xFFE6F9EE).surfaceTone,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Color(0xFFBFEBD2).lineTone),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  size: 22,
                  color: Color(0xFF15803D).textTone,
                ),
                const SizedBox(width: 8),
                Text(
                  callout,
                  style: pjs(
                    16,
                    w: FontWeight.w800,
                    color: Color(0xFF15803D).textTone,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(faq.answer, style: pjs(15, height: 1.45)),
          ],
        ),
      );
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _kPale.surfaceTone,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Color(0xFFDCE4F8).lineTone),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(faq.icon, size: 22, color: PC.primary.textTone),
          const SizedBox(width: 12),
          Expanded(child: Text(faq.answer, style: pjs(15, height: 1.45))),
        ],
      ),
    );
  }
}

/// Satu baris akordeon. [query] menyorot kata yang dicari dengan warna biru.
class HelpFaqRow extends StatelessWidget {
  const HelpFaqRow({
    super.key,
    required this.faq,
    required this.open,
    required this.onTap,
    this.leadingIcon = false,
    this.query = '',
  });

  final HelpFaq faq;
  final bool open;
  final VoidCallback onTap;
  final bool leadingIcon;
  final String query;

  List<InlineSpan> _spans(TextStyle base) {
    final q = query.trim();
    if (q.isEmpty) return [TextSpan(text: faq.question, style: base)];
    final lower = faq.question.toLowerCase();
    final ql = q.toLowerCase();
    final out = <InlineSpan>[];
    var i = 0;
    while (true) {
      final j = lower.indexOf(ql, i);
      if (j < 0) {
        out.add(TextSpan(text: faq.question.substring(i), style: base));
        break;
      }
      if (j > i) out.add(TextSpan(text: faq.question.substring(i, j), style: base));
      out.add(
        TextSpan(
          text: faq.question.substring(j, j + q.length),
          style: base.copyWith(color: PC.primary.textTone),
        ),
      );
      i = j + q.length;
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final base = pjs(16, w: FontWeight.w700, height: 1.3);
    return Semantics(
      button: true,
      expanded: open,
      label: faq.question,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 14, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (leadingIcon && open) ...[
                    Icon(faq.icon, size: 22, color: PC.primary.textTone),
                    const SizedBox(width: 12),
                  ],
                  Expanded(child: Text.rich(TextSpan(children: _spans(base)))),
                  if (faq.tag != null) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Color(0xFFE2E8FF).surfaceTone,
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Text(
                        faq.tag!,
                        style: pjs(
                          13.5,
                          w: FontWeight.w600,
                          color: PC.primary.textTone,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(width: 6),
                  Icon(
                    open
                        ? Icons.keyboard_arrow_up_rounded
                        : (leadingIcon
                              ? Icons.chevron_right_rounded
                              : Icons.keyboard_arrow_down_rounded),
                    color: Color(0xFF475569).textTone,
                  ),
                ],
              ),
              if (open) ...[
                const SizedBox(height: 12),
                HelpAnswerBox(faq: faq),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Kartu akordeon berisi daftar FAQ (satu terbuka pada satu waktu).
class HelpFaqCard extends StatelessWidget {
  const HelpFaqCard({
    super.key,
    required this.faqs,
    required this.openIndex,
    required this.onToggle,
    this.leadingIcon = false,
    this.query = '',
  });

  final List<HelpFaq> faqs;
  final int? openIndex;
  final ValueChanged<int> onToggle;
  final bool leadingIcon;
  final String query;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.surfaceTone,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: _kBorder.lineTone),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < faqs.length; i++) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: _kBorder.lineTone),
            HelpFaqRow(
              faq: faqs[i],
              open: openIndex == i,
              leadingIcon: leadingIcon,
              query: query,
              onTap: () => onToggle(i),
            ),
          ],
        ],
      ),
    );
  }
}

/// Halaman panduan satu topik (6 topik, lihat [kHelpGuides]).
class HelpGuideScreen extends StatefulWidget {
  const HelpGuideScreen({super.key, required this.guide});

  final HelpGuide guide;

  @override
  State<HelpGuideScreen> createState() => _HelpGuideScreenState();
}

class _HelpGuideScreenState extends State<HelpGuideScreen> {
  int? _open = 0;

  @override
  Widget build(BuildContext context) {
    final g = widget.guide;
    return ProfileScaffold(
      title: g.title,
      backgroundColor: Colors.white.surfaceTone,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 32),
        children: [
          HelpBanner(asset: g.banner),
          const SizedBox(height: 22),
          if (g.topicStyle) ...[
            _heading(g.heading, g.countLabel),
            const SizedBox(height: 12),
            HelpFaqCard(
              faqs: g.faqs,
              openIndex: _open,
              leadingIcon: true,
              onToggle: (i) => setState(() => _open = _open == i ? null : i),
            ),
          ] else ...[
            if (g.stepsInCard)
              _stepsCard(g, withHeading: true)
            else ...[
              _heading(g.heading, g.countLabel),
              const SizedBox(height: 12),
              _stepsCard(g, withHeading: false),
            ],
            if (g.note != null) ...[
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white.surfaceTone,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: _kBorder.lineTone),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.gpp_maybe_outlined,
                      size: 30,
                      color: PC.primary.textTone,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            g.note!.$1,
                            style: pjs(
                              17,
                              w: FontWeight.w800,
                              color: PC.primary.textTone,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            g.note!.$2,
                            style: pjs(14.5, color: PC.primary.textTone),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (g.faqs.isNotEmpty) ...[
              const SizedBox(height: 24),
              Row(
                children: [
                  Icon(
                    Icons.help_outline_rounded,
                    size: 22,
                    color: Color(0xFF475569).textTone,
                  ),
                  const SizedBox(width: 10),
                  Text(g.faqHeading, style: pjs(18, w: FontWeight.w800)),
                ],
              ),
              const SizedBox(height: 12),
              HelpFaqCard(
                faqs: g.faqs,
                openIndex: _open,
                onToggle: (i) => setState(() => _open = _open == i ? null : i),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _heading(String text, String? count) {
    return Row(
      children: [
        Expanded(child: Text(text, style: pjs(20, w: FontWeight.w800))),
        if (count != null) _CountPill(count),
      ],
    );
  }

  Widget _stepsCard(HelpGuide g, {required bool withHeading}) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
      decoration: BoxDecoration(
        color: Colors.white.surfaceTone,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Color(0xFFE6EAF6).lineTone),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (withHeading) ...[
            Row(
              children: [
                Expanded(child: Text(g.heading, style: pjs(19, w: FontWeight.w800))),
                if (g.countLabel != null)
                  _CountPill(g.countLabel!, filled: true),
              ],
            ),
            const SizedBox(height: 14),
          ],
          for (var i = 0; i < g.steps.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: _StepRow(n: i + 1, step: g.steps[i]),
            ),
        ],
      ),
    );
  }
}

class _CountPill extends StatelessWidget {
  const _CountPill(this.text, {this.filled = false});

  final String text;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: (filled ? const Color(0xFFE2E8FF) : Colors.white).surfaceTone,
        borderRadius: BorderRadius.circular(100),
        border: filled ? null : Border.all(color: _kBorder.lineTone),
      ),
      child: Text(
        text,
        style: pjs(
          14,
          w: FontWeight.w600,
          color: filled ? PC.primary.textTone : PC.muted.textTone,
        ),
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.n, required this.step});

  final int n;
  final HelpStep step;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          margin: const EdgeInsets.only(top: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Color(0xFF1D4ED8).surfaceTone,
            shape: BoxShape.circle,
          ),
          child: Text(
            '$n',
            style: pjs(14, w: FontWeight.w700, color: Colors.white.textTone),
          ),
        ),
        const SizedBox(width: 12),
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: step.bg.surfaceTone,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(step.icon, size: 20, color: step.color.textTone),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(step.title, style: pjs(16.5, w: FontWeight.w700)),
              if (step.chip != null) ...[
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Color(0xFFEEF2FB).surfaceTone,
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Text(
                    step.chip!,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 13.5,
                      color: PC.muted.textTone,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 2),
              Text(step.desc, style: pjs(14.5, color: PC.muted.textTone, height: 1.4)),
            ],
          ),
        ),
      ],
    );
  }
}
