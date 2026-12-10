import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/song.dart';
import '../models/song_request.dart';
import '../models/style_choice.dart';
import '../services/api_errors.dart';
import 'history_provider.dart';
import 'service_providers.dart';

/// The song currently being made: form details, style, and lyrics.
class SongDraft {
  const SongDraft({
    this.request = const SongRequest(),
    this.style,
    this.title = '',
    this.lyrics = '',
    this.lyricsBusy = false,
    this.lyricsStatus = '',
    this.lyricsError,
  });

  final SongRequest request;
  final StyleChoice? style;
  final String title;
  final String lyrics;
  final bool lyricsBusy;
  final String lyricsStatus;
  final String? lyricsError;

  SongDraft copyWith({
    SongRequest? request,
    StyleChoice? style,
    String? title,
    String? lyrics,
    bool? lyricsBusy,
    String? lyricsStatus,
    String? lyricsError,
    bool clearError = false,
  }) => SongDraft(
    request: request ?? this.request,
    style: style ?? this.style,
    title: title ?? this.title,
    lyrics: lyrics ?? this.lyrics,
    lyricsBusy: lyricsBusy ?? this.lyricsBusy,
    lyricsStatus: lyricsStatus ?? this.lyricsStatus,
    lyricsError: clearError ? null : (lyricsError ?? this.lyricsError),
  );
}

class DraftNotifier extends Notifier<SongDraft> {
  @override
  SongDraft build() => const SongDraft();

  void reset() => state = const SongDraft();

  /// Start from an existing song (regenerate / different genre).
  void loadFromSong(Song song) => state = SongDraft(
    request: song.request,
    style: song.style,
    title: song.title,
    lyrics: song.lyrics,
  );

  void setRequest(SongRequest r) => state = state.copyWith(request: r);

  void setStyle(StyleChoice s) {
    state = state.copyWith(style: s);
    ref
        .read(recentGenresProvider.notifier)
        .markUsed(s.genres.map((g) => g.id).toList());
  }

  void setLyrics(String lyrics) => state = state.copyWith(lyrics: lyrics);
  void setTitle(String title) => state = state.copyWith(title: title);

  /// Writes fresh lyrics, or revises current ones when [tweak] is given.
  Future<void> generateLyrics({String? tweak}) async {
    final style = state.style;
    if (style == null || state.lyricsBusy) return;
    state = state.copyWith(
      lyricsBusy: true,
      lyricsStatus: 'Writing lyrics…',
      clearError: true,
    );
    try {
      final provider = ref.read(lyricsProviderProvider);
      final result = await withRetry(
        () => provider.writeLyrics(
          request: state.request,
          style: style,
          previousLyrics: tweak == null ? null : state.lyrics,
          tweak: tweak,
        ),
        onWait: (m) => state = state.copyWith(lyricsStatus: m),
      );
      state = state.copyWith(
        title: result.title,
        lyrics: result.lyrics,
        lyricsBusy: false,
        lyricsStatus: '',
      );
    } on ApiException catch (e) {
      state = state.copyWith(lyricsBusy: false, lyricsError: e.message);
    } catch (e) {
      state = state.copyWith(lyricsBusy: false, lyricsError: e.toString());
    }
  }
}

final draftProvider = NotifierProvider<DraftNotifier, SongDraft>(
  DraftNotifier.new,
);
