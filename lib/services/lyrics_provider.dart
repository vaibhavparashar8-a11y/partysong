import '../models/song_request.dart';
import '../models/style_choice.dart';

/// Lyrics returned by a [LyricsProvider].
class LyricsResult {
  const LyricsResult({required this.title, required this.lyrics});
  final String title;
  final String lyrics;
}

/// Swap the lyrics backend by implementing this and changing one line in
/// `lib/providers/service_providers.dart`.
abstract class LyricsProvider {
  /// Writes new lyrics. If [previousLyrics] and [tweak] are given, revises
  /// those lyrics following the tweak instruction (e.g. "make it funnier").
  Future<LyricsResult> writeLyrics({
    required SongRequest request,
    required StyleChoice style,
    String? previousLyrics,
    String? tweak,
  });

  /// Sends a raw prompt (used by the API test screen).
  Future<String> rawPrompt(String prompt);
}
