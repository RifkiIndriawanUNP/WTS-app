import 'package:wts/core/theme/dark_palette.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Text;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/supabase/failure.dart';
import '../../../moderation/presentation/providers/admin_message_providers.dart';
import 'settings_screen.dart' show kAppVersionLabel;
import '../../../../shared/widgets/app_ui.dart';
import 'package:wts/core/l10n/tr_text.dart';

/// Hubungi admin: pilih topik dan ceritakan masalah. Pesan disimpan di database
/// (tabel `admin_messages`) dan dibaca admin dari Pengaturan > Moderasi.
class ContactAdminScreen extends ConsumerStatefulWidget {
  const ContactAdminScreen({super.key});

  @override
  ConsumerState<ContactAdminScreen> createState() =>
      _ContactAdminScreenState();
}

class _ContactAdminScreenState extends ConsumerState<ContactAdminScreen> {
  static const _topics = [
    'Akun dan login',
    'Transaksi',
    'Bug aplikasi',
    'Saran',
    'Lainnya',
  ];
  static const _maxChars = 500;

  final TextEditingController _text = TextEditingController();
  int? _topic;
  bool _includeInfo = true;
  bool _sending = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  bool get _canSend =>
      !_sending && _topic != null && _text.text.trim().length >= 10;

  Future<void> _send() async {
    if (!_canSend) return;
    setState(() => _sending = true);
    final platform = kIsWeb ? 'web' : defaultTargetPlatform.name;
    try {
      await ref
          .read(adminMessageRepositoryProvider)
          .send(
            // Nilai topik harus sama dengan batasan tabel admin_messages.
            topic: _topics[_topic!],
            body: _text.text.trim(),
            deviceInfo: _includeInfo
                ? 'WTS $kAppVersionLabel · $platform'
                : null,
          );
    } on Failure catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      showSnack(context, e.message);
      return;
    }
    if (!mounted) return;
    showSnack(context, 'Pesan terkirim ke admin. Balasan dalam 1 hari kerja.');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    const border = Color(0xFFD5DBEA);
    return ProfileScaffold(
      title: 'Hubungi admin',
      backgroundColor: Colors.white.surfaceTone,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Color(0xFFF0F4FD).surfaceTone,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Color(0xFF0F766E).surfaceTone,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    'AD',
                    style: pjs(16, w: FontWeight.w800, color: Colors.white.textTone),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Admin WTS', style: pjs(17, w: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text(
                        'Balasan biasanya dalam 1 hari kerja. Senin sampai '
                        'Jumat, 08.00 sampai 17.00 WIB.',
                        style: pjs(13, color: PC.muted.textTone, height: 1.4),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text('Topik', style: pjs(14.5, w: FontWeight.w700)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var i = 0; i < _topics.length; i++)
                GestureDetector(
                  onTap: () => setState(() => _topic = i),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: (_topic == i ? PC.primary : Colors.white).surfaceTone,
                      borderRadius: BorderRadius.circular(100),
                      border: Border.all(
                        color: (_topic == i ? PC.primary.lineTone : border).lineTone,
                      ),
                    ),
                    child: Text(
                      _topics[i],
                      style: pjs(
                        14.5,
                        w: FontWeight.w600,
                        color: _topic == i ? Colors.white.textTone : PC.ink.textTone,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: Text('Ceritakan', style: pjs(14.5, w: FontWeight.w700)),
              ),
              Text(
                '${_text.text.characters.length}/$_maxChars',
                style: pjs(13, color: PC.muted.textTone),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _text,
            minLines: 6,
            maxLines: 8,
            maxLength: _maxChars,
            onChanged: (_) => setState(() {}),
            style: pjs(15),
            decoration: InputDecoration(
              hintText: 'Apa yang terjadi? Di halaman mana?',
              hintStyle: pjs(15, color: PC.muted.textTone),
              counterText: '',
              contentPadding: const EdgeInsets.all(16),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide(color: border.lineTone),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide(color: PC.primary.lineTone),
              ),
            ),
          ),
          const SizedBox(height: 20),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _includeInfo = !_includeInfo),
            child: Row(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: (_includeInfo ? PC.primary : Colors.white).surfaceTone,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: (_includeInfo ? PC.primary.lineTone : border).lineTone,
                      width: 1.5,
                    ),
                  ),
                  child: _includeInfo
                      ? Icon(
                          Icons.check_rounded,
                          size: 17,
                          color: Colors.white.textTone,
                        )
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Sertakan info perangkat dan versi aplikasi',
                    style: pjs(14.5),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Untuk melaporkan postingan atau pengguna, pakai menu titik tiga '
            'pada konten tersebut.',
            style: pjs(13, color: PC.muted.textTone, height: 1.45),
          ),
          const SizedBox(height: 18),
          PillButton(
            label: _sending ? 'Mengirim...' : 'Kirim ke admin',
            height: 54,
            onTap: _canSend ? _send : null,
          ),
        ],
      ),
    );
  }
}
