import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/draft_provider.dart';
import '../theme.dart';
import '../widgets/neon_button.dart';
import '../widgets/rotating_messages.dart';
import 'generating_screen.dart';

class LyricsEditorScreen extends ConsumerStatefulWidget {
  const LyricsEditorScreen({super.key});

  @override
  ConsumerState<LyricsEditorScreen> createState() => _LyricsEditorScreenState();
}

class _LyricsEditorScreenState extends ConsumerState<LyricsEditorScreen> {
  final _lyrics = TextEditingController();
  final _title = TextEditingController();

  static const _tweaks = {
    '😂 Funnier': 'Make it noticeably funnier: add playful jokes and witty punchlines, keep it kind.',
    '🥹 More emotional':
        'Make it more emotional and heartfelt, with warm sincere lines.',
    '✂️ Shorter': 'Make it shorter: fewer lines per section, keep the best lines and the chorus.',
    '📛 Add more of the name': 'Use the name more often, especially in the chorus and at line ends, so everyone can shout it.',
  };

  @override
  void initState() {
    super.initState();
    final d = ref.read(draftProvider);
    _lyrics.text = d.lyrics;
    _title.text = d.title;
    if (d.lyrics.trim().isEmpty) {
      Future.microtask(() => ref.read(draftProvider.notifier).generateLyrics());
    }
  }

  @override
  void dispose() {
    _lyrics.dispose();
    _title.dispose();
    super.dispose();
  }

  void _generateSong() {
    final n = ref.read(draftProvider.notifier);
    n.setLyrics(_lyrics.text);
    n.setTitle(_title.text);
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const GeneratingScreen()),
    );
  }

  void _tweak(String? instruction) {
    final n = ref.read(draftProvider.notifier);
    n.setLyrics(_lyrics.text);
    n.generateLyrics(tweak: instruction);
  }

  @override
  Widget build(BuildContext context) {
    // Keep the text fields in sync when new lyrics arrive.
    ref.listen(draftProvider, (prev, next) {
      if (prev?.lyrics != next.lyrics && next.lyrics != _lyrics.text) {
        _lyrics.text = next.lyrics;
      }
      if (prev?.title != next.title && next.title != _title.text) {
        _title.text = next.title;
      }
    });
    final d = ref.watch(draftProvider);
    final busy = d.lyricsBusy;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lyrics'),
        actions: [
          IconButton(
            tooltip: 'Regenerate',
            icon: const Icon(Icons.refresh),
            onPressed: busy ? null : () => _tweak(null),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
        children: [
          if (d.style != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                '${d.style!.icon}  ${d.style!.label}',
                style: const TextStyle(
                  color: Neon.cyan,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          TextField(
            controller: _title,
            enabled: !busy,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
            decoration: const InputDecoration(labelText: 'Song title'),
            onChanged: ref.read(draftProvider.notifier).setTitle,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              ActionChip(
                label: const Text('🔄 Regenerate'),
                onPressed: busy ? null : () => _tweak(null),
              ),
              for (final e in _tweaks.entries)
                ActionChip(
                  label: Text(e.key),
                  onPressed: busy ? null : () => _tweak(e.value),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (d.lyricsError != null)
            Card(
              color: Colors.red.withValues(alpha: 0.15),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(d.lyricsError!),
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                      onPressed: () => _tweak(null),
                    ),
                  ],
                ),
              ),
            ),
          if (busy)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Column(
                children: [
                  const CircularProgressIndicator(color: Neon.pink),
                  const SizedBox(height: 20),
                  const RotatingMessages(
                    messages: [
                      'Finding words that rhyme with the name… ✍️',
                      'Digging up the inside jokes… 🤭',
                      'Polishing the chorus… ✨',
                      'Asking the poet for one more line… 📝',
                    ],
                  ),
                  if (d.lyricsStatus.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      d.lyricsStatus,
                      style: const TextStyle(color: Neon.lime, fontSize: 12),
                    ),
                  ],
                ],
              ),
            )
          else
            TextField(
              controller: _lyrics,
              minLines: 16,
              maxLines: null,
              style: const TextStyle(fontSize: 15.5, height: 1.45),
              decoration: const InputDecoration(
                hintText: '[Verse 1]\n…\n\n[Chorus]\n…',
              ),
              onChanged: ref.read(draftProvider.notifier).setLyrics,
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(16),
        child: NeonButton(
          label: 'Generate Song',
          icon: Icons.music_note,
          onPressed:
              busy || _lyrics.text.trim().isEmpty && d.lyrics.trim().isEmpty
              ? null
              : _generateSong,
        ),
      ),
    );
  }
}
