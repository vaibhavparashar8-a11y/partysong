import 'song_request.dart';
import 'style_choice.dart';

/// A finished song saved in history.
class Song {
  const Song({
    required this.id,
    required this.title,
    required this.styleLabel,
    required this.styleIcon,
    required this.style,
    required this.request,
    required this.lyrics,
    required this.filePath,
    required this.fileExtension,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String styleLabel;
  final String styleIcon;
  final StyleChoice? style;
  final SongRequest request;
  final String lyrics;
  final String filePath;
  final String fileExtension;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'styleLabel': styleLabel,
    'styleIcon': styleIcon,
    'style': style?.toJson(),
    'request': request.toJson(),
    'lyrics': lyrics,
    'filePath': filePath,
    'fileExtension': fileExtension,
    'createdAt': createdAt.toIso8601String(),
  };

  factory Song.fromJson(Map<String, dynamic> j) => Song(
    id: j['id'] as String,
    title: j['title'] as String? ?? 'Untitled',
    styleLabel: j['styleLabel'] as String? ?? '',
    styleIcon: j['styleIcon'] as String? ?? '🎵',
    style: StyleChoice.fromJson((j['style'] as Map?)?.cast<String, dynamic>()),
    request: SongRequest.fromJson(
      (j['request'] as Map? ?? const {}).cast<String, dynamic>(),
    ),
    lyrics: j['lyrics'] as String? ?? '',
    filePath: j['filePath'] as String,
    fileExtension: j['fileExtension'] as String? ?? 'mp3',
    createdAt:
        DateTime.tryParse(j['createdAt'] as String? ?? '') ?? DateTime.now(),
  );
}
