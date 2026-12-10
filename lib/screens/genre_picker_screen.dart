import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/genres.dart';
import '../models/genre.dart';
import '../models/style_choice.dart';
import '../providers/draft_provider.dart';
import '../providers/history_provider.dart';
import '../theme.dart';
import '../widgets/category_chips.dart';
import '../widgets/genre_card.dart';
import '../widgets/neon_button.dart';
import 'generating_screen.dart';
import 'lyrics_editor_screen.dart';

/// Genre picker. With [sameLyrics] the lyrics are kept and the song is
/// generated straight away in the new style.
class GenrePickerScreen extends ConsumerStatefulWidget {
  const GenrePickerScreen({super.key, this.sameLyrics = false});
  final bool sameLyrics;

  @override
  ConsumerState<GenrePickerScreen> createState() => _GenrePickerScreenState();
}

class _GenrePickerScreenState extends ConsumerState<GenrePickerScreen> {
  static const _all = 'All';
  String _category = GenreCategory.bollywood;
  String _query = '';
  bool _mixMode = false;
  final List<Genre> _mix = [];

  void _choose(StyleChoice style) {
    ref.read(draftProvider.notifier).setStyle(style);
    if (widget.sameLyrics) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const GeneratingScreen()),
      );
    } else {
      final notifier = ref.read(draftProvider.notifier);
      notifier.setLyrics('');
      notifier.setTitle('');
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const LyricsEditorScreen()),
      );
    }
  }

  void _tapGenre(Genre g) {
    if (!_mixMode) {
      _choose(StyleChoice.single(g));
      return;
    }
    setState(() {
      if (_mix.contains(g)) {
        _mix.remove(g);
      } else if (_mix.length < 2) {
        _mix.add(g);
      } else {
        _mix
          ..removeAt(0)
          ..add(g);
      }
    });
  }

  void _surprise() {
    final g = randomGenre();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('🎲 Surprise! ${g.icon} ${g.name}')));
    _choose(StyleChoice.single(g));
  }

  Future<void> _custom() async {
    final controller = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Custom style'),
        content: TextField(
          controller: controller,
          autofocus: true,
          minLines: 3,
          maxLines: 6,
          decoration: const InputDecoration(
            hintText: 'Describe instruments, tempo, era, vocals… e.g. "slow acoustic reggae with ukulele and whistling, 85 BPM"',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: const Text('Use this style'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (text != null && text.trim().isNotEmpty) {
      _choose(StyleChoice.custom(text));
    }
  }

  @override
  Widget build(BuildContext context) {
    final recentIds = ref.watch(recentGenresProvider);
    final recent = recentIds.map(genreById).whereType<Genre>().toList();
    final searching = _query.trim().isNotEmpty;
    final visible = genres
        .where(
          (g) => searching
              ? g.matches(_query)
              : (_category == _all || g.category == _category),
        )
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.sameLyrics ? 'Same lyrics, new genre' : 'Pick a genre',
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search genres (bhangra, 80s, rap…)',
                isDense: true,
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                _actionChip('🎲 Surprise me', _surprise),
                _actionChip(
                  _mixMode ? '✖ Cancel mix' : '🧪 Mix two genres',
                  () => setState(() {
                    _mixMode = !_mixMode;
                    _mix.clear();
                  }),
                  highlighted: _mixMode,
                ),
                _actionChip('✍️ Custom style', _custom),
              ],
            ),
          ),
          if (recent.isNotEmpty && !searching) ...[
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 6, 16, 2),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'RECENTLY USED',
                  style: TextStyle(
                    color: Neon.cyan,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.3,
                  ),
                ),
              ),
            ),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  for (final g in recent)
                    _actionChip(
                      '${g.icon} ${g.name}',
                      () => _tapGenre(g),
                      highlighted: _mix.contains(g),
                    ),
                ],
              ),
            ),
          ],
          if (!searching)
            CategoryChips(
              categories: const [_all, ...GenreCategory.all],
              selected: _category,
              onSelected: (c) => setState(() => _category = c),
            ),
          if (_mixMode)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: Text(
                _mix.isEmpty
                    ? 'Tap two genres to mix them.'
                    : 'Mixing: ${_mix.map((g) => g.name).join(' + ')}${_mix.length < 2 ? ' + …' : ''}',
                style: const TextStyle(color: Neon.lime),
              ),
            ),
          Expanded(
            child: visible.isEmpty
                ? const Center(child: Text('No genres match.'))
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 100),
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 200,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          childAspectRatio: 0.95,
                        ),
                    itemCount: visible.length,
                    itemBuilder: (context, i) => GenreCard(
                      genre: visible[i],
                      selected: _mix.contains(visible[i]),
                      onTap: () => _tapGenre(visible[i]),
                    ),
                  ),
          ),
        ],
      ),
      bottomNavigationBar: _mixMode && _mix.length == 2
          ? SafeArea(
              minimum: const EdgeInsets.all(16),
              child: NeonButton(
                label: 'Mix ${_mix[0].name} + ${_mix[1].name}',
                icon: Icons.science,
                onPressed: () => _choose(StyleChoice.mix(_mix[0], _mix[1])),
              ),
            )
          : null,
    );
  }

  Widget _actionChip(
    String label,
    VoidCallback onTap, {
    bool highlighted = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ActionChip(
        label: Text(label),
        onPressed: onTap,
        backgroundColor: highlighted ? Neon.pink.withValues(alpha: 0.8) : null,
      ),
    );
  }
}
