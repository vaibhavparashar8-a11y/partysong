import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';

import '../config/env.dart';
import '../providers/service_providers.dart';
import '../services/api_errors.dart';
import '../theme.dart';
import '../widgets/neon_button.dart';

/// Calls each API once so you can confirm keys and endpoints work.
class DebugApiScreen extends ConsumerStatefulWidget {
  const DebugApiScreen({super.key});

  @override
  ConsumerState<DebugApiScreen> createState() => _DebugApiScreenState();
}

class _DebugApiScreenState extends ConsumerState<DebugApiScreen> {
  final _player = AudioPlayer();
  final _log = StringBuffer();
  bool _geminiBusy = false;
  bool _lyriaBusy = false;
  bool _useClipModel = true;
  String? _audioPath;
  String _lyriaStatus = '';

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  void _append(String s) => setState(
    () => _log
      ..writeln('[${TimeOfDay.now().format(context)}] $s')
      ..writeln(),
  );

  Future<void> _testGemini() async {
    setState(() => _geminiBusy = true);
    final sw = Stopwatch()..start();
    try {
      final text = await ref
          .read(lyricsProviderProvider)
          .rawPrompt(
            'Write a 4-line Hinglish birthday jingle for a friend named Vaibhav. Output only the lyrics.',
          );
      _append(
        '✅ Gemini OK (${Env.geminiModel}) in ${sw.elapsed.inSeconds}s:\n$text',
      );
    } on ApiException catch (e) {
      _append('❌ Gemini: ${e.message}\n${e.details ?? ''}');
    } catch (e) {
      _append('❌ Gemini: $e');
    } finally {
      if (mounted) setState(() => _geminiBusy = false);
    }
  }

  Future<void> _testLyria() async {
    setState(() {
      _lyriaBusy = true;
      _lyriaStatus = 'Starting…';
    });
    final model = _useClipModel ? Env.lyriaClipModel : Env.lyriaModel;
    final sw = Stopwatch()..start();
    try {
      final audio = await ref
          .read(musicProviderProvider)
          .rawPrompt(
            'A short upbeat Bollywood dance jingle, 120 BPM, dhol and brass, '
            'male vocal singing: "Happy birthday Vy-bhav, party all night!"',
            model: model,
            onStatus: (s) {
              if (mounted) setState(() => _lyriaStatus = s);
            },
          );
      final path = await ref
          .read(fileServiceProvider)
          .writeTempFile('lyria_test.${audio.extension}', audio.bytes);
      _audioPath = path;
      _append(
        '✅ Lyria OK in ${sw.elapsed.inSeconds}s, '
        '${(audio.bytes.length / 1024).toStringAsFixed(0)} KB ${audio.extension}\n'
        '${audio.debugInfo}',
      );
      await _player.setFilePath(path);
      await _player.play();
    } on ApiException catch (e) {
      _append(
        '❌ Lyria ($model) after ${sw.elapsed.inSeconds}s: ${e.message}\n${e.details ?? ''}',
      );
    } catch (e) {
      _append('❌ Lyria ($model): $e');
    } finally {
      if (mounted) {
        setState(() {
          _lyriaBusy = false;
          _lyriaStatus = '';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('API test')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _keyRow('GEMINI_API_KEY', Env.geminiApiKey),
          _keyRow('OPENROUTER_API_KEY', Env.openRouterApiKey),
          const SizedBox(height: 4),
          Text(
            'Lyrics model: ${Env.geminiModel}',
            style: const TextStyle(fontSize: 12),
          ),
          Text(
            'Music model: ${Env.lyriaModel}',
            style: const TextStyle(fontSize: 12),
          ),
          const SizedBox(height: 16),
          NeonButton(
            label: 'Test Gemini (lyrics)',
            icon: Icons.edit_note,
            busy: _geminiBusy,
            onPressed: _testGemini,
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Use 30-second clip model for the test'),
            subtitle: Text(
              _useClipModel ? Env.lyriaClipModel : Env.lyriaModel,
              style: const TextStyle(fontSize: 12),
            ),
            value: _useClipModel,
            onChanged: (v) => setState(() => _useClipModel = v),
          ),
          NeonButton(
            label: _lyriaBusy ? _lyriaStatus : 'Test Lyria (music)',
            icon: Icons.music_note,
            busy: _lyriaBusy,
            onPressed: _testLyria,
          ),
          if (_audioPath != null) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: const Icon(Icons.play_arrow),
                  onPressed: () async {
                    await _player.seek(Duration.zero);
                    await _player.play();
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.stop),
                  onPressed: _player.stop,
                ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              const Text('Log', style: TextStyle(fontWeight: FontWeight.w800)),
              const Spacer(),
              TextButton(
                onPressed: () => setState(_log.clear),
                child: const Text('Clear'),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Neon.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: SelectableText(
              _log.isEmpty ? 'Tap a test button above.' : _log.toString(),
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _keyRow(String name, String value) => Row(
    children: [
      Icon(
        value.isEmpty ? Icons.error : Icons.check_circle,
        color: value.isEmpty ? Colors.redAccent : Neon.lime,
        size: 18,
      ),
      const SizedBox(width: 8),
      Text('$name: ', style: const TextStyle(fontWeight: FontWeight.w700)),
      Text(Env.mask(value)),
    ],
  );
}
