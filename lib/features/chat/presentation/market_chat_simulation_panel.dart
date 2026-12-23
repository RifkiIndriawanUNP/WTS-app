import 'package:flutter/material.dart';
import 'package:wts/features/chat/data/fake_market_chat_repository.dart';
import 'package:wts/features/chat/domain/market_chat.dart';

/// Panel khusus demo untuk menjalankan tahapan transaksi dari menu titik tiga.
/// Tidak mengubah alur transaksi normal dan hanya dipanggil saat repository
/// yang aktif adalah FakeMarketChatRepository.
Future<void> showMarketChatSimulationLab(
  BuildContext context, {
  required MarketChat chat,
  required String meId,
  required Future<void> Function(PeerAction action) onRun,
}) {
  final peerId = chat.otherId(meId);
  final pending = chat.pendingOffer;
  final canAgree = chat.status == MarketChatStatus.negotiating &&
      pending != null &&
      pending.fromUser == meId;
  final canDepart = (chat.status == MarketChatStatus.agreed ||
          chat.status == MarketChatStatus.onTheWay) &&
      !chat.departed.containsKey(peerId);
  final canArrive = chat.isActiveDeal &&
      chat.departed.containsKey(peerId) &&
      !chat.arrived.containsKey(peerId);
  final canReceive = chat.status == MarketChatStatus.arrived &&
      chat.bothArrived;

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: Theme.of(sheetContext)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: .22),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                const Icon(Icons.science_outlined, color: Color(0xFFD28A32)),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'Lab Simulasi',
                    style: Theme.of(sheetContext).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              'Jalankan tahapan transaksi untuk menguji alur COD. '
              'Simulasi ini hanya tersedia pada mode demo.',
              style: Theme.of(sheetContext).textTheme.bodySmall,
            ),
            const SizedBox(height: 18),
            _SimulationStep(
              number: '1',
              title: 'Disepakati',
              subtitle: canAgree
                  ? 'Tawaran kamu akan disetujui oleh lawan bicara.'
                  : chat.status.index >= MarketChatStatus.agreed.index
                      ? 'Tahap kesepakatan sudah dilewati.'
                      : 'Buat dan kirim tawaran terlebih dahulu dari chat.',
              active: chat.status != MarketChatStatus.negotiating,
              enabled: canAgree,
              onTap: () {
                Navigator.of(sheetContext).pop();
                onRun(PeerAction.acceptOffer);
              },
            ),
            _SimulationStep(
              number: '2',
              title: 'Berangkat',
              subtitle: chat.departed.containsKey(peerId)
                  ? 'Lawan bicara sudah berangkat.'
                  : 'Simulasikan lawan bicara mulai berangkat.',
              active: chat.departed.isNotEmpty,
              enabled: canDepart,
              onTap: () {
                Navigator.of(sheetContext).pop();
                onRun(PeerAction.depart);
              },
            ),
            _SimulationStep(
              number: '3',
              title: 'Sampai',
              subtitle: chat.arrived.containsKey(peerId)
                  ? 'Lawan bicara sudah sampai.'
                  : 'Simulasikan lawan bicara tiba di lokasi COD.',
              active: chat.arrived.isNotEmpty,
              enabled: canArrive,
              onTap: () {
                Navigator.of(sheetContext).pop();
                onRun(PeerAction.arrive);
              },
            ),
            _SimulationStep(
              number: '4',
              title: 'Diterima',
              subtitle: chat.status == MarketChatStatus.sold
                  ? 'Transaksi sudah selesai.'
                  : chat.sellerId == meId
                      ? 'Konfirmasi pembayaran sebagai penjual.'
                      : 'Simulasikan penjual mengonfirmasi pembayaran.',
              active: chat.status == MarketChatStatus.sold,
              enabled: canReceive,
              onTap: () {
                Navigator.of(sheetContext).pop();
                onRun(PeerAction.markSold);
              },
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () => Navigator.of(sheetContext).pop(),
                child: const Text('Tutup'),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _SimulationStep extends StatelessWidget {
  const _SimulationStep({
    required this.number,
    required this.title,
    required this.subtitle,
    required this.active,
    required this.enabled,
    required this.onTap,
  });

  final String number;
  final String title;
  final String subtitle;
  final bool active;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final accent = active ? const Color(0xFF269B72) : const Color(0xFFD28A32);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: colors.surfaceContainerHighest.withValues(alpha: .45),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: active
                        ? accent.withValues(alpha: .14)
                        : colors.surface,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: active ? accent : colors.outlineVariant,
                    ),
                  ),
                  child: active
                      ? Icon(Icons.check_rounded, color: accent, size: 20)
                      : Text(
                          number,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: colors.onSurface,
                          ),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  active ? Icons.check_circle : Icons.play_circle_outline,
                  color: active
                      ? accent
                      : enabled
                          ? colors.primary
                          : colors.onSurface.withValues(alpha: .25),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
