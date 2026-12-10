import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/song.dart';

/// Stores audio files, saves to Downloads, and shares.
class FileService {
  static const _channel = MethodChannel('partysong/downloads');

  Future<Directory> _songsDir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/songs');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<String> writeSongFile(String id, Uint8List bytes, String ext) async {
    final dir = await _songsDir();
    final file = File('${dir.path}/$id.$ext');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  Future<String> writeTempFile(String name, Uint8List bytes) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$name');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  /// A file name like "Happy_Birthday_Vaibhav.mp3".
  String niceFileName(Song s) {
    final base = s.title
        .replaceAll(RegExp(r'[^\w\s-]'), '')
        .trim()
        .replaceAll(RegExp(r'\s+'), '_');
    return '${base.isEmpty ? 'PartySong' : base}.${s.fileExtension}';
  }

  /// Copies the song to the phone's public Downloads folder.
  /// Returns a short description of where it went.
  Future<String> saveToDownloads(Song s) async {
    final mime = s.fileExtension == 'wav' ? 'audio/wav' : 'audio/mpeg';
    final result = await _channel.invokeMethod<String>('saveToDownloads', {
      'source': s.filePath,
      'name': niceFileName(s),
      'mime': mime,
    });
    if (result == 'permission_requested') {
      throw const PermissionRequested();
    }
    return result ?? 'Downloads';
  }

  Future<void> share(Song s) async {
    final mime = s.fileExtension == 'wav' ? 'audio/wav' : 'audio/mpeg';
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(s.filePath, mimeType: mime, name: niceFileName(s))],
        text: '🎉 ${s.title}: a PartySong made just for you!',
      ),
    );
  }
}

class PermissionRequested implements Exception {
  const PermissionRequested();
  @override
  String toString() =>
      'Allow storage access in the pop-up, then tap Save again.';
}
