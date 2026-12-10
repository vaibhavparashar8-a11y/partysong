import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Read-only lyrics with highlighted [Section] tags.
class LyricsView extends StatelessWidget {
  const LyricsView({super.key, required this.lyrics});
  final String lyrics;

  static final _tag = RegExp(r'^\s*\[.+\]\s*$');

  @override
  Widget build(BuildContext context) {
    final lines = lyrics.split('\n');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final line in lines)
          if (_tag.hasMatch(line))
            Padding(
              padding: const EdgeInsets.only(top: 14, bottom: 4),
              child: Text(
                line.trim().toUpperCase(),
                style: const TextStyle(
                  color: Neon.pink,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  fontSize: 12.5,
                ),
              ),
            )
          else
            Text(line, style: const TextStyle(fontSize: 16, height: 1.45)),
      ],
    );
  }
}
