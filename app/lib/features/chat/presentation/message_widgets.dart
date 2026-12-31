import 'package:wts/core/theme/dark_palette.dart';
import 'package:wts/shared/widgets/hold_menu.dart';
import 'package:wts/shared/widgets/linkified_text.dart';
import 'package:wts/shared/widgets/glass_surface.dart';

import 'dart:io';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wts/core/utils/format.dart';
import 'package:wts/features/chat/domain/chat_models.dart';
import 'package:wts/features/chat/presentation/chat_ui.dart';
import 'package:wts/features/chat/presentation/link_utils.dart';
import 'package:wts/shared/models/app_user.dart';
import 'package:wts/shared/widgets/app_icons.dart';
import 'package:wts/core/l10n/tr_text.dart';
import 'package:wts/features/chat/presentation/chat_image_providers.dart';
import 'package:wts/shared/widgets/simple_image_viewer.dart';

// ------------------------------------------------------------------ daftar

/// Daftar pesan rata atas (terbaru di bawah). Otomatis turun ke pesan terbaru
/// saat [changeToken] berubah.
class ChatListView extends StatefulWidget {
  const ChatListView({
    super.key,
    required this.children,
    required this.changeToken,
    this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 16),
    this.buildAll = false,
  });

  /// Bangun semua item sekaligus, supaya item di luar layar tetap punya posisi
  /// (dibutuhkan animasi kartu aksi di chat market).
  final bool buildAll;

  final List<Widget> children;
  final Object changeToken;
  final EdgeInsets padding;

  @override
  State<ChatListView> createState() => _ChatListViewState();
}

class _ChatListViewState extends State<ChatListView> {
  final _controller = ScrollController();

  @override
  void initState() {
    super.initState();
    _toBottom(animate: false);
  }

  @override
  void didUpdateWidget(covariant ChatListView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.changeToken != widget.changeToken) _toBottom(animate: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toBottom({required bool animate}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_controller.hasClients) return;
      final max = _controller.position.maxScrollExtent;
      if (animate) {
        _controller.animateTo(
          max,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      } else {
        _controller.jumpTo(max);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.buildAll) {
      return SingleChildScrollView(
        controller: _controller,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: widget.padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: widget.children,
        ),
      );
    }
    return ListView(
      controller: _controller,
      padding: widget.padding,
      children: widget.children,
    );
  }
}

/// Chip pemisah hari ("Hari ini").
class DayChip extends StatelessWidget {
  const DayChip({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
          decoration: BoxDecoration(
            color: Colors.white.surfaceTone,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: ChatColors.ink.textTone,
            ),
          ),
        ),
      ),
    );
  }
}

/// Susun item pesan + pemisah hari. [itemBuilder] boleh mengembalikan
/// beberapa widget (mis. pesan + kartu aksi) dalam satu Column.
List<Widget> buildChatItems(
  List<ChatMessage> messages,
  Widget Function(ChatMessage message) itemBuilder,
) {
  final out = <Widget>[];
  for (var i = 0; i < messages.length; i++) {
    final m = messages[i];
    if (i == 0 || !sameDay(messages[i - 1].createdAt, m.createdAt)) {
      out.add(DayChip(label: dayLabel(m.createdAt)));
    }
    out.add(itemBuilder(m));
  }
  return out;
}

// ----------------------------------------------------------------- balasan

class ReplyDraft {
  const ReplyDraft({required this.name, required this.text});

  final String name;
  final String text;
}

/// Pratinjau balasan di atas kolom ketik.
class ReplyPreviewBar extends StatelessWidget {
  const ReplyPreviewBar({
    super.key,
    required this.draft,
    required this.onClose,
  });

  final ReplyDraft draft;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
      decoration: BoxDecoration(
        color: ChatColors.blueSoft.surfaceTone,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 34,
            decoration: BoxDecoration(
              color: ChatColors.blue.surfaceTone,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  draft.name,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: ChatColors.blue.textTone,
                  ),
                ),
                Text(
                  draft.text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: ChatColors.text2.textTone,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onClose,
            icon: const AppIcon(FeatureIcons.close, size: 18),
            color: ChatColors.muted.textTone,
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}

/// Aksi pada pesan (tekan lama): 'reply' / 'delete' / 'report' / 'mod'.
/// 'report' untuk pesan orang lain; 'mod' khusus moderator/admin.
Future<String?> showMessageActions(
  BuildContext context, {
  required bool canDelete,
  bool canReport = false,
  bool canModerate = false,
}) {
  final held = HoldSnapshot.take();
  if (held != null) {
    return showHoldMenu<String>(
      context,
      target: held.rect,
      preview: held.preview,
      actions: [
        const HoldAction('reply', Icons.reply_rounded, 'Balas'),
        if (canDelete)
          const HoldAction(
            'delete',
            Icons.delete_outline_rounded,
            'Hapus untuk semua orang',
            danger: true,
          ),
        if (canReport)
          const HoldAction(
            'report',
            Icons.flag_outlined,
            'Laporkan pesan',
            danger: true,
          ),
        if (canModerate)
          const HoldAction(
            'mod',
            Icons.gavel_rounded,
            'Hapus pesan (moderator)',
            danger: true,
          ),
      ],
    );
  }
  return showChatSheet<String>(
    context,
    builder: (ctx) => ChatSheetFrame(
      showClose: false,
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ActionRow(
            icon: FeatureIcons.reply,
            label: 'Balas',
            onTap: () => Navigator.of(ctx).pop('reply'),
          ),
          if (canDelete)
            _ActionRow(
              icon: FeatureIcons.trash,
              label: 'Hapus untuk semua orang',
              color: ChatColors.red,
              onTap: () => Navigator.of(ctx).pop('delete'),
            ),
          if (canReport)
            _ActionRow(
              icon: FeatureIcons.info,
              label: 'Laporkan pesan',
              color: ChatColors.red,
              onTap: () => Navigator.of(ctx).pop('report'),
            ),
          if (canModerate)
            _ActionRow(
              icon: FeatureIcons.trash,
              label: 'Hapus pesan (moderator)',
              color: ChatColors.red,
              onTap: () => Navigator.of(ctx).pop('mod'),
            ),
        ],
      ),
    ),
  );
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = ChatColors.ink,
  });

  final WtsIcon icon;
  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            AppIcon(icon, color: color, size: 24),
            const SizedBox(width: 14),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: color.textTone,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ bubble

/// Sudut bubble: satu sudut atas (di sisi pengirim) dibuat lancip.
BorderRadius _bubbleRadius(bool mine) {
  const round = Radius.circular(18);
  const tail = Radius.circular(3);
  return BorderRadius.only(
    topLeft: mine ? round : tail,
    topRight: mine ? tail : round,
    bottomLeft: round,
    bottomRight: round,
  );
}

class MessageBubble extends StatelessWidget {
  const MessageBubble({
    super.key,
    required this.message,
    required this.meId,
    this.market = false,
    this.onLongPress,
    this.onReply,
  });

  final ChatMessage message;
  final String meId;

  /// Dipanggil saat bubble digeser ke kanan.
  final VoidCallback? onReply;

  /// Gaya chat market: avatar di sisi bubble, bubble saya berbingkai.
  final bool market;
  final VoidCallback? onLongPress;

  bool get _mine => message.senderId == meId;

  @override
  Widget build(BuildContext context) {
    final m = message;
    if (m.isSystem) return SystemChip(message: m, meId: meId);

    final mine = _mine;
    final key = GlobalKey();
    final bubble = Builder(
      builder: (_) => GestureDetector(
        onLongPress: onLongPress == null
            ? null
            : () async {
                await HoldSnapshot.mark(key.currentContext!);
                onLongPress!();
              },
        child: RepaintBoundary(
          key: key,
          child: m.type == MessageType.image
              ? _ImageBubble(message: m, mine: mine)
              : _TextBubble(message: m, mine: mine, market: market),
        ),
      ),
    );

    if (!market) {
      return _SwipeToReply(
        onReply: onReply,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Align(
            alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
            child: bubble,
          ),
        ),
      );
    }

    final avatar = ChatAvatar(
      user: userById(m.senderId ?? ''),
      size: 44,
      openProfile: true,
    );
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: mine
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        children: mine
            ? [Flexible(child: bubble), const SizedBox(width: 8), avatar]
            : [avatar, const SizedBox(width: 8), Flexible(child: bubble)],
      ),
    );
    return _SwipeToReply(onReply: onReply, child: row);
  }
}

/// Geser ke kanan untuk membalas, seperti WhatsApp.
class _SwipeToReply extends StatefulWidget {
  const _SwipeToReply({required this.child, this.onReply});

  final Widget child;
  final VoidCallback? onReply;

  @override
  State<_SwipeToReply> createState() => _SwipeToReplyState();
}

class _SwipeToReplyState extends State<_SwipeToReply> {
  static const double _trigger = 56;
  static const double _max = 80;

  double _dx = 0;
  bool _dragging = false;

  void _end() {
    final reply = _dx >= _trigger;
    setState(() {
      _dragging = false;
      _dx = 0;
    });
    if (reply) widget.onReply?.call();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.onReply == null) return widget.child;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: (_) => setState(() => _dragging = true),
      onHorizontalDragUpdate: (d) {
        final next = (_dx + d.delta.dx).clamp(0.0, _max);
        // Getar sekali saat melewati batas.
        if (_dx < _trigger && next >= _trigger) HapticFeedback.lightImpact();
        setState(() => _dx = next);
      },
      onHorizontalDragEnd: (_) => _end(),
      onHorizontalDragCancel: _end,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: _dx),
        duration: Duration(milliseconds: _dragging ? 0 : 220),
        curve: Curves.easeOutCubic,
        child: widget.child,
        builder: (context, dx, child) => Stack(
          children: [
            Positioned(
              left: 4,
              top: 0,
              bottom: 0,
              child: Opacity(
                opacity: (dx / _trigger).clamp(0.0, 1.0),
                child: Icon(
                  Icons.reply_rounded,
                  size: 22,
                  color: ChatColors.blue.textTone,
                ),
              ),
            ),
            Transform.translate(offset: Offset(dx, 0), child: child),
          ],
        ),
      ),
    );
  }
}

class _Stamp extends StatelessWidget {
  const _Stamp({
    required this.time,
    required this.color,
    required this.showTicks,
    required this.read,
    required this.readColor,
  });

  final DateTime time;
  final Color color;
  final bool showTicks;
  final bool read;
  final Color readColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          dotClock(time),
          style: TextStyle(fontSize: 10.5, color: color.textTone, height: 1.2),
        ),
        if (showTicks) ...[
          const SizedBox(width: 4),
          AppIcon(
            FeatureIcons.checkAll,
            size: 16,
            color: read ? readColor : color,
          ),
        ],
      ],
    );
  }
}

class _TextBubble extends StatelessWidget {
  const _TextBubble({
    required this.message,
    required this.mine,
    required this.market,
  });

  final ChatMessage message;
  final bool mine;
  final bool market;

  @override
  Widget build(BuildContext context) {
    final m = message;
    final solid = mine && !market; // DM: bubble saya biru penuh.
    final fg = solid
        ? Colors.white
        : (mine ? ChatColors.text2 : ChatColors.ink);
    final sub = solid
        ? Colors.white.withValues(alpha: .78)
        : (mine ? const Color(0xFF7C879B) : ChatColors.muted);
    final tickRead = solid ? Colors.white : ChatColors.blue;

    final Color fill;
    Border? border;
    if (solid) {
      fill = ChatColors.mine;
    } else if (mine) {
      fill = const Color(0xFFFAFBFD).surfaceTone;
      border = Border.all(color: Color(0xFFC8CEDD).lineTone, width: 1.5);
    } else {
      fill = Colors.white.surfaceTone;
    }

    final stamp = _Stamp(
      time: m.createdAt,
      color: sub,
      showTicks: mine,
      read: m.readByOther,
      readColor: tickRead,
    );

    final replyText = m.meta['replyText'] as String?;
    final replyName = m.meta['replyName'] as String?;

    final Widget body;
    if (m.type == MessageType.text) {
      body = Wrap(
        alignment: WrapAlignment.end,
        crossAxisAlignment: WrapCrossAlignment.end,
        runSpacing: 2,
        children: [
          LinkifiedText(
            m.body ?? '',
            style: TextStyle(color: fg.textTone, fontSize: 13, height: 1.35),
            // Di bubble biru, biru muda supaya tetap terbaca.
            linkColor: solid ? const Color(0xFFBFE3FF) : ChatColors.blue,
          ),
          // Jarak lewat Padding agar ikut terhitung saat mengukur lebar.
          Padding(padding: const EdgeInsets.only(left: 10), child: stamp),
        ],
      );
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          Align(alignment: Alignment.centerLeft, child: _special(context, fg)),
          const SizedBox(height: 4),
          stamp,
        ],
      );
    }

    return Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width * .74,
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 14, 9),
      decoration: BoxDecoration(
        color: fill.surfaceTone,
        borderRadius: _bubbleRadius(mine),
        border: border,
      ),
      // Lebar bubble mengikuti isi terpanjang, bukan selalu maksimal.
      child: IntrinsicWidth(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (replyText != null)
              _Quote(name: replyName ?? '', text: replyText, onSolid: solid),
            body,
          ],
        ),
      ),
    );
  }

  Widget _special(BuildContext context, Color fg) {
    final m = message;
    switch (m.type) {
      case MessageType.link:
        final url = m.body ?? '';
        return InkWell(
          onTap: () => confirmAndOpenLink(context, url),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppIcon(FeatureIcons.link, color: fg, size: 20),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  url,
                  style: TextStyle(
                    color: fg.textTone,
                    fontSize: 13,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ),
        );
      case MessageType.location:
        final lat = (m.meta['lat'] as num?)?.toDouble() ?? 0;
        final lng = (m.meta['lng'] as num?)?.toDouble() ?? 0;
        return InkWell(
          onTap: () => openMaps(lat, lng),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppIcon(FeatureIcons.pin, color: fg),
                  const SizedBox(width: 6),
                  Text(
                    'Lokasi dibagikan',
                    style: TextStyle(
                      color: fg.textTone,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}',
                style: TextStyle(
                  color: fg.withValues(alpha: .8).textTone,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Buka di Google Maps',
                style: TextStyle(
                  color: fg.textTone,
                  fontSize: 11,
                  decoration: TextDecoration.underline,
                ),
              ),
            ],
          ),
        );
      case MessageType.contact:
        final phone = (m.meta['phone'] as String?) ?? '';
        return InkWell(
          onTap: () => openWhatsApp(phone),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppIcon(FeatureIcons.phone, color: fg),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hubungi via WhatsApp',
                    style: TextStyle(
                      color: fg.textTone,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    phone,
                    style: TextStyle(
                      color: fg.withValues(alpha: .85).textTone,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      case MessageType.text:
      case MessageType.image:
      case MessageType.offer:
      case MessageType.system:
        return const SizedBox.shrink();
    }
  }
}

/// Kutipan balasan di dalam bubble.
class _Quote extends StatelessWidget {
  const _Quote({required this.name, required this.text, required this.onSolid});

  final String name;
  final String text;
  final bool onSolid;

  @override
  Widget build(BuildContext context) {
    final bar = onSolid ? Colors.white : ChatColors.blue;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(10, 8, 12, 8),
      decoration: BoxDecoration(
        color:
            (onSolid
                    ? Colors.white.withValues(alpha: .16)
                    : ChatColors.blueSoft)
                .surfaceTone,
        borderRadius: BorderRadius.circular(12),
        border: Border(left: BorderSide(color: bar.lineTone, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            name,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color:
                  (onSolid ? Colors.white.textTone : ChatColors.blue.textTone)
                      .textTone,
            ),
          ),
          Text(
            text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              color:
                  (onSolid
                          ? Colors.white.withValues(alpha: .88)
                          : ChatColors.text2.textTone)
                      .textTone,
            ),
          ),
        ],
      ),
    );
  }
}

class _ImageBubble extends ConsumerWidget {
  const _ImageBubble({required this.message, required this.mine});

  final ChatMessage message;
  final bool mine;

  Widget _placeholder() {
    return Container(
      color: Color(0xFFE3EAFF).surfaceTone,
      alignment: Alignment.center,
      child: AppIcon(
        FeatureIcons.image,
        size: 44,
        color: Color(0xFF5B7FEA).textTone,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // meta.path = berkas di bucket privat -> URL bertanda tangan.
    // meta.imagePath = berkas lokal (baru dipilih, belum terunggah).
    final remote = message.meta['path'] as String?;
    final local = message.meta['imagePath'] as String?;
    String? source;
    Widget image;
    if (remote != null && remote.isNotEmpty) {
      final url = ref.watch(chatImageUrlProvider(remote));
      source = url.value;
      image = url.when(
        data: (u) => Image.network(
          u,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _placeholder(),
          loadingBuilder: (_, child, progress) =>
              progress == null ? child : _placeholder(),
        ),
        loading: _placeholder,
        error: (_, _) => _placeholder(),
      );
    } else if (local != null && local.isNotEmpty) {
      source = local;
      image = Image.file(
        File(local),
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _placeholder(),
      );
    } else {
      image = _placeholder();
    }
    return GestureDetector(
      onTap: source == null
          ? null
          : () => showSimpleImageViewer(
              context,
              source: source!,
              title: 'Foto chat',
              fileName: 'wts_chat',
            ),
      child: _frame(image),
    );
  }

  Widget _frame(Widget image) {
    return ClipRRect(
      borderRadius: _bubbleRadius(mine),
      child: SizedBox(
        width: 210,
        height: 175,
        child: Stack(
          fit: StackFit.expand,
          children: [
            image,
            Positioned(
              right: 10,
              bottom: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Color(0xE6888C99).surfaceTone,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  dotClock(message.createdAt),
                  style: TextStyle(
                    color: Colors.white.textTone,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Indikator "sedang mengetik" (tiga titik).
class TypingBubble extends StatelessWidget {
  const TypingBubble({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Container(
          width: 64,
          height: 40,
          decoration: BoxDecoration(
            color: Colors.white.surfaceTone,
            borderRadius: _bubbleRadius(false),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < 3; i++)
                Container(
                  width: 7,
                  height: 7,
                  margin: const EdgeInsets.symmetric(horizontal: 2.5),
                  decoration: BoxDecoration(
                    color: Color(0xFF8A97B5).surfaceTone,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------- pesan sistem

/// Chip pesan sistem (sepakat, sampai, dsb). Teks disusun dari meta agar
/// "Kamu"/nama menyesuaikan sudut pandang pembaca.
class SystemChip extends StatelessWidget {
  const SystemChip({super.key, required this.message, required this.meId});

  final ChatMessage message;
  final String meId;

  String _who(String? id) =>
      id == meId ? 'Kamu' : firstName(userById(id ?? ''));

  /// null = sembunyikan.
  String? _text() {
    final meta = message.meta;
    final kind = meta['kind'];
    final time = dotClock(message.createdAt);
    switch (kind) {
      case 'agreed':
        final price = meta['price'] as int?;
        final at = meta['meetAt'] as int?;
        final when = at == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(at);
        return [
          'Sepakat 2/2',
          if (price != null) formatRp(price),
          if (when != null) '${dayShort(when)} · ${dotClock(when)}',
        ].join(' · ');
      case 'arrived':
        return '${_who(meta['actor'] as String?)} menandai sudah sampai · $time';
      case 'departed':
        return '${_who(meta['actor'] as String?)} berangkat · $time';
      case 'sold':
        return 'Penjual menandai terjual · $time';
      case 'rescheduled':
        final at = meta['meetAt'] as int?;
        final when = at == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(at);
        final place = meta['place'] as String?;
        return [
          'Jadwal diubah',
          if (when != null) '${dayShort(when)} · ${dotClock(when)}',
          ?place,
          if (when == null) 'tanpa jadwal',
        ].join(' · ');
      case 'rejected':
        return null;
      default:
        return message.body ?? '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = _text();
    if (text == null || text.isEmpty) return const SizedBox.shrink();
    final kind = message.meta['kind'];
    WtsIcon? icon;
    Color iconColor = ChatColors.text2;
    if (kind == 'arrived') {
      icon = FeatureIcons.pin;
      iconColor = ChatColors.red;
    } else if (kind == 'sold') {
      icon = FeatureIcons.check;
      iconColor = ChatColors.green;
    } else if (kind == 'agreed' || kind == 'rescheduled') {
      icon = FeatureIcons.check;
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: Color(0xFFF7F9FD).surfaceTone,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Color(0xFFE3E8F3).lineTone),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                AppIcon(icon, size: 16, color: iconColor),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  text,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: ChatColors.text2.textTone,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------- kolom ketik

class ComposerAction {
  const ComposerAction({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final WtsIcon icon;
  final VoidCallback onTap;
}

/// Kolom ketik: [+] [Tulis pesan...] [kirim].
class ChatInputBar extends StatefulWidget {
  const ChatInputBar({
    super.key,
    required this.controller,
    required this.onSend,
    required this.onAttach,
    this.enabled = true,
    this.hint = 'Tulis pesan...',
  });

  final TextEditingController controller;
  final Future<void> Function() onSend;
  final VoidCallback onAttach;
  final bool enabled;
  final String hint;

  @override
  State<ChatInputBar> createState() => _ChatInputBarState();
}

class _ChatInputBarState extends State<ChatInputBar> {
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _hasText = widget.controller.text.trim().isNotEmpty;
    widget.controller.addListener(_onChanged);
  }

  @override
  void didUpdateWidget(covariant ChatInputBar old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_onChanged);
      widget.controller.addListener(_onChanged);
      _onChanged();
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    final has = widget.controller.text.trim().isNotEmpty;
    if (has != _hasText && mounted) setState(() => _hasText = has);
  }

  @override
  Widget build(BuildContext context) {
    final canSend = widget.enabled && _hasText;
    return Container(
      height: 56,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.white.surfaceTone,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Color(0xFFDCE2EF).lineTone),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: widget.enabled ? widget.onAttach : null,
            child: Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: Colors.white.surfaceTone,
                shape: BoxShape.circle,
                border: Border.all(color: Color(0xFFD5DAE5).lineTone),
              ),
              child: AppIcon(
                FeatureIcons.plus,
                size: 26,
                color: widget.enabled
                    ? ChatColors.ink.textTone
                    : ChatColors.hint.textTone,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: widget.controller,
              enabled: widget.enabled,
              minLines: 1,
              maxLines: 1,
              inputFormatters: [LengthLimitingTextInputFormatter(2000)],
              textInputAction: TextInputAction.send,
              onSubmitted: (_) {
                if (canSend) widget.onSend();
              },
              style: TextStyle(fontSize: 13, color: ChatColors.ink.textTone),
              decoration: InputDecoration.collapsed(
                hintText: widget.hint,
                hintStyle: TextStyle(
                  fontSize: 12.5,
                  color: ChatColors.hint.textTone,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: canSend ? widget.onSend : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: (canSend ? ChatColors.blue : const Color(0xFFEEF0F6))
                    .surfaceTone,
                shape: BoxShape.circle,
              ),
              child: AppIcon(
                FeatureIcons.send,
                size: 22,
                color: canSend
                    ? Colors.white.textTone
                    : Color(0xFF7C879B).textTone,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------- lampiran (+)

/// Sheet lampiran: tombol kamera + galeri terbaru. Bila [recentPhotos]
/// kosong, galeri diganti ubin aksi (Foto, Lokasi, Kontak WA, Tautan, Tawar).
///
/// Untuk menampilkan grid foto galeri seperti desain, isi [recentPhotos]
/// dengan path file foto (mis. dari paket photo_manager) dan [onPhoto].
Future<void> showAttachSheet(
  BuildContext context, {
  required List<ComposerAction> actions,
  VoidCallback? onCamera,
  List<String> recentPhotos = const [],
  ValueChanged<String>? onPhoto,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => ChatThemed(
      child: GlassSurface(
        child: Container(
          padding: EdgeInsets.only(
            top: 12,
            bottom: MediaQuery.paddingOf(ctx).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: Color(0xFFC9D1E0).surfaceTone,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(height: 18),
              Material(
                color: ChatColors.blue.surfaceTone,
                shape: const StadiumBorder(),
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: onCamera == null
                      ? null
                      : () {
                          Navigator.of(ctx).pop();
                          onCamera();
                        },
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 28, vertical: 13),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppIcon(
                          FeatureIcons.camera,
                          color: Colors.white.textTone,
                          size: 26,
                        ),
                        SizedBox(width: 10),
                        Text(
                          'Izinkan akses ke kamera',
                          style: TextStyle(
                            color: Colors.white.textTone,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              if (recentPhotos.isNotEmpty)
                Flexible(
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                    child: GridView.count(
                      crossAxisCount: 3,
                      mainAxisSpacing: 2,
                      crossAxisSpacing: 2,
                      shrinkWrap: true,
                      padding: EdgeInsets.zero,
                      children: [
                        for (final path in recentPhotos)
                          GestureDetector(
                            onTap: () {
                              Navigator.of(ctx).pop();
                              onPhoto?.call(path);
                            },
                            child: Image.file(
                              File(path),
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Container(
                                color: Color(0xFFE3EAFF).surfaceTone,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                )
              else
                Flexible(
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                    child: GridView.count(
                      crossAxisCount: 3,
                      mainAxisSpacing: 2,
                      crossAxisSpacing: 2,
                      shrinkWrap: true,
                      padding: EdgeInsets.zero,
                      children: [
                        for (final a in actions)
                          GestureDetector(
                            onTap: () {
                              Navigator.of(ctx).pop();
                              a.onTap();
                            },
                            child: Container(
                              color: ChatColors.blueTint.surfaceTone,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  AppIcon(
                                    a.icon,
                                    size: 30,
                                    color: ChatColors.blue.textTone,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    a.label,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: ChatColors.ink.textTone,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Nama pendek pengirim untuk kutipan balasan.
String replyNameFor(ChatMessage m, String meId) =>
    m.senderId == meId ? 'Kamu' : firstName(userById(m.senderId ?? ''));

/// Pembantu: AppUser pengirim (untuk tampilan).
AppUser senderOf(ChatMessage m) => userById(m.senderId ?? '');