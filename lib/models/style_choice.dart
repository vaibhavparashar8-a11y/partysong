import '../data/genres.dart';
import 'genre.dart';

enum StyleKind { single, mix, custom }

/// What the user picked on the genre screen: one genre, a mix of two,
/// or their own custom style text.
class StyleChoice {
  const StyleChoice._(this.kind, this.genres, this.customText);

  factory StyleChoice.single(Genre g) =>
      StyleChoice._(StyleKind.single, [g], '');

  factory StyleChoice.mix(Genre a, Genre b) =>
      StyleChoice._(StyleKind.mix, [a, b], '');

  factory StyleChoice.custom(String text) =>
      StyleChoice._(StyleKind.custom, const [], text.trim());

  final StyleKind kind;
  final List<Genre> genres;
  final String customText;

  String get label => switch (kind) {
    StyleKind.single => genres.first.name,
    StyleKind.mix => '${genres[0].name} + ${genres[1].name}',
    StyleKind.custom => 'Custom: ${_short(customText)}',
  };

  String get icon => switch (kind) {
    StyleKind.single => genres.first.icon,
    StyleKind.mix => '${genres[0].icon}${genres[1].icon}',
    StyleKind.custom => '🎛️',
  };

  String get stylePrompt => switch (kind) {
    StyleKind.single => genres.first.stylePrompt,
    StyleKind.mix =>
      'A fusion of two styles. Style A (${genres[0].name}): ${genres[0].stylePrompt} '
          'Style B (${genres[1].name}): ${genres[1].stylePrompt} '
          'Blend both naturally: keep the rhythm section of style A and weave in the signature instruments and hooks of style B.',
    StyleKind.custom => customText,
  };

  String get lyricHints => switch (kind) {
    StyleKind.single => genres.first.lyricHints,
    StyleKind.mix => '${genres[0].lyricHints} Also: ${genres[1].lyricHints}',
    StyleKind.custom =>
      'Match the lyric style to this description: $customText',
  };

  Map<String, dynamic> toJson() => {
    'kind': kind.name,
    'genreIds': genres.map((g) => g.id).toList(),
    'customText': customText,
  };

  static StyleChoice? fromJson(Map<String, dynamic>? json) {
    if (json == null) return null;
    final kind = StyleKind.values.firstWhere(
      (k) => k.name == json['kind'],
      orElse: () => StyleKind.custom,
    );
    final ids = (json['genreIds'] as List? ?? const []).cast<String>();
    final gs = ids.map(genreById).whereType<Genre>().toList();
    switch (kind) {
      case StyleKind.single:
        return gs.isEmpty ? null : StyleChoice.single(gs.first);
      case StyleKind.mix:
        return gs.length < 2 ? null : StyleChoice.mix(gs[0], gs[1]);
      case StyleKind.custom:
        return StyleChoice.custom(json['customText'] as String? ?? '');
    }
  }

  static String _short(String s) =>
      s.length <= 28 ? s : '${s.substring(0, 28)}…';
}
