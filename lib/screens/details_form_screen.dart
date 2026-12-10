import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/song_request.dart';
import '../providers/draft_provider.dart';
import '../widgets/neon_button.dart';
import 'genre_picker_screen.dart';

class DetailsFormScreen extends ConsumerStatefulWidget {
  const DetailsFormScreen({super.key});

  @override
  ConsumerState<DetailsFormScreen> createState() => _DetailsFormScreenState();
}

class _DetailsFormScreenState extends ConsumerState<DetailsFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late SongRequest _r;
  late final TextEditingController _names;
  late final TextEditingController _pronounce;
  late final TextEditingController _relationship;
  late final TextEditingController _memories;
  late final TextEditingController _avoid;

  static const _relationshipSuggestions = [
    'friend',
    'best friend',
    'wife',
    'husband',
    'brother',
    'sister',
    'colleague',
    'boss',
    'mom',
    'dad',
    'cousin',
    'roommate',
  ];

  @override
  void initState() {
    super.initState();
    _r = ref.read(draftProvider).request;
    _names = TextEditingController(text: _r.names);
    _pronounce = TextEditingController(text: _r.pronunciation);
    _relationship = TextEditingController(text: _r.relationship);
    _memories = TextEditingController(text: _r.memories);
    _avoid = TextEditingController(text: _r.avoid);
  }

  @override
  void dispose() {
    for (final c in [_names, _pronounce, _relationship, _memories, _avoid]) {
      c.dispose();
    }
    super.dispose();
  }

  String get _nameLabel => switch (_r.songFor) {
    SongFor.person => 'Name',
    SongFor.couple => 'Names (e.g. Riya & Karan)',
    SongFor.group => 'Group or names (e.g. The Office Gang)',
    SongFor.place => 'Place name (e.g. Goa, our new flat)',
    SongFor.occasion => 'What are we celebrating?',
  };

  void _next() {
    if (!_formKey.currentState!.validate()) return;
    final r = _r.copyWith(
      names: _names.text.trim(),
      pronunciation: _pronounce.text.trim(),
      relationship: _relationship.text.trim(),
      memories: _memories.text.trim(),
      avoid: _avoid.text.trim(),
    );
    ref.read(draftProvider.notifier).setRequest(r);
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const GenrePickerScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Who is it for?')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
          children: [
            const SectionLabel('Song is for'),
            _chips<SongFor>(
              SongFor.values,
              _r.songFor,
              (v) => '${v.icon} ${v.label}',
              (v) => setState(() => _r = _r.copyWith(songFor: v)),
            ),
            const SectionLabel('Name'),
            TextFormField(
              controller: _names,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: _nameLabel),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Please enter a name'
                  : null,
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _pronounce,
              decoration: const InputDecoration(
                labelText: 'How to pronounce it (optional)',
                hintText: 'Phonetic spelling, e.g. Vy-bhav',
              ),
            ),
            const SectionLabel('Occasion'),
            _chips<Occasion>(
              Occasion.values,
              _r.occasion,
              (v) => v.label,
              (v) => setState(() => _r = _r.copyWith(occasion: v)),
            ),
            const SectionLabel('Relationship'),
            TextFormField(
              controller: _relationship,
              decoration: const InputDecoration(
                labelText: 'Relationship',
                hintText: 'friend, wife, brother…',
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: -6,
              children: [
                for (final s in _relationshipSuggestions)
                  ActionChip(
                    label: Text(s, style: const TextStyle(fontSize: 12)),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => setState(() => _relationship.text = s),
                  ),
              ],
            ),
            const SectionLabel('Memories, traits, inside jokes'),
            TextFormField(
              controller: _memories,
              minLines: 4,
              maxLines: 8,
              decoration: const InputDecoration(
                hintText: 'One per line, 3–5 points, e.g.\nAlways 30 minutes late\nMakes the best chai\nThat Goa trip in 2019',
              ),
            ),
            const SectionLabel('Things to avoid (optional)'),
            TextFormField(
              controller: _avoid,
              maxLines: 2,
              decoration: const InputDecoration(
                hintText: 'Topics or words to keep out of the song',
              ),
            ),
            const SectionLabel('Language'),
            _chips<SongLanguage>(
              SongLanguage.values,
              _r.language,
              (v) => v.label,
              (v) => setState(() => _r = _r.copyWith(language: v)),
            ),
            const SectionLabel('Vocal'),
            _chips<Vocal>(
              Vocal.values,
              _r.vocal,
              (v) => v.label,
              (v) => setState(() => _r = _r.copyWith(vocal: v)),
            ),
            const SectionLabel('Mood'),
            _chips<Mood>(
              Mood.values,
              _r.mood,
              (v) => '${v.icon} ${v.label}',
              (v) => setState(() => _r = _r.copyWith(mood: v)),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(16),
        child: NeonButton(
          label: 'Next: pick a genre',
          icon: Icons.arrow_forward,
          onPressed: _next,
        ),
      ),
    );
  }

  Widget _chips<T>(
    List<T> values,
    T selected,
    String Function(T) label,
    ValueChanged<T> onTap,
  ) {
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        for (final v in values)
          ChoiceChip(
            label: Text(label(v)),
            selected: v == selected,
            showCheckmark: false,
            onSelected: (_) => onTap(v),
          ),
      ],
    );
  }
}
