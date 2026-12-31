import 'package:wts/core/theme/dark_palette.dart';
import 'package:wts/core/audio/sfx.dart';

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/theme/home_ui.dart';
import '../../../../core/utils/format.dart';
import '../../../../shared/widgets/linkified_text.dart';
import '../../domain/post.dart';
import 'image_viewer.dart';
import 'post_image_gallery.dart';
import 'post_tag_chip.dart';
import 'questionnaire_card.dart';
import '../../../../shared/widgets/app_icons.dart';

import 'package:wts/core/l10n/tr_text.dart';

/// Kartu postingan di linimasa (putih rata selebar layar, tanpa lengkungan
/// kartu luar, nametag · @username · waktu, ikon pin abu-abu tanpa teks, tag
/// kotak membulat warna-warni, caption judul bold + "...more" yang seluruh
/// areanya bisa diklik untuk expand dan "...less" inline setelah karakter
/// terakhir, gambar selebar kartu dengan lengkungan halus, serta animasi pada
/// upvote, downvote, simpan, dan tombol opsi).
class PostCard extends StatelessWidget {
  const PostCard({
    super.key,
    required this.post,
    this.onOpen,
    this.onComment,
    this.onVote,
    this.onSave,
    this.onShare,
    this.onMenu,
    this.onImageTap,
    this.onImageLongPress,
    this.compactActions = false,
    this.onAuthorTap,
    this.onTagTap,
    this.expanded = false,
    this.rounded = false,
  });

  final Post post;
  final VoidCallback? onOpen;
  final VoidCallback? onComment;
  final ValueChanged<int>? onVote;
  final VoidCallback? onSave;
  final VoidCallback? onShare;
  final VoidCallback? onMenu;
  final ValueChanged<int>? onImageTap;
  final void Function(int, Rect, double)? onImageLongPress;

  /// Tombol vote, komentar, dan simpan versi kecil (linimasa Home).
  final bool compactActions;
  final VoidCallback? onAuthorTap;
  final ValueChanged<PostTag>? onTagTap;
  final bool expanded;
  final bool rounded;

  String _normalizeHandle(String value) =>
      value.trim().replaceFirst(RegExp(r'^@+'), '').toLowerCase();

  @override
  Widget build(BuildContext context) {
    final parts = post.parts;
    final now = DateTime.now();
    final hasChips = post.tags.isNotEmpty || post.isOfficial || post.isClosed;
    final hasCaption =
        (parts.title?.trim().isNotEmpty ?? false) ||
        parts.body.trim().isNotEmpty;

    final rawUsername = post.authorUsername?.trim();
    final usernameText =
        (post.isAnonymous || rawUsername == null || rawUsername.isEmpty)
        ? null
        : (rawUsername.startsWith('@') ? rawUsername : '@$rawUsername');
    // Hindari duplikat "@user @user" saat authorLabel sudah berupa @username.
    final showUsername =
        usernameText != null &&
        _normalizeHandle(post.authorLabel) != _normalizeHandle(usernameText);

    final metaParts = <String>[
      if (showUsername) usernameText,
      Fmt.ago(post.createdAt, now: now),
      if (post.isEdited) 'Diedit',
    ];

    List<Widget> chips() => [
      if (post.isOfficial)
        Semantics(
          label: 'Disematkan',
          child: WIcon(
            Icons.push_pin_rounded,
            size: 16,
            color: HomeColors.muted.textTone,
          ),
        ),
      if (post.isClosed)
        const PostTagChip(
          label: 'Selesai',
          icon: Icons.check_circle_outline_rounded,
          solid: false,
        ),
      for (final t in post.isOfficial ? const <PostTag>[] : post.tags)
        PostTagChip(
          label: t.name,
          accent: TagColors.of(t.id),
          onTap: onTagTap == null ? null : () => onTagTap!(t),
        ),
    ];

    return _HoldHighlightCard(
      borderRadius: BorderRadius.circular(rounded ? 8 : 0),
      clipBehavior: rounded ? Clip.antiAlias : Clip.none,
      onTap: onOpen,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(0, 14, 0, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: avatar besar | nama · @username · waktu + pin/tag | ••• kanan atas
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 12, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GestureDetector(
                    onTap: onAuthorTap,
                    child: HomeAvatar(
                      initials: post.authorInitials,
                      imagePath: post.authorAvatar,
                      anonymous: post.isAnonymous,
                      username: post.authorUsername,
                      size: 50,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          GestureDetector(
                            onTap: onAuthorTap,
                            child: Text.rich(
                              TextSpan(
                                children: <InlineSpan>[
                                  TextSpan(
                                    text: post.authorLabel,
                                    style: HomeText.s(
                                      15,
                                      weight: FontWeight.w700,
                                      height: 1.2,
                                    ),
                                  ),
                                  if (post.isOfficial)
                                    WidgetSpan(
                                      alignment: PlaceholderAlignment.middle,
                                      child: Padding(
                                        padding: EdgeInsets.only(left: 4),
                                        child: WIcon(
                                          Icons.verified_rounded,
                                          size: 15,
                                          color: HomeColors.blue.textTone,
                                        ),
                                      ),
                                    ),
                                  if (metaParts.isNotEmpty)
                                    TextSpan(
                                      text: '  ·  ${metaParts.join(' · ')}',
                                      style: HomeText.s(
                                        12.5,
                                        weight: FontWeight.w500,
                                        color: HomeColors.muted.textTone,
                                        height: 1.2,
                                      ),
                                    ),
                                ],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (hasChips) ...[
                            const SizedBox(height: 5),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: chips(),
                            ),
                          ] else if (post.authorProdi != null) ...[
                            const SizedBox(height: 3),
                            Text(
                              post.authorProdi!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: HomeText.s(
                                12,
                                color: HomeColors.muted.textTone,
                                height: 1.2,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  _AnimatedMenuButton(onMenu: onMenu),
                ],
              ),
            ),
            if (hasCaption) ...[
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _PostCaption(
                  title: parts.title,
                  body: parts.body,
                  forceExpanded: expanded,
                ),
              ),
            ],
            if (post.questionnaire != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: QuestionnaireCard(
                  info: post.questionnaire!,
                  closed: post.isClosed,
                ),
              ),
            if (post.images.isNotEmpty) ...[
              const SizedBox(height: 12),
              PostImageGallery(
                images: post.images,
                preferThumb: !expanded,
                borderRadius: 9,
                onLongPress: onImageLongPress,
                onTap:
                    onImageTap ??
                    (i) => showImageViewer(
                      context,
                      images: post.images,
                      initialIndex: i,
                      post: post,
                    ),
              ),
            ],
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.fromLTRB(9, 0, 5, 0),
              child: Row(
                children: [
                  PostVotePill(
                    post: post,
                    onVote: onVote,
                    plain: true,
                    small: compactActions,
                  ),
                  SizedBox(width: compactActions ? 8 : 14),
                  PostPillButton(
                    small: compactActions,
                    icon: Icons.chat_bubble_outline_rounded,
                    label: Fmt.count(post.commentCount),
                    plain: true,
                    tooltip: 'Komentar',
                    onTap: onComment ?? onOpen,
                  ),
                  const Spacer(),
                  _AnimatedBookmarkButton(
                    saved: post.isSaved,
                    onSave: onSave,
                    small: compactActions,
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

/// Memotong teks dengan aman agar tidak membelah pasangan surrogate UTF-16.
String _safeCut(String text, int offset) {
  final end = offset.clamp(0, text.length);
  if (end > 0 && end < text.length) {
    final unit = text.codeUnitAt(end - 1);
    if (unit >= 0xD800 && unit <= 0xDBFF) {
      return text.substring(0, end - 1).trimRight();
    }
  }
  return text.substring(0, end).trimRight();
}

/// Caption postingan: bawaannya hanya menampilkan judul bold + "...more"
/// abu-abu kecil; seluruh teks bisa diketuk untuk membuka teks lengkap secara
/// inline, dan "...less" diletakkan tepat setelah karakter terakhir.
class _PostCaption extends StatefulWidget {
  const _PostCaption({
    required this.title,
    required this.body,
    required this.forceExpanded,
  });

  final String? title;
  final String body;
  final bool forceExpanded;

  @override
  State<_PostCaption> createState() => _PostCaptionState();
}

class _PostCaptionState extends State<_PostCaption> {
  bool _expanded = false;

  void _expand() {
    if (!_expanded) {
      HapticFeedback.selectionClick();
      setState(() => _expanded = true);
    }
  }

  void _collapse() {
    if (_expanded) {
      HapticFeedback.selectionClick();
      setState(() => _expanded = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rawTitle = widget.title?.trim();
    final title = (rawTitle == null || rawTitle.isEmpty) ? null : rawTitle;
    final body = widget.body.trim();
    final hasBody = body.isNotEmpty;
    if (title == null && !hasBody) {
      return const SizedBox.shrink();
    }

    final titleStyle = HomeText.s(17.5, weight: FontWeight.w700, height: 1.28);
    final bodyStyle = HomeText.s(14.5, height: 1.45);
    final moreStyle = HomeText.s(
      12.5,
      weight: FontWeight.w500,
      color: HomeColors.muted.textTone,
      height: 1.28,
    );
    final showLess = !widget.forceExpanded && _expanded;

    final fullContent = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null) ...[
          if (showLess && !hasBody)
            _InlineLessText(
              text: title,
              textStyle: titleStyle,
              lessStyle: moreStyle,
              onCollapse: _collapse,
              linkify: false,
            )
          else
            Text(title, style: titleStyle),
          if (hasBody) const SizedBox(height: 6),
        ],
        if (hasBody)
          (showLess
              ? _InlineLessText(
                  text: body,
                  textStyle: bodyStyle,
                  lessStyle: moreStyle,
                  onCollapse: _collapse,
                  linkify: true,
                )
              : LinkifiedText(body, style: bodyStyle)),
      ],
    );

    if (widget.forceExpanded) {
      return fullContent;
    }

    return AnimatedSize(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topLeft,
      child: _expanded
          ? fullContent
          : (title != null
                ? _CollapsedCaptionWithMore(
                    text: title,
                    textStyle: titleStyle,
                    moreStyle: moreStyle,
                    maxLines: 3,
                    forceMore: hasBody,
                    onExpand: _expand,
                  )
                : _CollapsedCaptionWithMore(
                    text: body,
                    textStyle: bodyStyle,
                    moreStyle: moreStyle,
                    maxLines: 2,
                    forceMore: false,
                    onExpand: _expand,
                  )),
    );
  }
}

/// Merender teks dengan inline " ...more" abu-abu kecil yang dijamin tidak
/// terpotong oleh batas [maxLines]. Seluruh area tulisan dapat diketuk untuk
/// membuka teks lengkap.
class _CollapsedCaptionWithMore extends StatelessWidget {
  const _CollapsedCaptionWithMore({
    required this.text,
    required this.textStyle,
    required this.moreStyle,
    required this.maxLines,
    required this.forceMore,
    required this.onExpand,
  });

  final String text;
  final TextStyle textStyle;
  final TextStyle moreStyle;
  final int maxLines;
  final bool forceMore;
  final VoidCallback onExpand;

  static const String _moreToken = ' ...more';

  @override
  Widget build(BuildContext context) {
    final textScaler = MediaQuery.textScalerOf(context);
    final textDirection = Directionality.of(context);
    return LayoutBuilder(
      builder: (context, c) {
        if (!c.maxWidth.isFinite || c.maxWidth <= 0) {
          return Text(text, style: textStyle, maxLines: maxLines);
        }

        bool exceeds(InlineSpan span) {
          final tp = TextPainter(
            text: span,
            maxLines: maxLines,
            textDirection: textDirection,
            textScaler: textScaler,
          )..layout(maxWidth: c.maxWidth);
          return tp.didExceedMaxLines;
        }

        // Bila tidak ada body tambahan dan teks muat dalam maxLines, tampilkan biasa.
        final baseSpan = TextSpan(text: text, style: textStyle);
        if (!forceMore && !exceeds(baseSpan)) {
          return Text(text, style: textStyle);
        }

        // Bila teks + " ...more" muat dalam maxLines, tampilkan langsung tanpa potong.
        final fullWithMore = TextSpan(
          children: [
            baseSpan,
            TextSpan(text: _moreToken, style: moreStyle),
          ],
        );
        if (!exceeds(fullWithMore)) {
          return Semantics(
            button: true,
            label: 'Tampilkan teks lengkap',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onExpand,
              child: SizedBox(
                width: c.maxWidth,
                child: Text.rich(fullWithMore),
              ),
            ),
          );
        }

        // Potong teks agar " ...more" selalu tampil di ujung baris terakhir.
        final moreTp = TextPainter(
          text: TextSpan(text: _moreToken, style: moreStyle),
          textDirection: textDirection,
          textScaler: textScaler,
        )..layout();
        final textTp = TextPainter(
          text: baseSpan,
          maxLines: maxLines,
          textDirection: textDirection,
          textScaler: textScaler,
        )..layout(maxWidth: c.maxWidth);

        final pos = textTp.getPositionForOffset(
          Offset(
            math.max(0, c.maxWidth - moreTp.width - 6),
            math.max(0, textTp.height - 2),
          ),
        );
        var cut = _safeCut(text, pos.offset);

        var attempts = 0;
        while (cut.isNotEmpty && attempts < 60) {
          final candidate = TextSpan(
            children: [
              TextSpan(text: cut, style: textStyle),
              TextSpan(text: _moreToken, style: moreStyle),
            ],
          );
          if (!exceeds(candidate)) {
            break;
          }
          final lastSpace = cut.lastIndexOf(RegExp(r'\s+'));
          if (lastSpace > 0 && attempts < 15) {
            cut = cut.substring(0, lastSpace).trimRight();
          } else {
            cut = _safeCut(cut, cut.length - 2);
          }
          attempts++;
        }

        return Semantics(
          button: true,
          label: 'Tampilkan teks lengkap',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onExpand,
            child: SizedBox(
              width: c.maxWidth,
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: cut, style: textStyle),
                    TextSpan(text: _moreToken, style: moreStyle),
                  ],
                ),
                maxLines: maxLines,
                overflow: TextOverflow.clip,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Menaruh tombol "...less" tepat setelah karakter terakhir secara inline
/// lewat Text.rich + WidgetSpan agar tidak pernah bertumpuk dengan teks.
/// Bila [linkify] aktif dan teks berpotensi berisi tautan/@mention/#hashtag,
/// teks tetap dirender oleh [LinkifiedText] dengan "...less" aman di bawahnya.
class _InlineLessText extends StatelessWidget {
  const _InlineLessText({
    required this.text,
    required this.textStyle,
    required this.lessStyle,
    required this.onCollapse,
    this.linkify = false,
  });

  final String text;
  final TextStyle textStyle;
  final TextStyle lessStyle;
  final VoidCallback onCollapse;
  final bool linkify;

  static const String _lessLabel = '...less';
  static final RegExp _kPossibleLinkRegExp = RegExp(
    r'(https?://\S+|www\.\S+|mailto:\S+|\b[a-z0-9._%+-]+@[a-z0-9.-]+\.[a-z]{2,}|(?:^|[\s(])@[a-z0-9_]+|(?:^|[\s(])#[a-z0-9_]+|\b[a-z0-9-]+\.(?:com|id|net|org|edu|gov|io|co|me|app|dev|xyz|info|tv|gg|ly|be|ai|link|site|web|page|cc)\b)',
    caseSensitive: false,
  );

  Widget _lessButton() {
    return Semantics(
      button: true,
      label: 'Ringkas teks',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onCollapse,
        child: Padding(
          padding: const EdgeInsets.only(right: 8, top: 2, bottom: 2),
          child: Text(_lessLabel, style: lessStyle),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (linkify && _kPossibleLinkRegExp.hasMatch(text)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LinkifiedText(text, style: textStyle),
          const SizedBox(height: 2),
          _lessButton(),
        ],
      );
    }

    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: text, style: textStyle),
          TextSpan(text: ' ', style: lessStyle),
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: _lessButton(),
          ),
        ],
      ),
    );
  }
}

BoxDecoration _pillDecoration() => BoxDecoration(
  color: HomeColors.pillBg.surfaceTone,
  borderRadius: BorderRadius.circular(100),
  border: Border.all(color: HomeColors.pillBorder.lineTone),
);

// Ketebalan outline visual (px layar) agar panah vote & bookmark selaras
// dengan ikon komentar bawaan WIcon.
const double _kActionStrokePx = 1.85;

// Path panah (viewBox 22x22)
const String _kArrowUpPath =
    'M8.25046 17.4159C8.25046 17.659 8.34704 17.8922 8.51895 18.0641C8.69086 18.236 8.92402 18.3325 9.16713 18.3325H12.8338C13.0769 18.3325 13.3101 18.236 13.482 18.0641C13.6539 17.8922 13.7505 17.659 13.7505 17.4159V11.9159C13.7505 11.6728 13.847 11.4396 14.019 11.2677C14.1909 11.0958 14.424 10.9992 14.6671 10.9992H17.6857C17.8139 10.9992 17.9392 10.9612 18.0458 10.89C18.1524 10.8188 18.2355 10.7176 18.2846 10.5992C18.3337 10.4807 18.3465 10.3504 18.3215 10.2247C18.2965 10.0989 18.2347 9.98343 18.144 9.89279L11.6485 3.39729C11.4766 3.22545 11.2435 3.12891 11.0005 3.12891C10.7574 3.12891 10.5243 3.22545 10.3524 3.39729L3.85688 9.89279C3.76622 9.98343 3.70447 10.0989 3.67945 10.2247C3.65443 10.3504 3.66727 10.4807 3.71633 10.5992C3.7654 10.7176 3.84848 10.8188 3.95509 10.89C4.06169 10.9612 4.18702 10.9992 4.31521 10.9992H7.3338C7.57691 10.9992 7.81007 11.0958 7.98198 11.2677C8.15389 11.4396 8.25046 11.6728 8.25046 11.9159V17.4159Z';
const String _kArrowDownPath =
    'M8.25046 4.58268C8.25046 4.33957 8.34704 4.10641 8.51895 3.9345C8.69086 3.76259 8.92402 3.66602 9.16713 3.66602H12.8338C13.0769 3.66602 13.3101 3.76259 13.482 3.9345C13.6539 4.10641 13.7505 4.33957 13.7505 4.58268V10.0827C13.7505 10.3258 13.847 10.559 14.019 10.7309C14.1909 10.9028 14.424 10.9993 14.6671 10.9993H17.6857C17.8139 10.9993 17.9392 11.0373 18.0458 11.1085C18.1524 11.1797 18.2355 11.281 18.2846 11.3994C18.3337 11.5178 18.3465 11.6482 18.3215 11.7739C18.2965 11.8996 18.2347 12.0151 18.144 12.1058L11.6485 18.6013C11.4766 18.7731 11.2435 18.8697 11.0005 18.8697C10.7574 18.8697 10.5243 18.7731 10.3524 18.6013L3.85688 12.1058C3.76622 12.0151 3.70447 11.8996 3.67945 11.7739C3.65443 11.6482 3.66727 11.5178 3.71633 11.3994C3.7654 11.281 3.84848 11.1797 3.95509 11.1085C4.06169 11.0373 4.18702 10.9993 4.31521 10.9993H7.3338C7.57691 10.9993 7.81007 10.9028 7.98198 10.7309C8.15389 10.559 8.25046 10.3258 8.25046 10.0827V4.58268Z';

// Path bookmark (viewBox 24x24)
const String _kBookmarkPath =
    'M19 21l-7-4-7 4V5a2 2 0 0 1 2-2h10a2 2 0 0 1 2 2v16z';

String _buildActionSvg({
  required String path,
  required int viewBox,
  required double renderSize,
  required double visualStroke,
  bool filled = false,
}) {
  final sw = (visualStroke * (viewBox / renderSize)).toStringAsFixed(2);
  final fill = filled ? 'black' : 'none';
  return '<svg width="$viewBox" height="$viewBox" '
      'viewBox="0 0 $viewBox $viewBox" xmlns="http://www.w3.org/2000/svg">'
      '<path d="$path" fill="$fill" stroke="black" stroke-width="$sw" '
      'stroke-linecap="round" stroke-linejoin="round"/></svg>';
}

class _ActionSvgIcon extends StatelessWidget {
  const _ActionSvgIcon({
    required this.path,
    required this.viewBox,
    required this.size,
    required this.color,
    this.filled = false,
    this.visualStroke = _kActionStrokePx,
  });

  final String path;
  final int viewBox;
  final double size;
  final Color color;
  final bool filled;
  final double visualStroke;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: SvgPicture.string(
        _buildActionSvg(
          path: path,
          viewBox: viewBox,
          renderSize: size,
          visualStroke: visualStroke,
          filled: filled,
        ),
        fit: BoxFit.contain,
        colorFilter: ColorFilter.mode(color.textTone, BlendMode.srcIn),
      ),
    );
  }
}

/// Efek cincin dan percikan mikro di sekitar ikon saat diaktifkan.
class _BurstPainter extends CustomPainter {
  const _BurstPainter({
    required this.progress,
    required this.color,
    required this.angles,
    this.maxRadius = 18,
  });

  final double progress;
  final Color color;
  final List<double> angles;
  final double maxRadius;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) {
      return;
    }
    final center = Offset(size.width / 2, size.height / 2);
    final ringT = Curves.easeOutCubic.transform(progress);
    final ringAlpha = (1 - ringT) * 0.45;
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6 * (1 - ringT * 0.5)
      ..color = color.withValues(alpha: ringAlpha.clamp(0.0, 1.0));
    canvas.drawCircle(center, 6 + (maxRadius - 6) * ringT, ringPaint);

    final sparkFade = progress < 0.25
        ? progress / 0.25
        : (1 - (progress - 0.25) / 0.75).clamp(0.0, 1.0);
    final sparkPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.8
      ..color = color.withValues(alpha: (sparkFade * 0.85).clamp(0.0, 1.0));

    final inner = 8 + (maxRadius - 5) * ringT;
    final outer = inner + 3.4 * (1 - ringT * 0.65);
    for (final a in angles) {
      final dx = math.cos(a);
      final dy = math.sin(a);
      canvas.drawLine(
        Offset(center.dx + dx * inner, center.dy + dy * inner),
        Offset(center.dx + dx * outer, center.dy + dy * outer),
        sparkPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BurstPainter old) =>
      old.progress != progress ||
      old.color != color ||
      old.maxRadius != maxRadius;
}

const List<double> _kUpBurstAngles = [-2.65, -2.12, -1.57, -1.02, -0.49];
const List<double> _kDownBurstAngles = [0.49, 1.02, 1.57, 2.12, 2.65];
const List<double> _kBookmarkBurstAngles = [
  -2.62,
  -1.57,
  -0.52,
  0.52,
  1.57,
  2.62,
];

/// Tombol menu `•••` dengan respons tekan instan & pantulan bounce saat dibuka.
class _AnimatedMenuButton extends StatefulWidget {
  const _AnimatedMenuButton({required this.onMenu});

  final VoidCallback? onMenu;

  @override
  State<_AnimatedMenuButton> createState() => _AnimatedMenuButtonState();
}

class _AnimatedMenuButtonState extends State<_AnimatedMenuButton>
    with SingleTickerProviderStateMixin {
  final GlobalKey _anchorKey = GlobalKey();
  bool _pressed = false;

  late final AnimationController _bounceCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 340),
  );
  late final Animation<double> _bounceScale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: 0.76,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 18,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 0.76,
        end: 1.20,
      ).chain(CurveTween(curve: Curves.easeOutCubic)),
      weight: 34,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.20,
        end: 0.94,
      ).chain(CurveTween(curve: Curves.easeInOut)),
      weight: 24,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 0.94,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 24,
    ),
  ]).animate(_bounceCtrl);

  @override
  void dispose() {
    _bounceCtrl.dispose();
    super.dispose();
  }

  void _setPressed(bool value) {
    if (_pressed != value && mounted) {
      setState(() => _pressed = value);
    }
  }

  void _handleTap() {
    final cb = widget.onMenu;
    if (cb == null) {
      return;
    }
    HapticFeedback.selectionClick();
    _bounceCtrl.forward(from: 0);
    HomeAnchor.mark(_anchorKey.currentContext ?? context);
    cb();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onMenu != null;
    return Semantics(
      button: true,
      label: 'Menu postingan',
      child: Tooltip(
        message: 'Menu postingan',
        child: Listener(
          onPointerDown: enabled ? (_) => _setPressed(true) : null,
          onPointerUp: enabled ? (_) => _setPressed(false) : null,
          onPointerCancel: enabled ? (_) => _setPressed(false) : null,
          child: SizedBox(
            key: _anchorKey,
            width: 32,
            height: 28,
            child: InkResponse(
              onTap: enabled ? _handleTap : null,
              radius: 18,
              child: Center(
                child: AnimatedScale(
                  scale: _pressed ? 0.82 : 1.0,
                  duration: const Duration(milliseconds: 70),
                  curve: Curves.easeOut,
                  child: ScaleTransition(
                    scale: _bounceScale,
                    child: WIcon(
                      Icons.more_horiz_rounded,
                      size: 24,
                      color: HomeColors.ink.textTone,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tombol simpan (bookmark) dengan animasi pop, tilt halus, & efek burst.
class _AnimatedBookmarkButton extends StatefulWidget {
  const _AnimatedBookmarkButton({
    required this.saved,
    required this.onSave,
    this.small = false,
  });

  final bool small;

  final bool saved;
  final VoidCallback? onSave;

  @override
  State<_AnimatedBookmarkButton> createState() =>
      _AnimatedBookmarkButtonState();
}

class _AnimatedBookmarkButtonState extends State<_AnimatedBookmarkButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 460),
  );
  late final Animation<double> _activateScale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: 0.78,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 16,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 0.78,
        end: 1.28,
      ).chain(CurveTween(curve: Curves.easeOutCubic)),
      weight: 30,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.28,
        end: 0.94,
      ).chain(CurveTween(curve: Curves.easeInOut)),
      weight: 26,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 0.94,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.easeOutCubic)),
      weight: 28,
    ),
  ]).animate(_ctrl);
  late final Animation<double> _activateDy = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(
        begin: 0.0,
        end: -3.2,
      ).chain(CurveTween(curve: Curves.easeOutCubic)),
      weight: 34,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: -3.2,
        end: 1.5,
      ).chain(CurveTween(curve: Curves.easeInOut)),
      weight: 32,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.5,
        end: 0.0,
      ).chain(CurveTween(curve: Curves.easeOutCubic)),
      weight: 34,
    ),
  ]).animate(_ctrl);
  late final Animation<double> _activateTilt = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 0.0, end: -0.10), weight: 28),
    TweenSequenceItem(tween: Tween(begin: -0.10, end: 0.06), weight: 38),
    TweenSequenceItem(tween: Tween(begin: 0.06, end: 0.0), weight: 34),
  ]).animate(_ctrl);
  late final Animation<double> _deactivateScale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.80), weight: 45),
    TweenSequenceItem(
      tween: Tween(
        begin: 0.80,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.easeOutBack)),
      weight: 55,
    ),
  ]).animate(_ctrl);

  bool _isActivating = true;
  DateTime? _lastTapAt;

  void _play(bool activating) {
    _isActivating = activating;
    _ctrl.duration = Duration(milliseconds: activating ? 460 : 220);
    _ctrl.forward(from: 0);
  }

  @override
  void didUpdateWidget(covariant _AnimatedBookmarkButton old) {
    super.didUpdateWidget(old);
    if (widget.saved != old.saved) {
      final recentlyTapped =
          _lastTapAt != null &&
          DateTime.now().difference(_lastTapAt!) <
              const Duration(milliseconds: 400);
      if (!recentlyTapped) {
        _play(widget.saved);
      }
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _handleTap() {
    final cb = widget.onSave;
    if (cb == null) {
      return;
    }
    final willSave = !widget.saved;
    _lastTapAt = DateTime.now();
    if (willSave) {
      HapticFeedback.lightImpact();
    } else {
      HapticFeedback.selectionClick();
    }
    _play(willSave);
    cb();
  }

  @override
  Widget build(BuildContext context) {
    final tooltip = widget.saved ? 'Hapus dari simpanan' : 'Simpan';
    return Semantics(
      button: true,
      toggled: widget.saved,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: SizedBox(
          width: widget.small ? 30 : 36,
          height: widget.small ? 30 : 36,
          child: InkResponse(
            onTap: widget.onSave == null ? null : _handleTap,
            radius: 20,
            child: AnimatedBuilder(
              animation: _ctrl,
              builder: (context, child) {
                final scale = _isActivating
                    ? _activateScale.value
                    : _deactivateScale.value;
                final dy = _isActivating ? _activateDy.value : 0.0;
                final tilt = _isActivating ? _activateTilt.value : 0.0;
                final burstT = _isActivating ? _ctrl.value : 0.0;

                return Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(
                          painter: _BurstPainter(
                            progress: burstT,
                            color: HomeColors.blue.textTone,
                            angles: _kBookmarkBurstAngles,
                            maxRadius: 18,
                          ),
                        ),
                      ),
                    ),
                    Transform.translate(
                      offset: Offset(0, dy),
                      child: Transform.rotate(
                        angle: tilt,
                        child: Transform.scale(scale: scale, child: child),
                      ),
                    ),
                  ],
                );
              },
              child: _ActionSvgIcon(
                path: _kBookmarkPath,
                viewBox: 24,
                size: widget.small ? 18 : 22,
                color: widget.saved
                    ? HomeColors.blue.textTone
                    : HomeColors.ink.textTone,
                filled: widget.saved,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Kapsul suara (panah atas, skor bergulir halus, panah bawah).
class PostVotePill extends StatelessWidget {
  const PostVotePill({
    super.key,
    required this.post,
    required this.onVote,
    this.plain = false,
    this.small = false,
  });

  final bool small;
  final Post post;
  final ValueChanged<int>? onVote;
  final bool plain;

  @override
  Widget build(BuildContext context) => VotePill(
    score: post.score,
    myVote: post.myVote,
    onVote: onVote,
    plain: plain,
    small: small,
  );
}

/// Vote dengan ikon dan animasi yang sama untuk postingan dan komentar.
class VotePill extends StatefulWidget {
  const VotePill({
    super.key,
    required this.score,
    required this.myVote,
    required this.onVote,
    this.plain = false,
    this.decorated = true,
    this.small = false,
    this.ink = HomeColors.ink,
  });

  final int score;
  final int myVote;
  final ValueChanged<int>? onVote;
  final bool plain;

  /// false = tanpa latar kapsul.
  final bool decorated;
  final bool small;

  /// Warna saat belum dipilih (putih untuk latar gelap).
  final Color ink;

  @override
  State<VotePill> createState() => _VotePillState();
}

class _VotePillState extends State<VotePill> {
  int _scoreDir = 1;

  @override
  void didUpdateWidget(covariant VotePill old) {
    super.didUpdateWidget(old);
    if (widget.score != old.score) {
      _scoreDir = widget.score > old.score ? 1 : -1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final up = widget.myVote == 1;
    final down = widget.myVote == -1;
    final scoreColor = up
        ? HomeColors.blue.textTone
        : (down ? HomeColors.danger.textTone : widget.ink.textTone);
    final inkColor = widget.ink.textTone;
    final arrowSize = widget.small ? 19.0 : (widget.plain ? 24.0 : 18.0);
    final arrowPadV = widget.small ? 4.0 : (widget.plain ? 5.0 : 4.0);
    final arrowStroke = widget.plain ? _kActionStrokePx : 1.55;
    final scoreLabel = Fmt.count(widget.score);
    final scoreKey = ValueKey<String>(scoreLabel);

    return Container(
      height: widget.small ? 30 : (widget.plain ? 36 : 32),
      decoration: widget.plain || !widget.decorated ? null : _pillDecoration(),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _VoteArrow(
            svgPath: _kArrowUpPath,
            size: arrowSize,
            padV: arrowPadV,
            visualStroke: arrowStroke,
            active: up,
            ink: inkColor,
            activeColor: HomeColors.blue.textTone,
            direction: -1,
            burstAngles: _kUpBurstAngles,
            tooltip: 'Upvote',
            onTap: widget.onVote == null
                ? null
                : () {
                    if (!up) SfxPlayer.play(Sfx.upvote);
                    widget.onVote!(1);
                  },
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: ClipRect(
              child: AnimatedSize(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                child: AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 180),
                  style: HomeText.s(
                    widget.small ? 13 : (widget.plain ? 15 : 13),
                    weight: FontWeight.w600,
                    color: scoreColor,
                    height: 1.0,
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    transitionBuilder: (child, animation) {
                      final dy = child.key == scoreKey ? 0.75 : -0.75;
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: animation.drive(
                            Tween(
                              begin: Offset(0, _scoreDir * dy),
                              end: Offset.zero,
                            ),
                          ),
                          child: child,
                        ),
                      );
                    },
                    child: Text(scoreLabel, key: scoreKey),
                  ),
                ),
              ),
            ),
          ),
          _VoteArrow(
            svgPath: _kArrowDownPath,
            size: arrowSize,
            padV: arrowPadV,
            visualStroke: arrowStroke,
            active: down,
            ink: inkColor,
            activeColor: HomeColors.danger.textTone,
            direction: 1,
            burstAngles: _kDownBurstAngles,
            tooltip: 'Downvote',
            onTap: widget.onVote == null
                ? null
                : () {
                    if (!down) SfxPlayer.play(Sfx.downvote);
                    widget.onVote!(-1);
                  },
          ),
        ],
      ),
    );
  }
}

class _VoteArrow extends StatefulWidget {
  const _VoteArrow({
    required this.svgPath,
    required this.size,
    required this.padV,
    required this.visualStroke,
    required this.active,
    required this.activeColor,
    required this.ink,
    required this.direction,
    required this.burstAngles,
    required this.tooltip,
    required this.onTap,
  });

  final String svgPath;
  final double size;
  final double padV;
  final double visualStroke;
  final bool active;
  final Color activeColor;
  final Color ink;

  /// -1 = panah atas (melompat ke atas), 1 = panah bawah (melompat ke bawah).
  final double direction;
  final List<double> burstAngles;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  State<_VoteArrow> createState() => _VoteArrowState();
}

class _VoteArrowState extends State<_VoteArrow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 440),
  );
  late final Animation<double> _hopAnim = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(
        begin: 0.0,
        end: 5.2,
      ).chain(CurveTween(curve: Curves.easeOutCubic)),
      weight: 30,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 5.2,
        end: -1.8,
      ).chain(CurveTween(curve: Curves.easeInOutCubic)),
      weight: 32,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: -1.8,
        end: 0.0,
      ).chain(CurveTween(curve: Curves.easeOutCubic)),
      weight: 38,
    ),
  ]).animate(_ctrl);
  late final Animation<double> _activateScale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: 0.82,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 14,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 0.82,
        end: 1.32,
      ).chain(CurveTween(curve: Curves.easeOutCubic)),
      weight: 28,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.32,
        end: 0.93,
      ).chain(CurveTween(curve: Curves.easeInOut)),
      weight: 28,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 0.93,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 30,
    ),
  ]).animate(_ctrl);
  late final Animation<double> _deactivateScale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.80), weight: 45),
    TweenSequenceItem(
      tween: Tween(
        begin: 0.80,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.easeOutBack)),
      weight: 55,
    ),
  ]).animate(_ctrl);

  bool _isActivating = true;
  DateTime? _lastTapAt;

  void _play(bool activating) {
    _isActivating = activating;
    _ctrl.duration = Duration(milliseconds: activating ? 440 : 220);
    _ctrl.forward(from: 0);
  }

  @override
  void didUpdateWidget(covariant _VoteArrow old) {
    super.didUpdateWidget(old);
    if (widget.active != old.active) {
      final recentlyTapped =
          _lastTapAt != null &&
          DateTime.now().difference(_lastTapAt!) <
              const Duration(milliseconds: 400);
      if (!recentlyTapped) {
        _play(widget.active);
      }
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _handleTap() {
    final cb = widget.onTap;
    if (cb == null) {
      return;
    }
    final willActivate = !widget.active;
    _lastTapAt = DateTime.now();
    if (willActivate) {
      HapticFeedback.lightImpact();
    } else {
      HapticFeedback.selectionClick();
    }
    _play(willActivate);
    cb();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      toggled: widget.active,
      label: widget.tooltip,
      child: InkResponse(
        onTap: widget.onTap == null ? null : _handleTap,
        radius: 20,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 4, vertical: widget.padV),
          child: AnimatedBuilder(
            animation: _ctrl,
            builder: (context, child) {
              final scale = _isActivating
                  ? _activateScale.value
                  : _deactivateScale.value;
              final dy = _isActivating
                  ? widget.direction * _hopAnim.value
                  : 0.0;
              final burstT = _isActivating ? _ctrl.value : 0.0;

              return Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _BurstPainter(
                          progress: burstT,
                          color: widget.activeColor,
                          angles: widget.burstAngles,
                          maxRadius: widget.size * 0.78,
                        ),
                      ),
                    ),
                  ),
                  Transform.translate(
                    offset: Offset(0, dy),
                    child: Transform.scale(scale: scale, child: child),
                  ),
                ],
              );
            },
            child: _ActionSvgIcon(
              path: widget.svgPath,
              viewBox: 22,
              size: widget.size,
              visualStroke: widget.visualStroke,
              color: widget.active ? widget.activeColor : widget.ink,
              filled: widget.active,
            ),
          ),
        ),
      ),
    );
  }
}

/// Tombol kapsul beranda (ikon + angka), mis. tombol komentar.
class PostPillButton extends StatelessWidget {
  const PostPillButton({
    super.key,
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.onTap,
    this.plain = false,
    this.small = false,
  });

  final bool plain;
  final bool small;
  final IconData icon;
  final String label;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(100),
        child: Container(
          height: small ? 30 : (plain ? 36 : 32),
          padding: EdgeInsets.symmetric(horizontal: plain ? 6 : 12),
          decoration: plain ? null : _pillDecoration(),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              WIcon(
                icon,
                size: small ? 18 : (plain ? 22 : 16),
                color: HomeColors.ink.textTone,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: HomeText.s(
                  small ? 13 : (plain ? 15 : 13),
                  weight: FontWeight.w600,
                  height: 1.0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kartu postingan tanpa efek hover/splash saat disentuh atau di-scroll;
/// latar baru memudar ke abu-abu halus ketika benar-benar ditahan (hold).
class _HoldHighlightCard extends StatefulWidget {
  const _HoldHighlightCard({
    required this.borderRadius,
    required this.clipBehavior,
    required this.onTap,
    required this.child,
  });

  final BorderRadius borderRadius;
  final Clip clipBehavior;
  final VoidCallback? onTap;
  final Widget child;

  @override
  State<_HoldHighlightCard> createState() => _HoldHighlightCardState();
}

class _HoldHighlightCardState extends State<_HoldHighlightCard> {
  // Jeda tambahan setelah onTapDown sebelum warna abu-abu muncul.
  // Ubah nilainya bila ingin hold terasa lebih cepat atau lebih lama.
  static const Duration _holdDelay = Duration(milliseconds: 200);
  static const Color _heldColor = Color(0xFFEDF0F5);

  Timer? _timer;
  bool _held = false;

  void _startHold() {
    if (widget.onTap == null) {
      return;
    }
    _timer?.cancel();
    _timer = Timer(_holdDelay, () {
      if (mounted) {
        setState(() => _held = true);
      }
    });
  }

  void _endHold() {
    _timer?.cancel();
    _timer = null;
    if (_held && mounted) {
      setState(() => _held = false);
    }
  }

  @override
  void didUpdateWidget(covariant _HoldHighlightCard old) {
    super.didUpdateWidget(old);
    if (widget.onTap == null && old.onTap != null) {
      _endHold();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: (_held ? _heldColor : Colors.white).surfaceTone),
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      builder: (context, color, child) => Material(
        color: color ?? Colors.white.surfaceTone,
        borderRadius: widget.borderRadius,
        clipBehavior: widget.clipBehavior,
        child: child,
      ),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onTapDown: widget.onTap == null ? null : (_) => _startHold(),
        onTapUp: widget.onTap == null ? null : (_) => _endHold(),
        onTapCancel: widget.onTap == null ? null : _endHold,
        child: widget.child,
      ),
    );
  }
}
