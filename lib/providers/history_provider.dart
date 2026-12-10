import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/song.dart';
import 'service_providers.dart';

class HistoryNotifier extends Notifier<List<Song>> {
  @override
  List<Song> build() => ref.read(songRepositoryProvider).allSongs();

  Future<void> add(Song song) async {
    await ref.read(songRepositoryProvider).saveSong(song);
    state = [song, ...state.where((s) => s.id != song.id)];
  }

  Future<void> remove(Song song) async {
    await ref.read(songRepositoryProvider).deleteSong(song);
    state = state.where((s) => s.id != song.id).toList();
  }
}

final historyProvider = NotifierProvider<HistoryNotifier, List<Song>>(
  HistoryNotifier.new,
);

class RecentGenresNotifier extends Notifier<List<String>> {
  @override
  List<String> build() => ref.read(songRepositoryProvider).recentGenreIds();

  Future<void> markUsed(List<String> ids) async {
    if (ids.isEmpty) return;
    state = await ref.read(songRepositoryProvider).markGenresUsed(ids);
  }
}

final recentGenresProvider =
    NotifierProvider<RecentGenresNotifier, List<String>>(
      RecentGenresNotifier.new,
    );
