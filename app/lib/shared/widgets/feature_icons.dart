import 'package:flutter/material.dart';

import 'app_icons.dart';

/// Daftar ikon fitur Market, Chat, dan Notifikasi (set ikon desain Figma
/// beserta penyesuaian optisnya). Ikon dasar aplikasi (nav, profil, Home)
/// ada di [WtsIcons]; keduanya memakai kelas [WtsIcon] dan widget [AppIcon]
/// yang sama, jadi bisa dicampur bebas.
abstract final class FeatureIcons {
  // --- Navigasi & aksi umum ---
  static const home = WtsIcon.named('home-gray', scale: 0.84, dy: 0.021);
  static const store = WtsIcon.named('store-blue-24', scale: 0.86, dy: 0.021);
  static const chat = WtsIcon.named('message-circle-blue-24', scale: 0.86);
  static const bell = WtsIcon.named('bell-gray-20-64748b', scale: 0.9);
  static const user = WtsIcon.named('user-dark-25-334155', scale: 1.02, dy: -0.07);
  static const settings = WtsIcon.named('settings-black-24-sw2', scale: 0.86);
  static const search = WtsIcon.named('search-dark-24');
  static const filter = WtsIcon.named('funnel', scale: 0.82);
  static const plus = WtsIcon.named('plus-dark-24-334155-sw2_2', scale: 0.76);
  static const minus = WtsIcon.named('minus-dark-20-475569-sw2_08333', scale: 0.75);
  static const close = WtsIcon.named('x-black', scale: 0.58);
  static const check = WtsIcon.named('check-white-16-sw2', scale: 0.82);
  static const checkAll = WtsIcon.named('check-check-gray', scale: 0.89);
  static const chevronLeft = WtsIcon.named('chevron-left-black-24', scale: 0.85);
  static const chevronRight =
      WtsIcon.named('chevron-right-lightgray-20-94a3b8-sw1_83333', scale: 0.84);
  static const chevronDown = WtsIcon.named('chevron-down-black-24', scale: 0.85);
  static const chevronUp = WtsIcon.named('chevron-up-black-24', scale: 0.85);
  static const moreVert = WtsIcon.named('ellipsis-black-24', turns: 1, scale: 0.89);
  static const arrowUpLeft = WtsIcon.named('arrow-up-left');
  static const squareEdit = WtsIcon.named('square-pen', scale: 0.87, dx: -0.02, dy: 0.02);
  static const trash = WtsIcon.named('trash', scale: 0.82);
  static const reply = WtsIcon.named('reply-dark', scale: 0.9);
  static const send = WtsIcon.named('send-gray', scale: 0.84);

  // --- Konten ---
  static const bag = WtsIcon.named('shopping-bag-dark', scale: 0.8);
  static const heart = WtsIcon.named('heart-dark-16', scale: 0.8);
  static const heartFilled = WtsIcon.named('heart-filled', scale: 0.8);
  static const image = WtsIcon.named('image-blue-24-2563eb', scale: 0.91);
  static const camera = WtsIcon.named('camera-blue', scale: 0.83);
  static const pin = WtsIcon.named('map-pin-blue', scale: 0.94);
  static const tag = WtsIcon.named('tag-gray', scale: 0.82);
  static const clock = WtsIcon.named('clock-dark-24', scale: 0.9);
  static const calendar = WtsIcon.named('calendar', scale: 0.9);
  static const calendarDays = WtsIcon.named('calendar-days', scale: 0.9, dy: 0.021);
  static const calendarX = WtsIcon.named('calendar-x', scale: 0.9, dx: -0.021, dy: 0.021);
  static const lock = WtsIcon.named('lock-gray', scale: 0.9);
  static const info = WtsIcon.named('info-blue-20-2b5bf6', scale: 0.9);
  static const eye = WtsIcon.named('eye-indigo-20-4f46e5', scale: 0.94);
  static const verified = WtsIcon.named('badge-check');
  static const zap = WtsIcon.named('zap-amber-20-f59e0b-sw1_66667', scale: 0.87);
  static const chatUnread = WtsIcon.named('message-square-dot', scale: 0.86, dy: -0.021);
  static const circleCheck = WtsIcon.named('circle-check-green', scale: 0.97);
  static const circlePlus = WtsIcon.named('circle-plus-dark', scale: 0.9);
  static const circleX = WtsIcon.named('circle-x', scale: 0.99);
  static const package = WtsIcon.named('package', scale: 0.75);

  // --- Pengganti terdekat untuk kategori produk ---
  static const fileText = WtsIcon.named('file-text-brown', scale: 0.82);
  static const plug = WtsIcon.named('plug', scale: 0.9);
  static const gridDots = WtsIcon.named('grip-dots', scale: 0.88);

  // --- Belum ada di set ikon desain (cadangan Material) ---
  static const link = WtsIcon.material(Icons.link_rounded);
  static const phone = WtsIcon.material(Icons.phone_in_talk_outlined);
  static const star = WtsIcon.material(Icons.star_rounded);
  static const starBorder = WtsIcon.material(Icons.star_border_rounded);
  static const refresh = WtsIcon.material(Icons.refresh_rounded);
  static const wifiOff = WtsIcon.material(Icons.wifi_off_rounded);
  static const handshake = WtsIcon.material(Icons.handshake_outlined);
  static const calculator = WtsIcon.material(Icons.calculate_rounded);
  static const laptop = WtsIcon.material(Icons.laptop_mac_rounded);
  static const mouse = WtsIcon.material(Icons.mouse_rounded);
  static const videocam = WtsIcon.material(Icons.videocam_rounded);
  static const memory = WtsIcon.material(Icons.memory_rounded);
  static const clothes = WtsIcon.material(Icons.checkroom_rounded);
  static const science = WtsIcon.material(Icons.science_rounded);
  static const devices = WtsIcon.material(Icons.devices_other_rounded);
  static const draw = WtsIcon.material(Icons.draw_rounded);
  static const chair = WtsIcon.material(Icons.chair_alt_rounded);
}