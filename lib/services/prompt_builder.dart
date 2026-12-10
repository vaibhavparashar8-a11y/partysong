import '../models/song_request.dart';
import '../models/style_choice.dart';

/// Builds the prompts sent to the lyrics and music models.
class PromptBuilder {
  const PromptBuilder._();

  static String lyrics({
    required SongRequest r,
    required StyleChoice style,
    String? previousLyrics,
    String? tweak,
  }) {
    final b = StringBuffer();
    b.writeln(
      'You are a witty, warm songwriter who writes personalised songs for house parties.',
    );
    b.writeln();
    b.writeln('## Song details');
    b.writeln('- Song is for: ${r.songFor.label}');
    b.writeln('- Name(s): ${r.names.trim()}');
    if (r.pronunciation.trim().isNotEmpty) {
      b.writeln(
        '- How to pronounce the name: "${r.pronunciation.trim()}". Wherever the name is SUNG in the lyrics, write it exactly as "${r.pronunciation.trim()}" so the singer pronounces it correctly.',
      );
    }
    b.writeln('- Occasion: ${r.occasion.label}');
    if (r.relationship.trim().isNotEmpty) {
      b.writeln(
        '- Relationship to the singer/requester: ${r.relationship.trim()}',
      );
    }
    if (r.memories.trim().isNotEmpty) {
      b.writeln('- Memories, traits and inside jokes to weave in:');
      for (final line in r.memories.split('\n')) {
        if (line.trim().isNotEmpty) b.writeln('  * ${line.trim()}');
      }
    }
    if (r.avoid.trim().isNotEmpty) {
      b.writeln('- NEVER mention or hint at: ${r.avoid.trim()}');
    }
    b.writeln('- Mood: ${r.mood.label}');
    b.writeln('- Vocals: ${r.vocal.promptText}');
    b.writeln('- Genre/style: ${style.label}');
    b.writeln('- Genre lyric guidance: ${style.lyricHints}');
    b.writeln();
    b.writeln('## Language');
    b.writeln('Write the lyrics in ${r.language.promptName}.');
    if (r.language == SongLanguage.hinglish) {
      b.writeln(
        'Hinglish means Hindi words written in Roman script (e.g. "yaar", "dil", "masti") mixed naturally with English. Do not use Devanagari.',
      );
    }
    b.writeln();
    b.writeln('## Structure and format');
    b.writeln(
      '- Use section tags on their own line: [Verse 1], [Chorus], [Verse 2], [Chorus], and optionally [Bridge] before a final [Chorus].',
    );
    b.writeln(
      '- About 2 verses, 2 choruses and an optional bridge. Keep it singable: 4–8 lines per section.',
    );
    b.writeln(
      '- The chorus must use the name "${r.sungName}" and be catchy and repeatable.',
    );
    if (r.occasion == Occasion.roast) {
      b.writeln(
        '- This is a FRIENDLY roast: tease affectionately about harmless habits, never cruel, no body-shaming, no slurs. End on a loving note.',
      );
    }
    b.writeln('- Keep it family-friendly and party-appropriate.');
    b.writeln('- Do not mention or imitate any real artist, singer or band.');
    b.writeln(
      '- Output ONLY this: first line "Title: <short song title>", then a blank line, then the lyrics with section tags. No explanations, no markdown, no chords.',
    );

    if (previousLyrics != null && previousLyrics.trim().isNotEmpty) {
      b.writeln();
      b.writeln('## Revise these existing lyrics');
      b.writeln(previousLyrics.trim());
      b.writeln();
      b.writeln(
        'Revision instruction: ${tweak ?? 'Write a fresh alternative version.'}',
      );
      b.writeln('Keep the same format rules above.');
    }
    return b.toString();
  }

  /// Text prompt for the music model.
  static String music({
    required SongRequest r,
    required StyleChoice style,
    required String title,
    required String lyrics,
  }) {
    final b = StringBuffer();
    b.writeln('Create a complete, full-length song with sung vocals.');
    b.writeln('Title: $title');
    b.writeln('Style: ${style.stylePrompt}');
    b.writeln('Mood: ${r.mood.label.toLowerCase()}.');
    b.writeln('Vocals: ${r.vocal.promptText}.');
    b.writeln('Language of the vocals: ${r.language.promptName}.');
    if (r.pronunciation.trim().isNotEmpty) {
      b.writeln(
        'The name is pronounced "${r.pronunciation.trim()}"; sing it that way.',
      );
    }
    b.writeln(
      'Do not imitate any real artist. Sing these exact lyrics, following the section tags:',
    );
    b.writeln();
    b.writeln(lyrics.trim());
    return b.toString();
  }

  /// Splits "Title: X\n\nlyrics" into title and lyrics.
  static ({String title, String lyrics}) parseLyrics(
    String raw,
    String fallbackTitle,
  ) {
    var text = raw.trim();
    // Strip accidental code fences.
    text = text
        .replaceAll(RegExp(r'^```[a-zA-Z]*\s*|```$', multiLine: true), '')
        .trim();
    var title = fallbackTitle;
    final lines = text.split('\n');
    if (lines.isNotEmpty) {
      final m = RegExp(
        r'^\**\s*title\s*:\s*(.+?)\**$',
        caseSensitive: false,
      ).firstMatch(lines.first.trim());
      if (m != null) {
        title = m.group(1)!.trim().replaceAll('"', '');
        text = lines.skip(1).join('\n').trim();
      }
    }
    return (title: title, lyrics: text);
  }
}
