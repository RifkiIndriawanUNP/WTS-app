import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:image_picker/image_picker.dart';

import '../../../../core/theme/dark_filter.dart';
import '../../../../shared/widgets/app_ui.dart';
import '../../../../shared/widgets/photo_source_sheet.dart';
import 'package:wts/core/l10n/tr_text.dart';

/// Hubungi admin: pilih topik, ceritakan masalah, lampirkan tangkapan layar.
/// Pengiriman masih simulasi (belum ada backend).
class ContactAdminScreen extends StatefulWidget {
  const ContactAdminScreen({super.key});

  @override
  State<ContactAdminScreen> createState() => _ContactAdminScreenState();
}

class _ContactAdminScreenState extends State<ContactAdminScreen> {
  static const _topics = [
    'Akun dan login',
    'Transaksi',
    'Bug aplikasi',
    'Saran',
    'Lainnya',
  ];
  static const _maxChars = 500;
  static const _maxShots = 3;

  final TextEditingController _text = TextEditingController();
  final List<String> _shots = [];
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

  Future<void> _addShot() async {
    if (_shots.length >= _maxShots) return;
    final source = await pickPhotoSource(context, title: 'Tambah tangkapan layar');
    if (source == null || !mounted) return;
    try {
      final x = await ImagePicker().pickImage(
        source: source,
        imageQuality: 85,
      );
      if (x != null && mounted) setState(() => _shots.add(x.path));
    } on Exception {
      if (mounted) showSnack(context, 'Foto tidak bisa dibuka');
    }
  }

  Future<void> _send() async {
    if (!_canSend) return;
    setState(() => _sending = true);
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    showSnack(context, 'Pesan terkirim ke admin. Balasan dalam 1 hari kerja.');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    const border = Color(0xFFD5DBEA);
    return ProfileScaffold(
      title: 'Hubungi admin',
      backgroundColor: Colors.white,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF0F4FD),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: Color(0xFF0F766E),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    'AD',
                    style: pjs(16, w: FontWeight.w800, color: Colors.white),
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
                        style: pjs(13, color: PC.muted, height: 1.4),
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
                      color: _topic == i ? PC.primary : Colors.white,
                      borderRadius: BorderRadius.circular(100),
                      border: Border.all(
                        color: _topic == i ? PC.primary : border,
                      ),
                    ),
                    child: Text(
                      _topics[i],
                      style: pjs(
                        14.5,
                        w: FontWeight.w600,
                        color: _topic == i ? Colors.white : PC.ink,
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
                style: pjs(13, color: PC.muted),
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
              hintStyle: pjs(15, color: PC.muted),
              counterText: '',
              contentPadding: const EdgeInsets.all(16),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: const BorderSide(color: border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: const BorderSide(color: PC.primary),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Tangkapan layar (opsional)',
                  style: pjs(14.5, w: FontWeight.w700),
                ),
              ),
              Text(
                '${_shots.length}/$_maxShots',
                style: pjs(13, color: PC.muted),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var i = 0; i < _shots.length; i++)
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: SizedBox(
                        width: 80,
                        height: 80,
                        child: Undarken(
                          child: kIsWeb
                              ? Image.network(_shots[i], fit: BoxFit.cover)
                              : Image.file(File(_shots[i]), fit: BoxFit.cover),
                        ),
                      ),
                    ),
                    Positioned(
                      right: -6,
                      top: -6,
                      child: GestureDetector(
                        onTap: () => setState(() => _shots.removeAt(i)),
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: const BoxDecoration(
                            color: Color(0xFF0F172A),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close_rounded,
                            size: 15,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              if (_shots.length < _maxShots)
                GestureDetector(
                  onTap: _addShot,
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: border),
                    ),
                    child: const Icon(
                      Icons.add_rounded,
                      color: PC.primary,
                      size: 28,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _includeInfo = !_includeInfo),
            child: Row(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: _includeInfo ? PC.primary : Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _includeInfo ? PC.primary : border,
                      width: 1.5,
                    ),
                  ),
                  child: _includeInfo
                      ? const Icon(
                          Icons.check_rounded,
                          size: 17,
                          color: Colors.white,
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
            style: pjs(13, color: PC.muted, height: 1.45),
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
