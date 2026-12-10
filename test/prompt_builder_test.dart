import 'package:flutter_test/flutter_test.dart';
import 'package:partysong/data/genres.dart';
import 'package:partysong/models/song_request.dart';
import 'package:partysong/models/style_choice.dart';
import 'package:partysong/services/prompt_builder.dart';

void main() {
  test('genre ids are unique and no prompt is empty', () {
    final ids = genres.map((g) => g.id).toSet();
    expect(ids.length, genres.length);
    for (final g in genres) {
      expect(g.stylePrompt.isNotEmpty, true, reason: g.id);
      expect(g.lyricHints.isNotEmpty, true, reason: g.id);
    }
  });

  test('parseLyrics splits the title line', () {
    final r = PromptBuilder.parseLyrics(
        'Title: Vy-bhav Ki Party\n\n[Chorus]\nla la', 'fallback');
    expect(r.title, 'Vy-bhav Ki Party');
    expect(r.lyrics, '[Chorus]\nla la');
  });

  test('mix merges both style prompts and hints', () {
    final a = genreById('synthpop_80s')!;
    final b = genreById('bhangra')!;
    final mix = StyleChoice.mix(a, b);
    expect(mix.stylePrompt, contains(a.stylePrompt));
    expect(mix.stylePrompt, contains(b.stylePrompt));
    expect(mix.lyricHints, contains(b.lyricHints));
    final back = StyleChoice.fromJson(mix.toJson())!;
    expect(back.label, mix.label);
  });

  test('lyrics prompt uses phonetic name and language', () {
    const r = SongRequest(
      names: 'Vaibhav',
      pronunciation: 'Vy-bhav',
      language: SongLanguage.hinglish,
    );
    final p = PromptBuilder.lyrics(
        r: r, style: StyleChoice.single(genreById('bhangra')!));
    expect(p, contains('Vy-bhav'));
    expect(p, contains('Roman script'));
  });
}
