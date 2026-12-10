import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/draft_provider.dart';
import '../providers/generation_provider.dart';
import '../theme.dart';
import '../widgets/neon_button.dart';
import '../widgets/rotating_messages.dart';
import 'player_screen.dart';

class GeneratingScreen extends ConsumerStatefulWidget {
  const GeneratingScreen({super.key});

  @override
  ConsumerState<GeneratingScreen> createState() => _GeneratingScreenState();
}

class _GeneratingScreenState extends ConsumerState<GeneratingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin;
  Timer? _ticker;
  Duration _elapsed = Duration.zero;

  static const _messages = [
    'Tuning the dhol… 🥁',
    'Teaching the singer to pronounce the name… 🗣️',
    'Bribing the DJ with samosas… 🥟',
    'Warming up the auto-tune… 🎛️',
    'Polishing the disco ball… 🪩',
    'Rehearsing the chorus one more time… 🎤',
    'Adding extra bass for the neighbours… 🔊',
    'Writing the dance moves… 💃',
    'Almost there, the band is on stage… 🎸',
  ];

  @override
  void initState() {
    super.initState();
    _spin = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
    Future.microtask(_start);
  }

  void _start() {
    _ticker?.cancel();
    setState(() => _elapsed = Duration.zero);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _elapsed += const Duration(seconds: 1));
    });
    final n = ref.read(generationProvider.notifier);
    n.reset();
    n.start();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _spin.dispose();
    super.dispose();
  }

  String _fmt(Duration d) =>
      '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    ref.listen(generationProvider, (prev, next) {
      if (next.phase == GenPhase.done && next.song != null) {
        _ticker?.cancel();
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => PlayerScreen(song: next.song!)),
        );
      } else if (next.phase == GenPhase.error) {
        _ticker?.cancel();
      }
    });
    final g = ref.watch(generationProvider);
    final draft = ref.watch(draftProvider);
    final failed = g.phase == GenPhase.error;

    return PopScope(
      canPop: g.phase != GenPhase.running,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Hang on, your song is still being made…'),
            ),
          );
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(failed ? 'Something went wrong' : 'Making your song'),
          automaticallyImplyLeading: g.phase != GenPhase.running,
        ),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!failed) ...[
                  AnimatedBuilder(
                    animation: _spin,
                    builder: (context, child) {
                      final pulse = 1 + 0.06 * sin(_spin.value * 2 * pi * 2);
                      return Transform.scale(
                        scale: pulse,
                        child: Transform.rotate(
                          angle: _spin.value * 2 * pi,
                          child: child,
                        ),
                      );
                    },
                    child: Container(
                      width: 180,
                      height: 180,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const SweepGradient(
                          colors: [
                            Neon.pink,
                            Neon.purple,
                            Neon.cyan,
                            Neon.lime,
                            Neon.pink,
                          ],
                        ),
                        boxShadow: Neon.glow(Neon.pink, blur: 40),
                      ),
                      child: Center(
                        child: Container(
                          width: 70,
                          height: 70,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Neon.bg,
                          ),
                          child: Center(
                            child: Text(
                              draft.style?.icon ?? '🎵',
                              style: const TextStyle(fontSize: 26),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 36),
                  const RotatingMessages(messages: _messages),
                  const SizedBox(height: 20),
                  const LinearProgressIndicator(color: Neon.cyan),
                  const SizedBox(height: 12),
                  Text(
                    '${_fmt(_elapsed)} elapsed · usually 1–3 minutes',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.6),
                    ),
                  ),
                  if (g.status.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      g.status,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Neon.lime, fontSize: 12.5),
                    ),
                  ],
                  if (_elapsed > const Duration(minutes: 3)) ...[
                    const SizedBox(height: 8),
                    const Text(
                      'Taking longer than usual. Free endpoints can be slow at busy times, hang tight.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ] else ...[
                  const Text('😵‍💫', style: TextStyle(fontSize: 64)),
                  const SizedBox(height: 16),
                  Text(
                    g.error ?? 'Unknown error',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16),
                  ),
                  const SizedBox(height: 24),
                  NeonButton(
                    label: 'Retry',
                    icon: Icons.refresh,
                    onPressed: _start,
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Back'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
