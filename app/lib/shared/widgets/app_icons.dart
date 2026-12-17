import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

export 'feature_icons.dart';

/// Ikon SVG aplikasi (folder `assets/icons/`, dari paket desain).
///
/// Cara pakai:
///  - Ikon baru: `AppIcon(WtsIcons.search, size: 20, color: HomeColors.ink)`.
///  - Kode lama yang masih memakai `Icons.xxx`: pakai `WIcon(Icons.xxx)`; bila
///    ada padanannya di [WtsIcons.materialMap] akan memakai SVG, selain itu
///    jatuh ke ikon Material biasa. Jadi seluruh ikon bisa diganti bertahap.
///
/// Ikon monokrom ([WtsIcon.tintable] = true) diwarnai ulang lewat `color`.
/// Ikon berwarna tetap (logo, ubin) memakai warna aslinya.
class WtsIcon {
  const WtsIcon(this.asset, {this.tintable = true})
    : material = null,
      scale = 1,
      dx = 0,
      dy = 0,
      turns = 0;

  /// Ikon dari folder `assets/icons/` dipanggil lewat nama berkas tanpa
  /// folder dan `.svg`, lengkap dengan penyesuaian optis (dipakai
  /// [FeatureIcons]): [scale] memperbesar/memperkecil gambar di dalam kotak
  /// ikon, [dx]/[dy] menggesernya (pecahan ukuran gambar), [turns] memutarnya
  /// kelipatan 90 derajat searah jarum jam.
  const WtsIcon.named(
    String name, {
    this.tintable = true,
    this.scale = 1,
    this.dx = 0,
    this.dy = 0,
    this.turns = 0,
  }) : asset = 'assets/icons/$name.svg',
       material = null;

  /// Cadangan ikon Material untuk bentuk yang belum ada di set ikon desain.
  const WtsIcon.material(IconData this.material)
    : asset = '',
      tintable = true,
      scale = 1,
      dx = 0,
      dy = 0,
      turns = 0;

  final String asset;
  final bool tintable;
  final IconData? material;
  final double scale;
  final double dx;
  final double dy;
  final int turns;
}

abstract final class WtsIcons {
  static const String _dir = 'assets/icons';

  static const WtsIcon arrowBigDown = WtsIcon('$_dir/arrow-big-down-black.svg');
  static const WtsIcon arrowBigUp = WtsIcon('$_dir/arrow-big-up-black.svg');
  static const WtsIcon arrowBigUpBlue = WtsIcon('$_dir/arrow-big-up-blue.svg');
  static const WtsIcon arrowDown = WtsIcon('$_dir/arrow-down.svg');
  static const WtsIcon arrowUpDown = WtsIcon('$_dir/arrow-up-down.svg');
  static const WtsIcon arrowUpLeft = WtsIcon('$_dir/arrow-up-left.svg');
  static const WtsIcon badgeCheck = WtsIcon('$_dir/badge-check.svg');
  static const WtsIcon bell = WtsIcon('$_dir/bell-gray-20-64748b.svg');
  static const WtsIcon bellDot = WtsIcon('$_dir/bell-dot.svg');
  static const WtsIcon bookmark = WtsIcon('$_dir/bookmark-black.svg');
  static const WtsIcon bookmarkFilled = WtsIcon('$_dir/bookmark-filled.svg');
  static const WtsIcon calendar = WtsIcon('$_dir/calendar-days.svg');
  static const WtsIcon calendarDays = WtsIcon('$_dir/calendar-days.svg');
  static const WtsIcon camera = WtsIcon('$_dir/camera-blue.svg');
  static const WtsIcon chat = WtsIcon('$_dir/message-circle-gray-20.svg');
  static const WtsIcon check = WtsIcon('$_dir/check-dark-14-334155-sw1_45833.svg');
  static const WtsIcon checkCheck = WtsIcon('$_dir/check-check-gray.svg');
  static const WtsIcon checkWhite = WtsIcon('$_dir/check-white-16-sw2.svg');
  static const WtsIcon chevronDown = WtsIcon('$_dir/chevron-down-black-24.svg');
  static const WtsIcon chevronLeft = WtsIcon('$_dir/chevron-left-dark-20-1e293b.svg');
  static const WtsIcon chevronRight = WtsIcon('$_dir/chevron-right-lightgray-20-94a3b8-sw1_83333.svg');
  static const WtsIcon chevronUp = WtsIcon('$_dir/chevron-up-black-24.svg');
  static const WtsIcon circle = WtsIcon('$_dir/circle.svg');
  static const WtsIcon circleAlert = WtsIcon('$_dir/circle-alert.svg');
  static const WtsIcon circleCheck = WtsIcon('$_dir/circle-check-green.svg');
  static const WtsIcon circleHelp = WtsIcon('$_dir/circle-help.svg');
  static const WtsIcon circlePlus = WtsIcon('$_dir/circle-plus-blue.svg');
  static const WtsIcon circleX = WtsIcon('$_dir/circle-x.svg');
  static const WtsIcon clock = WtsIcon('$_dir/clock-dark-14.svg');
  static const WtsIcon copy = WtsIcon('$_dir/copy-blue.svg');
  static const WtsIcon download = WtsIcon('$_dir/download.svg');
  static const WtsIcon ellipsis = WtsIcon('$_dir/ellipsis-black-24.svg');
  static const WtsIcon eye = WtsIcon('$_dir/eye-indigo-20-4f46e5.svg');
  static const WtsIcon fileText = WtsIcon('$_dir/file-text-brown.svg');
  static const WtsIcon flag = WtsIcon('$_dir/flag-red-24-ff383c.svg');
  static const WtsIcon funnel = WtsIcon('$_dir/funnel.svg');
  static const WtsIcon globe = WtsIcon('$_dir/globe.svg');
  static const WtsIcon gripDots = WtsIcon('$_dir/grip-dots.svg');
  static const WtsIcon hash = WtsIcon('$_dir/hash.svg');
  static const WtsIcon hatGlasses = WtsIcon('$_dir/hat-glasses.svg');
  static const WtsIcon heart = WtsIcon('$_dir/heart-dark-16.svg');
  static const WtsIcon heartFilled = WtsIcon('$_dir/heart-filled.svg');
  static const WtsIcon home = WtsIcon('$_dir/home-gray.svg');
  static const WtsIcon image = WtsIcon('$_dir/image-dark-28-334155.svg');
  static const WtsIcon imageOff = WtsIcon('$_dir/image-off.svg');
  static const WtsIcon info = WtsIcon('$_dir/info-blue-20-2b5bf6.svg');
  static const WtsIcon lock = WtsIcon('$_dir/lock-navy.svg');
  static const WtsIcon lockGray = WtsIcon('$_dir/lock-gray.svg');
  static const WtsIcon lockOff = WtsIcon('$_dir/lock-off.svg');
  static const WtsIcon logOut = WtsIcon('$_dir/log-out.svg');
  static const WtsIcon mail = WtsIcon('$_dir/mail-blue.svg');
  static const WtsIcon mapPin = WtsIcon('$_dir/map-pin-rose.svg');
  static const WtsIcon messageDot = WtsIcon('$_dir/message-square-dot.svg');
  static const WtsIcon messageMore = WtsIcon('$_dir/message-circle-more-blue-24.svg');
  static const WtsIcon minus = WtsIcon('$_dir/minus-dark-20-475569-sw2_08333.svg');
  static const WtsIcon number12 = WtsIcon('$_dir/number-12-navy.svg');
  static const WtsIcon package = WtsIcon('$_dir/package.svg');
  static const WtsIcon pen = WtsIcon('$_dir/pen-blue-24.svg');
  static const WtsIcon plug = WtsIcon('$_dir/plug.svg');
  static const WtsIcon plus = WtsIcon('$_dir/plus-dark-24-334155-sw2_2.svg');
  static const WtsIcon plusWhite = WtsIcon('$_dir/plus-white-20-sw2_08333.svg');
  static const WtsIcon reply = WtsIcon('$_dir/reply-dark.svg');
  static const WtsIcon search = WtsIcon('$_dir/search-dark-24.svg');
  static const WtsIcon send = WtsIcon('$_dir/send-gray.svg');
  static const WtsIcon settings = WtsIcon('$_dir/settings-black-24-sw2.svg');
  static const WtsIcon share = WtsIcon('$_dir/share.svg');
  static const WtsIcon shareNodes = WtsIcon('$_dir/share-nodes.svg');
  static const WtsIcon shield = WtsIcon('$_dir/shield-check-blue.svg');
  static const WtsIcon shieldCheck = WtsIcon('$_dir/shield-check-green.svg');
  static const WtsIcon shoppingBag = WtsIcon('$_dir/shopping-bag-dark.svg');
  static const WtsIcon smile = WtsIcon('$_dir/smile.svg');
  static const WtsIcon sparkle = WtsIcon('$_dir/sparkle-indigo.svg');
  static const WtsIcon squarePen = WtsIcon('$_dir/square-pen.svg');
  static const WtsIcon starCircle = WtsIcon('$_dir/star-circle.svg');
  static const WtsIcon store = WtsIcon('$_dir/store-gray-20.svg');
  static const WtsIcon sun = WtsIcon('$_dir/sun.svg');
  static const WtsIcon tag = WtsIcon('$_dir/tag-gray.svg');
  static const WtsIcon trash = WtsIcon('$_dir/trash.svg');
  static const WtsIcon triangleUp = WtsIcon('$_dir/triangle-up-broken.svg');
  static const WtsIcon user = WtsIcon('$_dir/user-gray-20-64748b-sw1_66667.svg');
  static const WtsIcon users = WtsIcon('$_dir/users.svg');
  static const WtsIcon x = WtsIcon('$_dir/x-navy.svg');
  static const WtsIcon zap = WtsIcon('$_dir/zap-amber-20-f59e0b-sw1_66667.svg');

  // Logo & ubin berwarna (warna asli dipertahankan).
  static const WtsIcon facebook = WtsIcon('$_dir/facebook.svg', tintable: false);
  static const WtsIcon google = WtsIcon('$_dir/google.svg', tintable: false);
  static const WtsIcon instagram = WtsIcon('$_dir/instagram.svg', tintable: false);
  static const WtsIcon whatsapp = WtsIcon('$_dir/whatsapp.svg', tintable: false);
  static const WtsIcon clockTile = WtsIcon('$_dir/clock-tile.svg', tintable: false);
  static const WtsIcon heartTile = WtsIcon('$_dir/heart-tile.svg', tintable: false);
  static const WtsIcon linkTile = WtsIcon('$_dir/link-tile.svg', tintable: false);
  static const WtsIcon messageMoreTile = WtsIcon('$_dir/message-circle-more-tile.svg', tintable: false);
  static const WtsIcon shieldCheckTile = WtsIcon('$_dir/shield-check-tile.svg', tintable: false);
  static const WtsIcon shoppingBagTile = WtsIcon('$_dir/shopping-bag-tile.svg', tintable: false);

  /// Padanan ikon Material -> SVG (dipakai [WIcon]).
  static final Map<IconData, WtsIcon> materialMap = <IconData, WtsIcon>{
    Icons.add_rounded: plus,
    Icons.arrow_back_ios_new_rounded: chevronLeft,
    Icons.arrow_back_rounded: chevronLeft,
    Icons.arrow_downward_rounded: arrowBigDown,
    Icons.arrow_upward_rounded: arrowBigUp,
    Icons.article_outlined: fileText,
    Icons.assignment_outlined: fileText,
    Icons.bolt_rounded: zap,
    Icons.bookmark_border_rounded: bookmark,
    Icons.bookmark_rounded: bookmarkFilled,
    Icons.camera_alt_outlined: camera,
    Icons.cancel_outlined: circleX,
    Icons.chat_bubble_outline_rounded: chat,
    Icons.chat_bubble_rounded: chat,
    Icons.chat_rounded: chat,
    Icons.check_circle_outline_rounded: circleCheck,
    Icons.check_circle_rounded: circleCheck,
    Icons.check_rounded: check,
    Icons.chevron_left_rounded: chevronLeft,
    Icons.chevron_right_rounded: chevronRight,
    Icons.close_rounded: x,
    Icons.cloud_off_rounded: plug,
    Icons.content_copy_rounded: copy,
    Icons.delete_outline_rounded: trash,
    Icons.description_outlined: fileText,
    Icons.drag_indicator_rounded: gripDots,
    Icons.edit_note_rounded: squarePen,
    Icons.edit_outlined: pen,
    Icons.error_outline_rounded: circleAlert,
    Icons.event_outlined: calendar,
    Icons.expand_more_rounded: chevronDown,
    Icons.favorite_border_rounded: heart,
    Icons.file_download_outlined: download,
    Icons.filter_alt_outlined: funnel,
    Icons.flag_outlined: flag,
    Icons.forum_outlined: chat,
    Icons.groups_outlined: users,
    Icons.help_outline_rounded: circleHelp,
    Icons.history_rounded: clock,
    Icons.home_rounded: home,
    Icons.image_outlined: image,
    Icons.info_outline_rounded: info,
    Icons.ios_share_rounded: share,
    Icons.keyboard_arrow_down_rounded: chevronDown,
    Icons.keyboard_arrow_up_rounded: chevronUp,
    Icons.language_rounded: globe,
    Icons.location_on_outlined: mapPin,
    Icons.lock_outline_rounded: lock,
    Icons.lock_person_outlined: lock,
    Icons.logout_rounded: logOut,
    Icons.mail_outline_rounded: mail,
    Icons.masks_outlined: hatGlasses,
    Icons.more_horiz_rounded: ellipsis,
    Icons.north_west_rounded: arrowUpLeft,
    Icons.notifications_none_rounded: bell,
    Icons.notifications_rounded: bell,
    Icons.person_off_outlined: user,
    Icons.person_outline_rounded: user,
    Icons.person_rounded: user,
    Icons.person_search_rounded: user,
    Icons.photo_camera_outlined: camera,
    Icons.photo_camera_rounded: camera,
    Icons.photo_library_outlined: image,
    Icons.reply_rounded: reply,
    Icons.search_off_rounded: search,
    Icons.search_rounded: search,
    Icons.sell_outlined: tag,
    Icons.send_rounded: send,
    Icons.settings_outlined: settings,
    Icons.share_outlined: share,
    Icons.shield_outlined: shield,
    Icons.shopping_bag_outlined: shoppingBag,
    Icons.shopping_bag_rounded: shoppingBag,
    Icons.storefront_outlined: store,
    Icons.storefront_rounded: store,
    Icons.swap_vert_rounded: arrowUpDown,
    Icons.verified_outlined: badgeCheck,
    Icons.verified_rounded: badgeCheck,
    Icons.verified_user_outlined: shieldCheck,
    Icons.visibility_outlined: eye,
    Icons.warning_amber_rounded: circleAlert,
    Icons.wb_sunny_outlined: sun,
  };
}

/// Menggambar [WtsIcon] dengan ukuran/warna seperti `Icon`. Bila [size] atau
/// [color] kosong, mengikuti `IconTheme` terdekat.
class AppIcon extends StatelessWidget {
  const AppIcon(
    this.icon, {
    super.key,
    this.size,
    this.color,
    this.semanticLabel,
  });

  /// Boleh null: digambar sebagai ruang kosong seukuran [size].
  final WtsIcon? icon;
  final double? size;
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final s = size ?? theme.size ?? 24;
    final c = color ?? theme.color;
    final icon = this.icon;
    if (icon == null) {
      return SizedBox(width: s, height: s);
    }
    final material = icon.material;
    if (material != null) {
      return Icon(material, size: s, color: c, semanticLabel: semanticLabel);
    }
    // Dibungkus Center(widthFactor/heightFactor: 1) supaya ikon tetap [s] x [s]
    // walau induknya kotak berukuran tetap (mis. SizedBox 52x48, FAB 56x56).
    // Tanpa ini, SvgPicture ditarik memenuhi kotak itu sehingga `size` diabaikan
    // (beda dengan `Icon` bawaan Flutter yang selalu memusatkan glyph-nya).
    final box = s * icon.scale;
    Widget svg = SvgPicture.asset(
      icon.asset,
      width: box,
      height: box,
      fit: BoxFit.contain,
      semanticsLabel: semanticLabel,
      colorFilter: icon.tintable && c != null
          ? ColorFilter.mode(c, BlendMode.srcIn)
          : null,
    );
    if (icon.dx != 0 || icon.dy != 0) {
      svg = Transform.translate(
        offset: Offset(icon.dx * box, icon.dy * box),
        child: svg,
      );
    }
    if (icon.turns % 4 != 0) {
      svg = RotatedBox(quarterTurns: icon.turns, child: svg);
    }
    return Center(
      widthFactor: 1,
      heightFactor: 1,
      child: SizedBox(
        width: s,
        height: s,
        child: icon.scale == 1
            ? svg
            : OverflowBox(
                minWidth: 0,
                minHeight: 0,
                maxWidth: box,
                maxHeight: box,
                child: svg,
              ),
      ),
    );
  }
}

/// Pengganti langsung `Icon(Icons.xxx, ...)`: memakai SVG bila ada padanannya
/// di [WtsIcons.materialMap], selain itu ikon Material.
class WIcon extends StatelessWidget {
  const WIcon(
    this.icon, {
    super.key,
    this.size,
    this.color,
    this.semanticLabel,
    this.textDirection,
  });

  final IconData? icon;
  final double? size;
  final Color? color;
  final String? semanticLabel;
  final TextDirection? textDirection;

  @override
  Widget build(BuildContext context) {
    final data = icon;
    final mapped = data == null ? null : WtsIcons.materialMap[data];
    if (mapped != null) {
      return AppIcon(
        mapped,
        size: size,
        color: color,
        semanticLabel: semanticLabel,
      );
    }
    return Icon(
      data,
      size: size,
      color: color,
      semanticLabel: semanticLabel,
      textDirection: textDirection,
    );
  }
}
