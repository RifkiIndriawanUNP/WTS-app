import 'package:flutter/material.dart';
import 'package:wts/core/utils/format.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wts/core/session/session.dart';
import 'package:wts/core/utils/guard.dart';
import 'package:wts/features/chat/domain/chat_models.dart';
import 'package:wts/features/chat/presentation/app_window_card.dart';
import 'package:wts/features/chat/domain/market_chat.dart';
import 'package:wts/features/chat/domain/market_chat_repository.dart';
import 'package:wts/features/chat/presentation/chat_ui.dart';
import 'package:wts/features/chat/presentation/market_chat_header.dart';
import 'package:wts/features/chat/presentation/market_chat_providers.dart';
import 'package:wts/features/chat/presentation/market_chat_sheets.dart';
import 'package:wts/features/chat/presentation/market_chat_widgets.dart';
import 'package:wts/features/chat/presentation/message_widgets.dart';
import 'package:wts/features/chat/presentation/share_flows.dart';
import 'package:wts/features/market/domain/product.dart';
import 'package:wts/features/market/presentation/market_providers.dart';
import 'package:wts/core/theme/home_ui.dart' show openAuthorProfile;
import 'package:wts/features/moderation/domain/report.dart';
import 'package:wts/features/moderation/presentation/moderation_tools_flow.dart';
import 'package:wts/features/moderation/presentation/widgets/report_sheet.dart';
import 'package:wts/shared/models/app_user.dart';
import 'package:wts/shared/widgets/app_icons.dart';
import 'package:wts/shared/widgets/common_widgets.dart';
import 'package:wts/shared/widgets/dialogs.dart';
import 'package:wts/shared/widgets/wts_menu.dart';

class MarketChatRoomPage extends ConsumerStatefulWidget {
  const MarketChatRoomPage({super.key, required this.chatId});

  final String chatId;

  @override
  ConsumerState<MarketChatRoomPage> createState() =>
      _MarketChatRoomPageState();
}

class _MarketChatRoomPageState extends ConsumerState<MarketChatRoomPage> {
  bool _expanded = false;
  bool _cardOpen = true;
  String? _stageKey;
  final _mascotKey = GlobalKey();
  final _dockKey = GlobalKey();
  ReplyDraft? _reply;

  MarketChatRepository get _repo => ref.read(marketChatRepositoryProvider);

  // ----------------------------------------------------------------- kirim

  Future<void> _send(
    MessageType type, {
    String? body,
    Map<String, Object?>? meta,
  }) async {
    await guarded(
      context,
      () => _repo.sendMessage(
        widget.chatId,
        type,
        body: body,
        meta: meta ?? const {},
      ),
    );
  }

  Future<void> _sendText(String text) async {
    final reply = _reply;
    if (reply != null) setState(() => _reply = null);
    await _send(
      MessageType.text,
      body: text,
      meta: reply == null
          ? null
          : {'replyName': reply.name, 'replyText': reply.text},
    );
  }

  Future<void> _onLongPress(ChatMessage m, String meId) async {
    if (m.isSystem || m.type == MessageType.offer) return;
    final theirs = m.senderId != meId;
    final action = await showMessageActions(
      context,
      canDelete: m.senderId == meId,
      canReport: theirs,
      canModerate: theirs && ref.read(isModeratorProvider),
    );
    if (!mounted || action == null) return;
    if (action == 'report') {
      final sent = await showReportSheet(
        context,
        target: ReportTarget.message,
        targetId: m.id,
      );
      if (sent && mounted) showReportSentSnack(context);
    } else if (action == 'mod') {
      await runContentModeration(
        context,
        ref,
        target: ReportTarget.message,
        targetId: m.id,
        tool: ModTool.takedown,
      );
    } else if (action == 'reply') {
      setState(
        () => _reply = ReplyDraft(
          name: replyNameFor(m, meId),
          text: m.preview,
        ),
      );
    } else if (action == 'delete') {
      await _deleteMessage(m, meId);
    }
  }

  Future<void> _deleteMessage(ChatMessage m, String meId) async {
    if (m.senderId != meId || m.isSystem || m.type == MessageType.offer) return;
    final ok = await confirmDialog(
      context,
      title: 'Hapus pesan?',
      message: 'Pesan dihapus untuk semua orang (maks. 15 menit setelah dikirim).',
      confirmLabel: 'Hapus',
      destructive: true,
    );
    if (!ok || !mounted) return;
    await guarded(context, () => _repo.deleteMessage(widget.chatId, m.id));
  }

  /// Aturan hapus otomatis chat market (sama seperti lib awal).
  String _retentionText(MarketChat chat) {
    switch (chat.status) {
      case MarketChatStatus.negotiating:
        return chat.deleteAt == null
            ? 'Chat negosiasi dihapus otomatis 3 hari setelah aktivitas terakhir.'
            : 'Chat dihapus otomatis dalam ${remaining(chat.deleteAt!)} '
                'jika tidak ada aktivitas.';
      case MarketChatStatus.agreed:
      case MarketChatStatus.onTheWay:
      case MarketChatStatus.arrived:
        return 'Chat transaksi dihapus otomatis 7 hari setelah barang terjual.';
      case MarketChatStatus.sold:
        final closeAt = chat.soldAt?.add(const Duration(days: 3));
        return 'Chat masih bisa dipakai '
            '${closeAt == null ? '3 hari' : remaining(closeAt)} lagi, lalu '
            'ditutup dan dihapus pada hari ke-7.';
      case MarketChatStatus.cancelled:
        return 'Transaksi dibatalkan. Chat dihapus dalam '
            '${chat.deleteAt == null ? '3 hari' : remaining(chat.deleteAt!)}.';
      case MarketChatStatus.closed:
        if (chat.soldAt != null) {
          return 'Chat sudah ditutup dan dihapus dalam '
              '${chat.deleteAt == null ? '4 hari' : remaining(chat.deleteAt!)}.';
        }
        return 'Produk sudah terjual. Chat hanya-baca dan dihapus dalam '
            '${chat.deleteAt == null ? '3 hari' : remaining(chat.deleteAt!)}.';
    }
  }

  // --------------------------------------------------------------- tawaran

  DateTime _tomorrowTen() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day + 1, 10);
  }

  Future<void> _newOffer(MarketChat chat, AppUser peer, bool iAmSeller) async {
    final product = ref.read(productByIdProvider(chat.productId)).value;
    final base = (product?.price ?? 10000);
    final name = firstName(peer);
    final draft = await showEditOfferSheet(
      context,
      title: 'Ajukan kesepakatan',
      subtitle: '$name harus menyetujui harga ini.',
      withMeetup: false,
      baseLabel: 'Harga produk ${chatRp(base)}',
      basePrice: base,
      step: iAmSeller ? 5000 : -5000,
      initialMeetAt: _tomorrowTen(),
      initialPlace: product?.meetingPoint ?? kMeetingPoints.first,
      warning:
          'Kesepakatan resmi setelah $name menyetujui harga.',
    );
    if (draft == null || !mounted) return;
    await guarded(
      context,
      () => _repo.sendOffer(widget.chatId, draft.price),
    );
  }

  Future<void> _counter(
    MarketChat chat,
    Offer offer,
    AppUser peer,
    bool iAmSeller,
  ) async {
    final product = ref.read(productByIdProvider(chat.productId)).value;
    final name = firstName(peer);
    final draft = await showEditOfferSheet(
      context,
      title: 'Ubah kesepakatan',
      subtitle: '$name harus menyetujui harga ini.',
      withMeetup: false,
      baseLabel: 'Tawaran terakhir $name ${chatRp(offer.price)}',
      basePrice: offer.price,
      step: iAmSeller ? 5000 : -5000,
      initialMeetAt: offer.meetAt ?? _tomorrowTen(),
      initialPlace: offer.place ?? product?.meetingPoint ?? kMeetingPoints.first,
      warning:
          'Tawaran barumu menggantikan tawaran $name.\nKesepakatan resmi setelah $name menyetujui harga.',
    );
    if (draft == null || !mounted) return;
    await guarded(
      context,
      () => _repo.respondOffer(
        widget.chatId,
        offer.id,
        OfferAction.counter,
        counterPrice: draft.price,
      ),
    );
  }

  Future<void> _accept(Offer offer) async {
    await guarded(
      context,
      () => _repo.respondOffer(widget.chatId, offer.id, OfferAction.accept),
    );
  }

  Future<void> _reject(Offer offer, AppUser peer) async {
    final reason = await showRejectSheet(context, peerName: firstName(peer));
    if (reason == null || !mounted) return;
    await guarded(
      context,
      () => _repo.respondOffer(
        widget.chatId,
        offer.id,
        OfferAction.reject,
        reason: reason,
      ),
    );
  }

  /// Pintasan "Sepakat" di chat cepat: tawaran dengan harga barang.
  Future<void> _dealAtListPrice(int price) async {
    await guarded(context, () => _repo.sendOffer(widget.chatId, price));
  }

  // -------------------------------------------------------------- progres

  Future<void> _reschedule(MarketChat chat) async {
    final product = ref.read(productByIdProvider(chat.productId)).value;
    final draft = await showScheduleSheet(
      context,
      meetAt: chat.meetAt,
      place: chat.place ?? product?.meetingPoint,
    );
    if (draft == null || !mounted) return;
    await guarded(
      context,
      () => _repo.updateSchedule(
        widget.chatId,
        meetAt: draft.meetAt,
        place: draft.place,
      ),
    );
  }

  Future<void> _depart(MarketChat chat) async {
    if (!chat.canDepart) {
      showSnack(
        context,
        'Tombol Berangkat aktif ${slotLabel(chat.departOpensAt!)}',
      );
      return;
    }
    await guarded(
      context,
      () => _repo.setProgress(widget.chatId, ChatProgress.departed),
    );
  }

  Future<void> _arrive() async {
    final ok = await confirmDialog(
      context,
      title: 'Sudah sampai di titik temu?',
      message: 'Lawan bicara akan diberi tahu bahwa kamu sudah sampai.',
      confirmLabel: 'Ya, sudah sampai',
    );
    if (!ok || !mounted) return;
    await guarded(
      context,
      () => _repo.setProgress(widget.chatId, ChatProgress.arrived),
    );
  }

  Future<void> _noShow() async {
    final ok = await confirmDialog(
      context,
      title: 'Tandai dia tidak datang?',
      message: 'Transaksi akan dibatalkan.',
      confirmLabel: 'Tandai',
      destructive: true,
    );
    if (!ok || !mounted) return;
    await guarded(
      context,
      () => _repo.cancel(widget.chatId, 'Lawan bicara tidak datang'),
    );
  }

  Future<void> _markSold() async {
    final ok = await confirmDialog(
      context,
      title: 'Tandai terjual?',
      message: 'Lakukan setelah serah terima barang dan pembayaran selesai. '
          'Chat pembeli lain pada produk ini akan ditutup.',
      confirmLabel: 'Tandai terjual',
    );
    if (!ok || !mounted) return;
    await guarded(context, () => _repo.markSold(widget.chatId));
  }

  Future<void> _cancel() async {
    final reason = await pickReasonDialog(
      context,
      title: 'Batalkan transaksi?',
      reasons: const [
        'Tidak jadi membeli / menjual',
        'Harga tidak cocok',
        'Lawan bicara tidak responsif',
        'Barang tidak sesuai',
        'Lainnya',
      ],
    );
    if (reason == null || !mounted) return;
    await guarded(context, () => _repo.cancel(widget.chatId, reason));
  }

  Future<void> _report(MarketChat chat, AppUser me) async {
    final peer = userById(chat.otherId(me.id));
    final sent = await showReportSheet(
      context,
      target: ReportTarget.user,
      targetId: peer.username,
    );
    if (sent && mounted) showReportSentSnack(context);
  }

  /// Moderator/admin: takedown barang yang dibahas atau sanksi lawan bicara.
  Future<void> _moderate(MarketChat chat, AppUser me) async {
    final peer = userById(chat.otherId(me.id));
    final product = ref.read(productByIdProvider(chat.productId)).value;
    final sellerName = userById(chat.sellerId).username;
    if (product != null && chat.sellerId != me.id) {
      await showContentModerationTools(
        context,
        ref,
        target: ReportTarget.product,
        targetId: product.id,
        authorUsername: sellerName,
        contentLabel: 'barang',
      );
    } else {
      await showUserModerationTools(context, ref, username: peer.username);
    }
  }

  Future<void> _rate() async {
    final result = await showRatingSheet(context);
    if (result == null || !mounted) return;
    final done = await guarded(context, () async {
      await _repo.rate(widget.chatId, result.stars, result.comment);
      return true;
    });
    if (done == true && mounted) {
      showSnack(context, 'Terima kasih atas penilaianmu!');
    }
  }

  void _attach(MarketChat chat, AppUser peer, bool iAmSeller) {
    Future<void> send(
      MessageType type, {
      String? body,
      Map<String, Object?>? meta,
    }) =>
        _send(type, body: body, meta: meta);
    final canOffer =
        chat.status == MarketChatStatus.negotiating && chat.pendingOffer == null;
    final me = ref.read(currentUserProvider);
    final canSchedule = (chat.status == MarketChatStatus.negotiating ||
            chat.status == MarketChatStatus.agreed ||
            chat.status == MarketChatStatus.onTheWay) &&
        !chat.departed.containsKey(me.id);
    showAttachSheet(
      context,
      actions: buildShareActions(
        context,
        send,
        leading: [
          if (canOffer)
            ComposerAction(
              label: 'Tawar',
              icon: FeatureIcons.tag,
              onTap: () => _newOffer(chat, peer, iAmSeller),
            ),
          if (canSchedule)
            ComposerAction(
              label: 'Jadwalkan',
              icon: FeatureIcons.calendarDays,
              onTap: () => _reschedule(chat),
            ),
        ],
      ),
      onCamera: () => sharePhoto(context, send, camera: true),
    );
  }

  // ------------------------------------------------------------------ build

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(currentUserProvider);
    final async = ref.watch(marketChatProvider(widget.chatId));

    ref.listen(marketChatProvider(widget.chatId), (prev, next) {
      final c = next.value;
      if (c != null && c.unread > 0) _repo.markRead(widget.chatId);
    });

    return ChatScaffold(
      body: SafeArea(
        bottom: false,
        child: async.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ErrorState(
            onRetry: () =>
                ref.invalidate(marketChatProvider(widget.chatId)),
          ),
          data: (chat) {
            if (chat == null) {
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: ChatCircleButton(
                        icon: FeatureIcons.chevronLeft,
                        iconSize: 30,
                        onTap: context.pop,
                      ),
                    ),
                  ),
                  const Expanded(
                    child: EmptyState(
                      icon: FeatureIcons.chat,
                      title: 'Chat tidak tersedia',
                    ),
                  ),
                ],
              );
            }
            if (chat.unread > 0) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) _repo.markRead(widget.chatId);
              });
            }
            return _room(chat, me);
          },
        ),
      ),
    );
  }

  Widget _menu(MarketChat chat, AppUser me) {
    final iAmSeller = chat.sellerId == me.id;

    void onSelected(String v) {
      switch (v) {
        case 'info':
          final c = ref.read(marketChatProvider(widget.chatId)).value;
          if (c != null) showSnack(context, _retentionText(c));
        case 'arrive':
          _arrive();
        case 'sold':
          _markSold();
        case 'cancel':
          _cancel();
        case 'rate':
          _rate();
        case 'report':
          _report(chat, me);
        case 'profile':
          openAuthorProfile(
            context,
            userById(chat.otherId(me.id)).username,
          );
        case 'mod':
          _moderate(chat, me);
        case 'modUser':
          showUserModerationTools(
            context,
            ref,
            username: userById(chat.otherId(me.id)).username,
          );
      }
    }

    return Builder(
      builder: (btnContext) => ChatCircleButton(
        icon: FeatureIcons.moreVert,
        onTap: () async {
          final v = await showWtsMenu<String>(
            btnContext,
            items: [
              const WtsMenuItem(
                value: 'info',
                icon: Icons.info_outline_rounded,
                label: 'Info chat',
              ),
              if (chat.isActiveDeal &&
                  chat.canDepart &&
                  !chat.arrived.containsKey(me.id))
                const WtsMenuItem(
                  value: 'arrive',
                  icon: Icons.place_outlined,
                  label: 'Saya sudah sampai',
                ),
              if (iAmSeller && chat.isActiveDeal)
                const WtsMenuItem(
                  value: 'sold',
                  icon: Icons.check_circle_outline_rounded,
                  label: 'Tandai terjual',
                ),
              if (chat.status == MarketChatStatus.negotiating ||
                  chat.isActiveDeal)
                const WtsMenuItem(
                  value: 'cancel',
                  icon: Icons.cancel_outlined,
                  label: 'Batalkan transaksi',
                  tone: WtsMenuTone.danger,
                ),
              if ((chat.status == MarketChatStatus.sold ||
                      (chat.status == MarketChatStatus.closed &&
                          chat.soldAt != null)) &&
                  !chat.ratedByMe)
                const WtsMenuItem(
                  value: 'rate',
                  icon: Icons.star_outline_rounded,
                  label: 'Beri penilaian',
                ),
              const WtsMenuItem(
                value: 'profile',
                icon: Icons.person_outline_rounded,
                label: 'Lihat profil',
              ),
              const WtsMenuItem(
                value: 'report',
                icon: Icons.flag_outlined,
                label: 'Laporkan',
                tone: WtsMenuTone.danger,
              ),
              // Khusus moderator/admin.
              if (ref.read(isModeratorProvider) &&
                  !userById(chat.otherId(me.id)).isStaff) ...[
                if (chat.sellerId != me.id)
                  const WtsMenuItem(
                    value: 'mod',
                    icon: Icons.shield_outlined,
                    label: 'Moderasi barang',
                    tone: WtsMenuTone.danger,
                  ),
                const WtsMenuItem(
                  value: 'modUser',
                  icon: Icons.volume_off_outlined,
                  label: 'Bisukan / blokir lawan bicara',
                  tone: WtsMenuTone.danger,
                ),
              ],
            ],
          );
          if (v != null && mounted) onSelected(v);
        },
      ),
    );
  }

  /// Kartu aksi tahap aktif; tampil di alur chat dan bisa diperkecil.
  Widget? _dock(
    MarketChat chat,
    AppUser me,
    AppUser peer,
    String place,
    bool iAmSeller,
    Product? product,
  ) {
    final peerName = firstName(peer);
    final iDeparted = chat.departed.containsKey(me.id);
    final cards = <Widget>[];
    switch (chat.status) {
      case MarketChatStatus.negotiating:
      case MarketChatStatus.cancelled:
        return null;
      case MarketChatStatus.closed:
        if (chat.soldAt == null) return null;
        cards.add(_doneCard(chat, me, peer, product));
      case MarketChatStatus.sold:
        cards.add(_doneCard(chat, me, peer, product));
      case MarketChatStatus.agreed:
      case MarketChatStatus.onTheWay:
        if (!iDeparted) {
          final at = chat.meetAt;
          cards.add(
            at != null
                ? ScheduleCard(
                    meetAt: at,
                    place: place,
                    departEnabled: chat.canDepart,
                    departOpensAt: chat.departOpensAt!,
                    departed: false,
                    onChange: () => _reschedule(chat),
                    onDepart: () => _depart(chat),
                  )
                : DepartCard(
                    place: place,
                    onSchedule: () => _reschedule(chat),
                    onDepart: () => _depart(chat),
                  ),
          );
        }
        cards.addAll(_trackingCards(chat, me, peerName, place, canTap: true));
      case MarketChatStatus.arrived:
        final iArrived = chat.arrived.containsKey(me.id);
        if (chat.bothArrived) {
          cards.add(
            StatusActionCard(
              icon: FeatureIcons.handshake,
              title: 'Kalian sudah bertemu',
              message: iAmSeller
                  ? 'Konfirmasi setelah pembayaran kamu terima.'
                  : 'Menunggu $peerName mengonfirmasi pembayaran.',
              primaryLabel: iAmSeller ? 'Pembayaran diterima' : null,
              onPrimary: iAmSeller ? _markSold : null,
            ),
          );
        } else if (iArrived) {
          cards.add(
            ArrivalWaitCard(
              peerName: peerName,
              arrivedAt: chat.arrived[me.id]!,
              onRemind: () => _send(
                MessageType.text,
                body: 'Aku sudah sampai di titik temu, kamu di mana?',
              ),
              onNoShow: _noShow,
              onCancel: _cancel,
            ),
          );
        } else {
          cards.add(
            StatusActionCard(
              icon: FeatureIcons.pin,
              title: '$peerName sudah di titik temu',
              message: 'Temui dia di $place.',
              primaryLabel: 'Saya sudah sampai',
              onPrimary: _arrive,
            ),
          );
        }
    }
    if (cards.isEmpty) return null;
    return Column(mainAxisSize: MainAxisSize.min, children: cards);
  }

  Widget _doneCard(
    MarketChat chat,
    AppUser me,
    AppUser peer,
    Product? product,
  ) =>
      DoneCard(
        chat: chat,
        meId: me.id,
        peer: peer,
        productTitle: product?.title,
        onProblem: () => _report(chat, me),
      );

  List<Widget> _trackingCards(
    MarketChat chat,
    AppUser me,
    String peerName,
    String place, {
    required bool canTap,
  }) =>
      [
        for (final e in chat.departed.entries)
          TrackingCard(
            actorName: e.key == me.id ? 'Kamu' : peerName,
            place: place,
            departedAt: e.value,
            onTap: canTap &&
                    e.key == me.id &&
                    chat.isActiveDeal &&
                    !chat.arrived.containsKey(me.id)
                ? _arrive
                : null,
          ),
      ];

  /// Maskot diketuk: tahap aktif = buka/tutup kartu, tahap selesai = overlay.
  void _onStageTap(
    MarketChat chat,
    AppUser me,
    AppUser peer,
    String place,
    Product? product,
    int stage, {
    required bool hasDock,
  }) {
    final st = DealStage.of(chat);
    if (stage == st.shown && hasDock) {
      setState(() => _cardOpen = !_cardOpen);
      return;
    }
    if (st.fractions[stage] <= 0) return;
    final peerName = firstName(peer);
    final Widget? content;
    switch (stage) {
      case 0:
        final pending = chat.pendingOffer;
        final price = chat.agreedPrice ??
            pending?.price ??
            chat.offers.lastOrNull?.price;
        content = price == null
            ? null
            : DealSummaryCard(
                price: price,
                meetAt: chat.meetAt ?? pending?.meetAt,
                place: place,
                pending: chat.agreedPrice == null,
              );
      case 1:
        final cards = _trackingCards(chat, me, peerName, place, canTap: false);
        content = cards.isEmpty ? null : Column(children: cards);
      case 2:
        content = Column(
          children: [
            for (final e in chat.arrived.entries)
              StatusActionCard(
                icon: FeatureIcons.pin,
                title: '${e.key == me.id ? 'Kamu' : peerName} sudah sampai',
                message: '$place · ${slotLabel(e.value)}',
              ),
          ],
        );
      default:
        content = _doneCard(chat, me, peer, product);
    }
    if (content == null) return;
    showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: SingleChildScrollView(child: content),
      ),
    );
  }

  Widget _room(MarketChat chat, AppUser me) {
    final peer = userById(chat.otherId(me.id));
    final iAmSeller = chat.sellerId == me.id;
    final product = ref.watch(productByIdProvider(chat.productId)).value;
    final pending = chat.pendingOffer;
    final peerName = firstName(peer);
    final place = chat.place ?? product?.meetingPoint ?? 'titik temu';

    Widget item(ChatMessage m) {
      final kind = m.meta['kind'];

      if (m.type == MessageType.offer) {
        final id = m.meta['offerId'];
        final offer = chat.offers.where((o) => o.id == id).firstOrNull;
        if (offer == null) return const SizedBox.shrink();
        final isCurrent = pending != null &&
            pending.id == offer.id &&
            chat.status == MarketChatStatus.negotiating;
        if (!isCurrent) {
          return OfferHistoryCard(
            offer: offer,
            meId: me.id,
            peer: peer,
            me: me,
            createdAt: m.createdAt,
          );
        }
        return OfferFullCard(
          offer: offer,
          meId: me.id,
          peer: peer,
          me: me,
          listPrice: product?.price,
          createdAt: m.createdAt,
          onEdit: () => _counter(chat, offer, peer, iAmSeller),
          onAccept: () => _accept(offer),
          onReject: () => _reject(offer, peer),
        );
      }

      if (m.isSystem &&
          const {'agreed', 'departed', 'arrived', 'sold'}.contains(kind)) {
        return SystemChip(message: m, meId: me.id);
      }

      return MessageBubble(
        message: m,
        meId: me.id,
        market: true,
        onLongPress: () => _onLongPress(m, me.id),
      );
    }

    final stageKey =
        '${chat.status}-${chat.departed.length}-${chat.arrived.length}';
    if (_stageKey != stageKey) {
      _stageKey = stageKey;
      _cardOpen = true; // tahap baru: kartunya terbuka lagi
    }
    final dock = _dock(chat, me, peer, place, iAmSeller, product);
    final st = DealStage.of(chat);
    final dockCard = dock == null
        ? null
        : AppWindowCard(
            key: _dockKey,
            open: _cardOpen,
            iconKey: _mascotKey,
            icon: StageMascot(
              stage: st.shown,
              fraction: st.current > 3 ? 1 : st.fractions[st.shown],
              size: 70,
            ),
            onMinimize: () => setState(() => _cardOpen = false),
            child: dock,
          );

    // Kartu aksi duduk di alur chat seperti bubble: tepat setelah pesan sistem
    // tahap terakhir, sehingga pesan baru muncul di bawahnya.
    final anchorId = chat.messages
        .where((m) =>
            m.isSystem &&
            const {'agreed', 'departed', 'arrived', 'sold'}
                .contains(m.meta['kind']))
        .lastOrNull
        ?.id;

    final items = <Widget>[
      const SizedBox(height: 4),
      ...buildChatItems(
        chat.messages,
        (m) => dockCard != null && m.id == anchorId
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [item(m), dockCard],
              )
            : item(m),
      ),
      if (dockCard != null && anchorId == null) dockCard,
    ];

    final Widget bottom;
    switch (chat.status) {
      case MarketChatStatus.cancelled:
        bottom = LockedPanel(
          text: 'Transaksi dibatalkan. Tidak bisa kirim pesan baru. '
              '${_retentionText(chat)}',
        );
      case MarketChatStatus.closed:
        bottom = LockedPanel(
          text: 'Obrolan dikunci. ${_retentionText(chat)}',
        );
      case MarketChatStatus.negotiating:
      case MarketChatStatus.agreed:
      case MarketChatStatus.onTheWay:
      case MarketChatStatus.arrived:
      case MarketChatStatus.sold:
        final spot = (product?.meetingPoint ?? 'kampus').toLowerCase();
        final negotiating = chat.status == MarketChatStatus.negotiating;
        // Sama dengan aturan send_offer: tidak ada tawaran menunggu, barang
        // masih tersedia, dan barang gratis hanya bisa diminta pembeli.
        final dealProduct = product != null &&
                negotiating &&
                pending == null &&
                product.status == ProductStatus.available &&
                !product.hidden &&
                !(product.isFree && iAmSeller)
            ? product
            : null;
        bottom = MarketInputPanel(
          defaults: chat.status == MarketChatStatus.sold
              ? const [
                  'Terima kasih kak',
                  'Barangnya sesuai ya',
                  'Sama-sama kak',
                ]
              : negotiating
              ? [
                  'Boleh COD di $spot?',
                  'Harga masih bisa nego?',
                  'Sudah sampai lokasi',
                  'Terima kasih kak',
                ]
              : const [
                  'Saya sampai 5 menit lagi',
                  'Saya sudah sampai',
                  'Saya sedang jalan',
                  'Terima kasih kak',
                ],
          onSend: _sendText,
          dealLabel: dealProduct == null
              ? null
              : 'Sepakat · ${dealProduct.isFree ? 'Gratis' : chatRp(dealProduct.price)}',
          onDeal: dealProduct == null
              ? null
              : () => _dealAtListPrice(dealProduct.price),
          onAttach: () => _attach(chat, peer, iAmSeller),
          reply: _reply,
          onCloseReply: () => setState(() => _reply = null),
        );
    }

    return Column(
      children: [
        ChatRoomHeader(
          user: peer,
          subtitle: peer.online ? 'Sedang aktif' : '@${peer.username}',
          subtitleColor: peer.online ? ChatColors.activeGreen : ChatColors.muted,
          onBack: context.pop,
          menu: _menu(chat, me),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
          child: DealHeader(
            mascotKey: _mascotKey,
            product: product,
            chat: chat,
            expanded: _expanded,
            onToggle: () => setState(() => _expanded = !_expanded),
            onProduct: () => context.push('/market/product/${chat.productId}'),
            onStageTap: (i) => _onStageTap(chat, me, peer, place, product, i,
                hasDock: dock != null),
          ),
        ),
        Expanded(
          child: ChatListView(
            buildAll: true,
            changeToken: Object.hash(
              chat.messages.length,
              chat.status,
              chat.offers.length,
              chat.arrived.length,
            ),
            children: items,
          ),
        ),
        bottom,
      ],
    );
  }
}