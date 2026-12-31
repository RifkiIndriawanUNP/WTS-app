import 'package:audioplayers/audioplayers.dart';

/// Nama = nama berkas di assets/sfx/.
enum Sfx { love, upvote, downvote, save }

abstract final class SfxPlayer {
  static final _players = <Sfx, AudioPlayer>{};
  static bool _configured = false;

  /// Gagal memutar tidak boleh mengganggu aksi utamanya.
  static Future<void> play(Sfx sfx) async {
    try {
      if (!_configured) {
        _configured = true;
        // Jangan hentikan musik yang sedang diputar pengguna.
        await AudioPlayer.global.setAudioContext(
          AudioContextConfig(
            focus: AudioContextConfigFocus.mixWithOthers,
          ).build(),
        );
      }
      final player = _players.putIfAbsent(sfx, AudioPlayer.new);
      await player.stop();
      await player.play(AssetSource('sfx/${sfx.name}.wav'), volume: .6);
    } catch (_) {}
  }
}
