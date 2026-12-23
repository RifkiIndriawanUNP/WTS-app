import 'package:flutter/material.dart' hide Text;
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

/// Kartu postingan di linimasa (desain Home: selebar layar, latar putih).
/// Waktu selalu tampil di bawah nama, termasuk postingan anonim.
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
    this.onAuthorTap,
    this.onTagTap,
    this.expanded = false,
    this.rounded = true,
  });

  final Post post;

  /// Buka detail (ketuk bagian mana pun dari kartu).
  final VoidCallback? onOpen;

  /// Ketuk tombol komentar (mis. buka overlay komentar). Kosong = memakai
  /// [onOpen] seperti sebelumnya.
  final VoidCallback? onComment;

  /// Arah suara: 1 atau -1.
  final ValueChanged<int>? onVote;
  final VoidCallback? onSave;

  /// Dipertahankan agar pemanggil lama tetap kompatibel. Pada desain baru
  /// aksi "Bagikan" ada di menu titik tiga, bukan tombol di kartu.
  final VoidCallback? onShare;
  final VoidCallback? onMenu;
  final ValueChanged<int>? onImageTap;

  /// Ketuk avatar/nama penulis (buka profilnya). Kosong untuk anonim.
  final VoidCallback? onAuthorTap;

  /// Ketuk tag kategori (mis. buka Home dengan kategori itu).
  final ValueChanged<PostTag>? onTagTap;

  /// Tampilan detail: isi tidak dipotong dan tanpa "… more".
  final bool expanded;

  /// Sudut luar kartu sedikit melengkung (linimasa). Detail memakai false.
  final bool rounded;

  @override
  Widget build(BuildContext context) {
    final parts = post.parts;
    final now = DateTime.now();
    final hasChips =
        post.tags.isNotEmpty || post.isOfficial || post.isClosed;

    List<Widget> chips() => [
      if (post.isOfficial)
        const PostTagChip(
          label: 'Pengumuman resmi',
          icon: Icons.push_pin_rounded,
          solid: false,
        ),
      if (post.isClosed)
        const PostTagChip(
          label: 'Selesai',
          icon: Icons.check_circle_outline_rounded,
          solid: false,
        ),
      // Postingan yang di-pin (pengumuman resmi) tidak menampilkan kategori.
      for (final t in post.isOfficial ? const <PostTag>[] : post.tags)
        PostTagChip(
          label: t.name,
          accent: TagColors.of(t.id),
          onTap: onTagTap == null ? null : () => onTagTap!(t),
        ),
    ];

    // Seluruh kartu bisa diketuk ke detail. Avatar, tag, suara, simpan, menu,
    // dan gambar punya ketukan sendiri, jadi tetap berfungsi terpisah.
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(rounded ? 10 : 0),
      clipBehavior: rounded ? Clip.antiAlias : Clip.none,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(0, 14, 0, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Kepala: avatar, nama, prodi · waktu (di bawah nama), menu.
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 6, 0),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: onAuthorTap,
                      child: HomeAvatar(
                        initials: post.authorInitials,
                        imagePath: post.authorAvatar,
                        anonymous: post.isAnonymous,
                        username: post.authorUsername,
                        size: 44,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: GestureDetector(
                                  onTap: onAuthorTap,
                                  child: Text(
                                    post.authorLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: HomeText.s(
                                      16,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                              if (post.isOfficial) ...[
                                const SizedBox(width: 4),
                                const WIcon(
                                  Icons.verified_rounded,
                                  size: 16,
                                  color: HomeColors.blue,
                                ),
                              ],
                              if (hasChips) ...[
                                const SizedBox(width: 6),
                                Text(
                                  Fmt.ago(post.createdAt, now: now),
                                  style: HomeText.s(
                                    12,
                                    color: HomeColors.muted,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          if (hasChips)
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: chips(),
                            )
                          else
                            Text(
                              [
                                if (post.authorProdi != null)
                                  post.authorProdi!,
                                Fmt.ago(post.createdAt, now: now),
                                if (post.isEdited) 'Diedit',
                              ].join(' · '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: HomeText.s(13, color: HomeColors.muted),
                            ),
                        ],
                      ),
                    ),
                    Builder(
                      builder: (btnContext) => IconButton(
                        onPressed: onMenu == null
                            ? null
                            : () {
                                HomeAnchor.mark(btnContext);
                                onMenu!();
                              },
                        tooltip: 'Menu postingan',
                        icon: const WIcon(
                          Icons.more_horiz_rounded,
                          color: HomeColors.ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (parts.title != null) ...[
                      Text(
                        parts.title!,
                        maxLines: expanded ? null : 3,
                        overflow: expanded ? null : TextOverflow.ellipsis,
                        style: HomeText.s(
                          17,
                          weight: FontWeight.w700,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (expanded)
                      LinkifiedText(
                        parts.body,
                        style: HomeText.s(15, height: 1.45),
                      )
                    else
                      _MoreText(
                        text: parts.body,
                        style: HomeText.s(15, height: 1.45),
                      ),
                  ],
                ),
              ),
              if (post.questionnaire != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: QuestionnaireCard(
                    info: post.questionnaire!,
                    closed: post.isClosed,
                  ),
                ),
              if (post.images.isNotEmpty) ...[
                const SizedBox(height: 14),
                PostImageGallery(
                  images: post.images,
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
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                child: Row(
                  children: [
                    PostVotePill(post: post, onVote: onVote, plain: true),
                    const SizedBox(width: 8),
                    PostPillButton(
                      icon: Icons.chat_bubble_outline_rounded,
                      label: Fmt.count(post.commentCount),
                      plain: true,
                      tooltip: 'Komentar',
                      onTap: onComment ?? onOpen,
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: onSave,
                      tooltip: post.isSaved ? 'Hapus dari simpanan' : 'Simpan',
                      padding: const EdgeInsets.all(6),
                      constraints: const BoxConstraints(
                        minWidth: 36,
                        minHeight: 36,
                      ),
                      icon: WIcon(
                        post.isSaved
                            ? Icons.bookmark_rounded
                            : Icons.bookmark_border_rounded,
                        size: 22,
                        color: post.isSaved ? HomeColors.blue : HomeColors.ink,
                      ),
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

BoxDecoration _pillDecoration() => BoxDecoration(
  color: HomeColors.pillBg,
  borderRadius: BorderRadius.circular(100),
  border: Border.all(color: HomeColors.pillBorder),
);

/// Kapsul suara (panah atas, skor, panah bawah). Dipakai kartu dan penampil gambar.
class PostVotePill extends StatelessWidget {
  const PostVotePill({
    super.key,
    required this.post,
    required this.onVote,
    this.plain = false,
  });

  final Post post;
  final ValueChanged<int>? onVote;

  /// Tanpa latar kapsul (desain Home baru).
  final bool plain;

  @override
  Widget build(BuildContext context) {
    final up = post.myVote == 1;
    final down = post.myVote == -1;
    final scoreColor = up
        ? HomeColors.blue
        : (down ? HomeColors.danger : HomeColors.ink);

    return Container(
      height: 32,
      decoration: plain ? null : _pillDecoration(),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _VoteArrow(
            icon: Icons.arrow_upward_rounded,
            filledPath: _kArrowUpPath,
            active: up,
            activeColor: HomeColors.blue,
            tooltip: 'Upvote',
            onTap: onVote == null ? null : () => onVote!(1),
          ),
          Text(
            Fmt.count(post.score),
            style: HomeText.s(
              plain ? 15 : 13,
              weight: FontWeight.w700,
              color: scoreColor,
            ),
          ),
          _VoteArrow(
            icon: Icons.arrow_downward_rounded,
            filledPath: _kArrowDownPath,
            active: down,
            activeColor: HomeColors.danger,
            tooltip: 'Downvote',
            onTap: onVote == null ? null : () => onVote!(-1),
          ),
        ],
      ),
    );
  }
}

// Bentuk panah besar (sama dengan arrow-big-up/down-black.svg) untuk keadaan
// terisi. Digambar langsung dari path ini supaya tidak perlu berkas aset baru.
const String _kArrowUpPath =
    'M8.25046 17.4159C8.25046 17.659 8.34704 17.8922 8.51895 18.0641C8.69086 18.236 8.92402 18.3325 9.16713 18.3325H12.8338C13.0769 18.3325 13.3101 18.236 13.482 18.0641C13.6539 17.8922 13.7505 17.659 13.7505 17.4159V11.9159C13.7505 11.6728 13.847 11.4396 14.019 11.2677C14.1909 11.0958 14.424 10.9992 14.6671 10.9992H17.6857C17.8139 10.9992 17.9392 10.9612 18.0458 10.89C18.1524 10.8188 18.2355 10.7176 18.2846 10.5992C18.3337 10.4807 18.3465 10.3504 18.3215 10.2247C18.2965 10.0989 18.2347 9.98343 18.144 9.89279L11.6485 3.39729C11.4766 3.22545 11.2435 3.12891 11.0005 3.12891C10.7574 3.12891 10.5243 3.22545 10.3524 3.39729L3.85688 9.89279C3.76622 9.98343 3.70447 10.0989 3.67945 10.2247C3.65443 10.3504 3.66727 10.4807 3.71633 10.5992C3.7654 10.7176 3.84848 10.8188 3.95509 10.89C4.06169 10.9612 4.18702 10.9992 4.31521 10.9992H7.3338C7.57691 10.9992 7.81007 11.0958 7.98198 11.2677C8.15389 11.4396 8.25046 11.6728 8.25046 11.9159V17.4159Z';
const String _kArrowDownPath =
    'M8.25046 4.58268C8.25046 4.33957 8.34704 4.10641 8.51895 3.9345C8.69086 3.76259 8.92402 3.66602 9.16713 3.66602H12.8338C13.0769 3.66602 13.3101 3.76259 13.482 3.9345C13.6539 4.10641 13.7505 4.33957 13.7505 4.58268V10.0827C13.7505 10.3258 13.847 10.559 14.019 10.7309C14.1909 10.9028 14.424 10.9993 14.6671 10.9993H17.6857C17.8139 10.9993 17.9392 11.0373 18.0458 11.1085C18.1524 11.1797 18.2355 11.281 18.2846 11.3994C18.3337 11.5178 18.3465 11.6482 18.3215 11.7739C18.2965 11.8996 18.2347 12.0151 18.144 12.1058L11.6485 18.6013C11.4766 18.7731 11.2435 18.8697 11.0005 18.8697C10.7574 18.8697 10.5243 18.7731 10.3524 18.6013L3.85688 12.1058C3.76622 12.0151 3.70447 11.8996 3.67945 11.7739C3.65443 11.6482 3.66727 11.5178 3.71633 11.3994C3.7654 11.281 3.84848 11.1797 3.95509 11.1085C4.06169 11.0373 4.18702 10.9993 4.31521 10.9993H7.3338C7.57691 10.9993 7.81007 10.9028 7.98198 10.7309C8.15389 10.559 8.25046 10.3258 8.25046 10.0827V4.58268Z';

String _filledArrowSvg(String path) =>
    '<svg width="22" height="22" viewBox="0 0 22 22" '
    'xmlns="http://www.w3.org/2000/svg"><path d="$path" fill="black" '
    'stroke="black" stroke-width="2" stroke-linecap="round" '
    'stroke-linejoin="round"/></svg>';

class _VoteArrow extends StatelessWidget {
  const _VoteArrow({
    required this.icon,
    required this.filledPath,
    required this.active,
    required this.activeColor,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String filledPath;
  final bool active;
  final Color activeColor;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tooltip,
      child: InkResponse(
        onTap: onTap,
        radius: 18,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          // Aktif (sudah di-vote) = panah terisi warna; belum = garis tepi.
          child: active
              ? SizedBox(
                  width: 18,
                  height: 18,
                  child: SvgPicture.string(
                    _filledArrowSvg(filledPath),
                    fit: BoxFit.contain,
                    colorFilter: ColorFilter.mode(activeColor, BlendMode.srcIn),
                  ),
                )
              : WIcon(icon, size: 18, color: HomeColors.ink),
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
  });

  final bool plain;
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
          height: 32,
          padding: EdgeInsets.symmetric(horizontal: plain ? 8 : 12),
          decoration: plain ? null : _pillDecoration(),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              WIcon(icon, size: plain ? 22 : 16, color: HomeColors.ink),
              const SizedBox(width: 6),
              Text(
                label,
                style: HomeText.s(plain ? 15 : 13, weight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Teks yang dipotong pada [maxLines] dengan akhiran "… more".
class _MoreText extends StatelessWidget {
  const _MoreText({required this.text, required this.style});

  final String text;
  final TextStyle style;

  static const int maxLines = 3;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final tp = TextPainter(
          text: TextSpan(text: text, style: style),
          maxLines: maxLines,
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: c.maxWidth);
        if (!tp.didExceedMaxLines) {
          return Text(text, style: style);
        }
        final moreStyle = style.copyWith(color: HomeColors.muted);
        final more = TextPainter(
          text: TextSpan(text: '… more', style: moreStyle),
          textDirection: TextDirection.ltr,
        )..layout();
        final pos = tp.getPositionForOffset(
          Offset(c.maxWidth - more.width - 4, tp.height - 2),
        );
        final cut = text.substring(0, pos.offset).trimRight();
        return Text.rich(
          TextSpan(
            style: style,
            children: [
              TextSpan(text: cut),
              TextSpan(text: '… more', style: moreStyle),
            ],
          ),
          maxLines: maxLines,
          overflow: TextOverflow.clip,
        );
      },
    );
  }
}