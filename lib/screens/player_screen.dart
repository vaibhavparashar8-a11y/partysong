import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';

import '../models/song.dart';
import '../providers/draft_provider.dart';
import '../providers/player_provider.dart';
import '../providers/service_providers.dart';
import '../services/file_service.dart';
import '../theme.dart';
import '../widgets/lyrics_view.dart';
import 'generating_screen.dart';
import 'genre_picker_screen.dart';

class PlayerScreen extends ConsumerStatefulWidget {
  const PlayerScreen({super.key, required this.song});
  final Song song;

  @override
  ConsumerState<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends ConsumerState<PlayerScreen> {
  late final AudioPlayer _player;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _player = ref.read(audioPlayerProvider);
    _load();
  }

  Future<void> _load() async {
    try {
      await _player.setFilePath(widget.song.filePath);
      await _player.play();
    } catch (e) {
      if (mounted) setState(() => _loadError = 'Could not play this file: $e');
    }
  }

  void _snack(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  Future<void> _save() async {
    try {
      final where = await ref
          .read(fileServiceProvider)
          .saveToDownloads(widget.song);
      _snack('Saved to $where');
    } on PermissionRequested catch (e) {
      _snack(e.toString());
    } catch (e) {
      _snack('Could not save: $e');
    }
  }

  Future<void> _share() async {
    try {
      await ref.read(fileServiceProvider).share(widget.song);
    } catch (e) {
      _snack('Could not share: $e');
    }
  }

  void _regenerateSame() {
    if (widget.song.style == null) {
      _snack('The original genre is no longer available. Pick a new one.');
      return _differentGenre();
    }
    _player.pause();
    ref.read(draftProvider.notifier).loadFromSong(widget.song);
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const GeneratingScreen()),
    );
  }

  void _differentGenre() {
    _player.pause();
    ref.read(draftProvider.notifier).loadFromSong(widget.song);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const GenrePickerScreen(sameLyrics: true),
      ),
    );
  }

  String _fmt(Duration d) =>
      '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final s = widget.song;
    return Scaffold(
      appBar: AppBar(title: const Text('Now playing')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          Center(
            child: Container(
              width: 160,
              height: 160,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: Neon.gradient,
                borderRadius: BorderRadius.circular(28),
                boxShadow: Neon.glow(Neon.purple, blur: 30),
              ),
              child: Text(s.styleIcon, style: const TextStyle(fontSize: 60)),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            s.title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 4),
          Text(
            s.styleLabel,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Neon.cyan),
          ),
          const SizedBox(height: 16),
          if (_loadError != null)
            Text(_loadError!, style: const TextStyle(color: Colors.redAccent))
          else
            _controls(),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.download),
                label: Text(
                  'Save ${s.fileExtension.toUpperCase()} to Downloads',
                ),
              ),
              FilledButton.tonalIcon(
                onPressed: _share,
                icon: const Icon(Icons.share),
                label: const Text('Share'),
              ),
              OutlinedButton.icon(
                onPressed: _regenerateSame,
                icon: const Icon(Icons.refresh),
                label: const Text('Regenerate (same lyrics)'),
              ),
              OutlinedButton.icon(
                onPressed: _differentGenre,
                icon: const Icon(Icons.swap_horiz),
                label: const Text('Same lyrics, different genre'),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Text(
            'LYRICS',
            style: TextStyle(
              color: Neon.cyan,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.4,
              fontSize: 12,
            ),
          ),
          LyricsView(lyrics: s.lyrics),
        ],
      ),
    );
  }

  Widget _controls() {
    return StreamBuilder<Duration?>(
      stream: _player.durationStream,
      builder: (context, durSnap) {
        final total = durSnap.data ?? Duration.zero;
        return StreamBuilder<Duration>(
          stream: _player.positionStream,
          builder: (context, posSnap) {
            var pos = posSnap.data ?? Duration.zero;
            if (pos > total) pos = total;
            final max = total.inMilliseconds.toDouble();
            return Column(
              children: [
                Slider(
                  min: 0,
                  max: max <= 0 ? 1 : max,
                  value: max <= 0 ? 0 : pos.inMilliseconds.toDouble(),
                  onChanged: max <= 0
                      ? null
                      : (v) => _player.seek(Duration(milliseconds: v.round())),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [Text(_fmt(pos)), Text(_fmt(total))],
                  ),
                ),
                StreamBuilder<PlayerState>(
                  stream: _player.playerStateStream,
                  builder: (context, snap) {
                    final st = snap.data;
                    final playing = st?.playing ?? false;
                    final completed =
                        st?.processingState == ProcessingState.completed;
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          iconSize: 36,
                          icon: const Icon(Icons.replay_10),
                          onPressed: () => _player.seek(
                            pos - const Duration(seconds: 10) < Duration.zero
                                ? Duration.zero
                                : pos - const Duration(seconds: 10),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: Neon.gradient,
                            boxShadow: Neon.glow(Neon.pink),
                          ),
                          child: IconButton(
                            iconSize: 48,
                            color: Colors.white,
                            icon: Icon(
                              playing && !completed
                                  ? Icons.pause
                                  : Icons.play_arrow,
                            ),
                            onPressed: () async {
                              if (completed) {
                                await _player.seek(Duration.zero);
                                await _player.play();
                              } else if (playing) {
                                await _player.pause();
                              } else {
                                await _player.play();
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          iconSize: 36,
                          icon: const Icon(Icons.forward_10),
                          onPressed: () =>
                              _player.seek(pos + const Duration(seconds: 10)),
                        ),
                      ],
                    );
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }
}
