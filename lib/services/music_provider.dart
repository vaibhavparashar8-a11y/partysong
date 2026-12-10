import 'dart:typed_data';

import '../models/song_request.dart';
import '../models/style_choice.dart';

/// Everything a music model needs to make the song.
class MusicJob {
  const MusicJob({
    required this.title,
    required this.style,
    required this.request,
    required this.lyrics,
  });
  final String title;
  final StyleChoice style;
  final SongRequest request;
  final String lyrics;
}

/// Audio bytes plus their detected file type.
class GeneratedAudio {
  const GeneratedAudio({
    required this.bytes,
    required this.extension,
    this.debugInfo = '',
  });
  final Uint8List bytes;

  /// "mp3" or "wav".
  final String extension;

  /// Technical notes about the response (shown on the debug screen).
  final String debugInfo;
}

/// Swap the music backend (paid Lyria, MiniMax…) by implementing this and
/// changing one line in `lib/providers/service_providers.dart`.
abstract class MusicProvider {
  Future<GeneratedAudio> generate(
    MusicJob job, {
    void Function(String status)? onStatus,
  });

  /// Sends a raw text prompt (used by the API test screen).
  Future<GeneratedAudio> rawPrompt(
    String prompt, {
    String? model,
    void Function(String status)? onStatus,
  });
}
