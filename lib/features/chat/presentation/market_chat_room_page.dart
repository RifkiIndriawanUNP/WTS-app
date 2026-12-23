import 'package:wts/shared/widgets/wts_back_button.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:wts/core/utils/format.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wts/core/session/session.dart';
import 'package:wts/core/utils/guard.dart';
import 'package:wts/features/chat/domain/chat_models.dart';
import 'package:wts/features/chat/domain/market_chat.dart';
import 'package:wts/features/chat/data/fake_market_chat_repository.dart';
import 'package:wts/features/chat/domain/market_chat_repository.dart';
import 'package:wts/features/chat/presentation/chat_ui.dart';
import 'package:wts/features/chat/presentation/market_chat_providers.dart';
import 'package:wts/features/chat/presentation/market_chat_sheets.dart';
import 'package:wts/features/chat/presentation/market_chat_simulation_panel.dart';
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
import 'package:wts/core/l10n/tr_text.dart';

class MarketChatRoomPage extends ConsumerStatefulWidget {
  const MarketChatRoomPage({super.key, required this.chatId});

  final String chatId;

  @override
  ConsumerState<MarketChatRoomPage> createState() =>
      _MarketChatRoomPageState();
}

class _MarketChatRoomPageState extends ConsumerState<MarketChatRoomPage> {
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
        return 'Chat dihapus otomatis dalam '
            '${chat.deleteAt == null ? '7 hari' : remaining(chat.deleteAt!)}.';
      case MarketChatStatus.cancelled:
        return 'Transaksi dibatalkan. Chat dihapus dalam '
            '${chat.deleteAt == null ? '3 hari' : remaining(chat.deleteAt!)}.';
      case MarketChatStatus.closed:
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
      subtitle: '$name harus menyetujui harga, waktu, dan tempat sekaligus.',
      baseLabel: 'Harga produk ${chatRp(base)}',
      basePrice: base,
      step: iAmSeller ? 5000 : -5000,
      initialMeetAt: _tomorrowTen(),
      initialPlace: product?.meetingPoint ?? kMeetingPoints.first,
      warning:
          'Kesepakatan resmi setelah $name menyetujui harga, waktu, dan tempat.',
    );
    if (draft == null || !mounted) return;
    await guarded(
      context,
      () => _repo.sendOffer(
        widget.chatId,
        draft.price,
        meetAt: draft.meetAt,
        place: draft.place,
      ),
    );
  }

  Future<void> _counter(
    MarketChat chat,
    Offer offer,
    AppUser peer,
    bool iAmSeller,
  ) async {
    if (offer.priceOnly) {
      final price = await askOfferPrice(
        context,
        title: 'Tawar balik',
        hint: 'Tawaran terakhir ${chatRp(offer.price)}',
      );
      if (price == null || !mounted) return;
      await guarded(
        context,
        () => _repo.respondOffer(
          widget.chatId,
          offer.id,
          OfferAction.counter,
          counterPrice: price,
        ),
      );
      return;
    }
    final product = ref.read(productByIdProvider(chat.productId)).value;
    final name = firstName(peer);
    final draft = await showEditOfferSheet(
      context,
      title: 'Ubah kesepakatan',
      subtitle: '$name harus menyetujui harga, waktu, dan tempat sekaligus.',
      baseLabel: 'Tawaran terakhir $name ${chatRp(offer.price)}',
      basePrice: offer.price,
      step: iAmSeller ? 5000 : -5000,
      initialMeetAt: offer.meetAt ?? _tomorrowTen(),
      initialPlace: offer.place ?? product?.meetingPoint ?? kMeetingPoints.first,
      warning:
          'Tawaran barumu menggantikan tawaran $name.\nKesepakatan resmi setelah $name menyetujui ketiganya.',
    );
    if (draft == null || !mounted) return;
    await guarded(
      context,
      () => _repo.respondOffer(
        widget.chatId,
        offer.id,
        OfferAction.counter,
        counterPrice: draft.price,
        meetAt: draft.meetAt,
        place: draft.place,
      ),
    );
  }

  Future<void> _cancelOffer(Offer offer) async {
    await guarded(
      context,
      () => _repo.cancelOffer(widget.chatId, offer.id),
    );
  }

  Future<void> _accept(Offer offer) async {
    await guarded(
      context,
      () => _repo.respondOffer(widget.chatId, offer.id, OfferAction.accept),
    );
  }

  Future<void> _reject(Offer offer, AppUser peer) async {
    final reason = await showRejectSheet(
      context,
      peerName: firstName(peer),
      isOffer: offer.priceOnly,
    );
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

  // -------------------------------------------------------------- progres

  Future<void> _reschedule(MarketChat chat) async {
    final current = chat.meetAt ?? _tomorrowTen();
    final time = await pickMeetTime(context, current);
    if (time == null || !mounted) return;
    final place = await showPlaceSheet(context, current: chat.place);
    if (place == null || !mounted) return;
    await guarded(
      context,
      () => _repo.updateSchedule(widget.chatId, meetAt: time, place: place),
    );
  }

  Future<void> _depart(MarketChat chat) async {
    final at = chat.meetAt;
    if (at != null) {
      final opens = at.subtract(const Duration(hours: 1));
      if (DateTime.now().isBefore(opens)) {
        showSnack(context, 'Tombol Berangkat aktif ${slotLabel(opens)}');
        return;
      }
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
    final price = ref.read(marketChatProvider(widget.chatId)).value?.agreedPrice;
    final ok = await confirmDialog(
      context,
      title: 'Tandai terjual?',
      message: '${price == null ? 'Pembayaran' : 'Pembayaran ${chatRp(price)}'} '
          'sudah kamu terima. Produk berubah menjadi Terjual dan chat '
          'pembeli lain otomatis ditutup.',
      confirmLabel: 'Ya, terjual',
      cancelLabel: 'Belum',
    );
    if (!ok || !mounted) return;
    await guarded(context, () => _repo.markSold(widget.chatId));
  }

  Future<void> _cancel() async {
    final reason = await showCancelDealSheet(context);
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

  void _shareLocation(MarketChat chat) {
    Future<void> send(
      MessageType type, {
      String? body,
      Map<String, Object?>? meta,
    }) =>
        _send(type, body: body, meta: meta);
    final actions = buildShareActions(context, send);
    for (final a in actions) {
      if (a.label == 'Lokasi') {
        a.onTap();
        return;
      }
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
                      child: WtsBackButton(onTap: context.pop),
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

  Future<void> _openSimulationLab(MarketChat chat, AppUser me) async {
    final repository = _repo;
    if (repository is! FakeMarketChatRepository) return;

    await showMarketChatSimulationLab(
      context,
      chat: chat,
      meId: me.id,
      onRun: (action) async {
        // Jika saya penjual, penyelesaian tetap memakai konfirmasi normal
        // yang sudah ada. Jika lawan bicara penjual, simulasi bertindak sebagai
        // penjual melalui Fake Repository.
        if (action == PeerAction.markSold && chat.sellerId == me.id) {
          await _markSold();
          return;
        }
        await guarded(
          context,
          () => repository.simulatePeer(widget.chatId, action),
        );
      },
    );
  }

  Widget _menu(MarketChat chat, AppUser me) {
    final iAmSeller = chat.sellerId == me.id;

    void onSelected(String v) {
      switch (v) {
        case 'info':
          final c = ref.read(marketChatProvider(widget.chatId)).value;
          if (c != null) showSnack(context, _retentionText(c));
        case 'simulation':
          _openSimulationLab(chat, me);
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
              if (_repo is FakeMarketChatRepository)
                const WtsMenuItem(
                  value: 'simulation',
                  icon: Icons.science_outlined,
                  label: 'Lab Simulasi',
                ),
              if (chat.isActiveDeal && !chat.arrived.containsKey(me.id))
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
              if (chat.status == MarketChatStatus.sold && !chat.ratedByMe)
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

  Widget _room(MarketChat chat, AppUser me) {
    final peer = userById(chat.otherId(me.id));
    final iAmSeller = chat.sellerId == me.id;
    final product = ref.watch(productByIdProvider(chat.productId)).value;
    final pending = chat.pendingOffer;
    final peerName = firstName(peer);
    final place = chat.place ?? product?.meetingPoint ?? 'titik temu';

    final showStepper = chat.status != MarketChatStatus.cancelled &&
        chat.status != MarketChatStatus.closed;

    // Pesan "sampai" terakhir -> tempat kartu serah terima ditampilkan.
    String? lastArrivedMsgId;
    for (final m in chat.messages) {
      if (m.meta['kind'] == 'arrived') lastArrivedMsgId = m.id;
    }

    Widget item(ChatMessage m) {
      final kind = m.meta['kind'];
      final actor = m.meta['actor'] as String?;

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
          onCancel: () => _cancelOffer(offer),
        );
      }

      if (m.isSystem) {
        switch (kind) {
          case 'agreed':
            final at = chat.meetAt;
            final live = chat.status == MarketChatStatus.agreed ||
                chat.status == MarketChatStatus.onTheWay;
            return Column(
              children: [
                SystemChip(message: m, meId: me.id),
                if (at != null && live)
                  ScheduleCard(
                    meetAt: at,
                    place: place,
                    departEnabled: !DateTime.now()
                        .isBefore(at.subtract(const Duration(hours: 1))),
                    departed: chat.departed.containsKey(me.id),
                    price: chat.agreedPrice,
                    onChange: () => _reschedule(chat),
                    onDepart: () => _depart(chat),
                    onCancel: chat.status == MarketChatStatus.agreed
                        ? _cancel
                        : null,
                  ),
              ],
            );
          case 'departed':
            final mineDeparted = actor == me.id;
            final canArrive = mineDeparted &&
                chat.isActiveDeal &&
                !chat.arrived.containsKey(me.id);
            return Column(
              children: [
                SystemChip(message: m, meId: me.id),
                if (canArrive)
                  DepartedActionCard(
                    place: place,
                    meetAt: chat.meetAt,
                    onShareLocation: () => _shareLocation(chat),
                    onArrive: _arrive,
                  )
                else
                  TrackingCard(
                    actorName: mineDeparted ? 'Kamu' : peerName,
                    place: place,
                    departedAt:
                        (actor == null ? null : chat.departed[actor]) ??
                            m.createdAt,
                  ),
              ],
            );
          case 'arrived':
            final extra = <Widget>[];
            if (chat.status == MarketChatStatus.arrived) {
              if (actor == me.id && !chat.bothArrived) {
                extra.add(
                  ArrivalWaitCard(
                    peerName: peerName,
                    arrivedAt: chat.arrived[me.id] ?? m.createdAt,
                    onRemind: () => _send(
                      MessageType.text,
                      body: 'Aku sudah sampai di titik temu, kamu di mana?',
                    ),
                    onNoShow: _noShow,
                    onCancel: _cancel,
                  ),
                );
              } else if (actor != me.id && !chat.arrived.containsKey(me.id)) {
                extra.add(
                  StatusActionCard(
                    icon: FeatureIcons.pin,
                    title: '$peerName sudah di titik temu',
                    message: 'Temui dia di $place.',
                    primaryLabel: 'Saya sudah sampai',
                    onPrimary: _arrive,
                  ),
                );
              } else if (chat.bothArrived && m.id == lastArrivedMsgId) {
                extra.add(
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
              }
            }
            return Column(
              children: [SystemChip(message: m, meId: me.id), ...extra],
            );
          case 'sold':
            return Column(
              children: [
                SystemChip(message: m, meId: me.id),
                DoneCard(
                  chat: chat,
                  meId: me.id,
                  peer: peer,
                  productTitle: product?.title,
                  onProblem: () => _report(chat, me),
                  onReceived: _rate,
                ),
                const _AutoDeleteChip(),
              ],
            );
        }
      }

      return MessageBubble(
        message: m,
        meId: me.id,
        market: true,
        onLongPress: () => _onLongPress(m, me.id),
      );
    }

    final items = <Widget>[
      ChatProductCard(
        product: product,
        chat: chat,
        onTap: () => context.push('/market/product/${chat.productId}'),
      ),
      if (showStepper) ...[
        const SizedBox(height: 12),
        DealStepper(chat: chat, meId: me.id),
      ],
      const SizedBox(height: 4),
      ...buildChatItems(chat.messages, item),
      if (chat.status == MarketChatStatus.closed)
        ClosedChatCard(
          message: '${product?.isSold == true ? 'Produk terjual ke pembeli lain. ' : ''}'
              '${_retentionText(chat)}',
          onFindSimilar: () => context.push(
            '/market/search',
            extra: MarketFilter(category: product?.categoryLabel),
          ),
        ),
    ];

    final Widget bottom;
    switch (chat.status) {
      case MarketChatStatus.sold:
        bottom = LockedPanel(
          text: 'Obrolan dikunci. Tidak bisa kirim pesan baru, riwayat '
              'tersimpan 7 hari untuk laporan.',
        );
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
        final spot = (product?.meetingPoint ?? 'kampus').toLowerCase();
        final negotiating = chat.status == MarketChatStatus.negotiating;
        bottom = MarketInputPanel(
          defaults: negotiating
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
        Expanded(
          child: ChatListView(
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

/// Chip kecil di bawah kartu selesai.
class _AutoDeleteChip extends StatelessWidget {
  const _AutoDeleteChip();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFFEFF2FA),
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Text(
            'Chat dihapus otomatis 7 hari setelah terjual',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: ChatColors.text2,
            ),
          ),
        ),
      ),
    );
  }
}
