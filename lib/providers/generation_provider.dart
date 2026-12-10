import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../models/song.dart';
import '../services/api_errors.dart';
import '../services/music_provider.dart';
import 'draft_provider.dart';
import 'history_provider.dart';
import 'service_providers.dart';

enum GenPhase { idle, running, done, error }

class GenerationState {
  const GenerationState({
    this.phase = GenPhase.idle,
    this.status = '',
    this.error,
    this.song,
    this.startedAt,
  });
  final GenPhase phase;
  final String status;
  final String? error;
  final Song? song;
  final DateTime? startedAt;

  GenerationState copyWith({String? status}) => GenerationState(
    phase: phase,
    status: status ?? this.status,
    error: error,
    song: song,
    startedAt: startedAt,
  );
}

class GenerationNotifier extends Notifier<GenerationState> {
  @override
  GenerationState build() => const GenerationState();

  /// Generates the song from the current draft and saves it to history.
  Future<void> start() async {
    if (state.phase == GenPhase.running) return;
    final draft = ref.read(draftProvider);
    final style = draft.style;
    if (style == null || draft.lyrics.trim().isEmpty) {
      state = const GenerationState(
        phase: GenPhase.error,
        error: 'Pick a genre and write lyrics first.',
      );
      return;
    }
    state = GenerationState(
      phase: GenPhase.running,
      status: 'Warming up the band…',
      startedAt: DateTime.now(),
    );
    final title = draft.title.trim().isEmpty
        ? 'Song for ${draft.request.names.trim()}'
        : draft.title.trim();
    try {
      final music = ref.read(musicProviderProvider);
      final audio = await withRetry(
        () => music.generate(
          MusicJob(
            title: title,
            style: style,
            request: draft.request,
            lyrics: draft.lyrics,
          ),
          onStatus: (s) => state = state.copyWith(status: s),
        ),
        maxAttempts: 3,
        onWait: (m) => state = state.copyWith(status: m),
      );
      final id = const Uuid().v4();
      final path = await ref
          .read(fileServiceProvider)
          .writeSongFile(id, audio.bytes, audio.extension);
      final song = Song(
        id: id,
        title: title,
        styleLabel: style.label,
        styleIcon: style.icon,
        style: style,
        request: draft.request,
        lyrics: draft.lyrics,
        filePath: path,
        fileExtension: audio.extension,
        createdAt: DateTime.now(),
      );
      await ref.read(historyProvider.notifier).add(song);
      state = GenerationState(phase: GenPhase.done, song: song);
    } on ApiException catch (e) {
      state = GenerationState(phase: GenPhase.error, error: e.message);
    } catch (e) {
      state = GenerationState(phase: GenPhase.error, error: e.toString());
    }
  }

  void reset() => state = const GenerationState();
}

final generationProvider =
    NotifierProvider<GenerationNotifier, GenerationState>(
      GenerationNotifier.new,
    );
