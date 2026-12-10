import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/file_service.dart';
import '../services/gemini_lyrics_provider.dart';
import '../services/lyrics_provider.dart';
import '../services/music_provider.dart';
import '../services/openrouter_lyria_provider.dart';
import '../services/song_repository.dart';

/// The ONE place to swap providers. E.g. to use a paid Lyria endpoint or
/// MiniMax later, write a class implementing [MusicProvider] and return it here.
final lyricsProviderProvider = Provider<LyricsProvider>(
  (ref) => GeminiLyricsProvider(),
);

final musicProviderProvider = Provider<MusicProvider>(
  (ref) => OpenRouterLyriaProvider(),
);

/// Overridden in main() after Hive opens.
final songRepositoryProvider = Provider<SongRepository>(
  (ref) => throw UnimplementedError('SongRepository not initialised'),
);

final fileServiceProvider = Provider<FileService>((ref) => FileService());
