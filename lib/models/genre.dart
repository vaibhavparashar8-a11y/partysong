/// One music genre. Add a genre by adding a single entry in
/// `lib/data/genres.dart`.
class Genre {
  const Genre({
    required this.id,
    required this.category,
    required this.name,
    required this.icon,
    required this.description,
    required this.stylePrompt,
    required this.lyricHints,
  });

  final String id;
  final String category;
  final String name;

  /// An emoji shown on the genre card.
  final String icon;

  /// One-line description shown on the card.
  final String description;

  /// Sent to the music model: instruments, tempo/BPM, era, vocal style,
  /// production. Never contains real artist, singer or band names.
  final String stylePrompt;

  /// Sent to the lyrics model: how lyrics in this genre should be written.
  final String lyricHints;

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return name.toLowerCase().contains(q) ||
        description.toLowerCase().contains(q) ||
        category.toLowerCase().contains(q);
  }
}
