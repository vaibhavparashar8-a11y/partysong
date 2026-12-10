import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/song.dart';
import '../providers/draft_provider.dart';
import '../providers/history_provider.dart';
import '../providers/service_providers.dart';
import '../theme.dart';
import '../widgets/song_tile.dart';
import 'debug_api_screen.dart';
import 'details_form_screen.dart';
import 'player_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final songs = ref.watch(historyProvider);
    return Scaffold(
      appBar: AppBar(
        title: ShaderMask(
          shaderCallback: (r) => Neon.gradient.createShader(r),
          child: const Text(
            'PartySong 🎉',
            style: TextStyle(color: Colors.white),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'API test',
            icon: const Icon(Icons.bug_report_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const DebugApiScreen()),
            ),
          ),
        ],
      ),
      body: songs.isEmpty
          ? const _EmptyState()
          : ListView.builder(
              padding: const EdgeInsets.only(bottom: 96, top: 4),
              itemCount: songs.length,
              itemBuilder: (context, i) {
                final s = songs[i];
                return SongTile(
                  song: s,
                  onPlay: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => PlayerScreen(song: s)),
                  ),
                  onShare: () => _share(context, ref, s),
                  onDelete: () => _confirmDelete(context, ref, s),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text(
          'New Song',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        onPressed: () {
          ref.read(draftProvider.notifier).reset();
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const DetailsFormScreen()),
          );
        },
      ),
    );
  }

  Future<void> _share(BuildContext context, WidgetRef ref, Song s) async {
    try {
      await ref.read(fileServiceProvider).share(s);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Could not share: $e')));
      }
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Song s,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete song?'),
        content: Text('"${s.title}" will be removed from this phone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) await ref.read(historyProvider.notifier).remove(s);
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🎤🪩🎶', style: TextStyle(fontSize: 56)),
            const SizedBox(height: 16),
            const Text(
              'No songs yet',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              'Tap "New Song" to make a personalised party anthem for a friend, a couple, or the whole gang.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
            ),
          ],
        ),
      ),
    );
  }
}
