import 'dart:convert';
import 'dart:io';

import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import '../models/song.dart';

/// Song history and recently used genres, stored with Hive.
class SongRepository {
  SongRepository._(this._songs, this._prefs);

  final Box<String> _songs;
  final Box<String> _prefs;

  static Future<SongRepository> open() async {
    await Hive.initFlutter('partysong');
    final songs = await Hive.openBox<String>('songs');
    final prefs = await Hive.openBox<String>('prefs');
    return SongRepository._(songs, prefs);
  }

  List<Song> allSongs() {
    final list = <Song>[];
    for (final raw in _songs.values) {
      try {
        list.add(Song.fromJson(jsonDecode(raw) as Map<String, dynamic>));
      } catch (_) {
        // Skip corrupt entries.
      }
    }
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Future<void> saveSong(Song song) =>
      _songs.put(song.id, jsonEncode(song.toJson()));

  Future<void> deleteSong(Song song) async {
    await _songs.delete(song.id);
    final f = File(song.filePath);
    if (await f.exists()) await f.delete();
  }

  static const _recentKey = 'recentGenres';

  List<String> recentGenreIds() {
    final raw = _prefs.get(_recentKey);
    if (raw == null) return const [];
    return (jsonDecode(raw) as List).cast<String>();
  }

  Future<List<String>> markGenresUsed(List<String> ids) async {
    final list = [...ids, ...recentGenreIds().where((g) => !ids.contains(g))];
    final trimmed = list.take(8).toList();
    await _prefs.put(_recentKey, jsonEncode(trimmed));
    return trimmed;
  }
}
