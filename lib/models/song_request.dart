/// Everything the user typed on the details form.
enum SongFor {
  person('Person', '🧑'),
  couple('Couple', '💑'),
  group('Group', '👯'),
  place('Place', '🏠'),
  occasion('Occasion', '🎉');

  const SongFor(this.label, this.icon);
  final String label;
  final String icon;
}

enum Occasion {
  birthday('Birthday'),
  anniversary('Anniversary'),
  wedding('Wedding'),
  farewell('Farewell'),
  houseParty('House party'),
  festival('Festival'),
  justForFun('Just for fun'),
  roast('Roast (friendly)');

  const Occasion(this.label);
  final String label;
}

enum SongLanguage {
  hindi('Hindi', 'Hindi, written in Devanagari script'),
  english('English', 'English'),
  hinglish(
    'Hinglish',
    'Hinglish: Hindi words written in Roman (Latin) script, freely mixed with English words and phrases',
  ),
  punjabi('Punjabi', 'Punjabi, written in Gurmukhi script');

  const SongLanguage(this.label, this.promptName);
  final String label;
  final String promptName;
}

enum Vocal {
  male('Male', 'solo male lead vocal'),
  female('Female', 'solo female lead vocal'),
  duet(
    'Duet',
    'male and female duet, trading lines and singing the chorus together',
  ),
  chorus('Group chorus', 'group chorus of mixed voices, singalong gang vocals');

  const Vocal(this.label, this.promptText);
  final String label;
  final String promptText;
}

enum Mood {
  happy('Happy', '😄'),
  romantic('Romantic', '💖'),
  funny('Funny', '🤪'),
  emotional('Emotional', '🥹'),
  hype('Hype', '🔥');

  const Mood(this.label, this.icon);
  final String label;
  final String icon;
}

T _byName<T extends Enum>(List<T> values, Object? name, T fallback) =>
    values.firstWhere((v) => v.name == name, orElse: () => fallback);

class SongRequest {
  const SongRequest({
    this.songFor = SongFor.person,
    this.names = '',
    this.pronunciation = '',
    this.occasion = Occasion.birthday,
    this.relationship = '',
    this.memories = '',
    this.avoid = '',
    this.language = SongLanguage.hinglish,
    this.vocal = Vocal.male,
    this.mood = Mood.happy,
  });

  final SongFor songFor;
  final String names;
  final String pronunciation;
  final Occasion occasion;
  final String relationship;
  final String memories;
  final String avoid;
  final SongLanguage language;
  final Vocal vocal;
  final Mood mood;

  /// The name as it should be sung.
  String get sungName =>
      pronunciation.trim().isNotEmpty ? pronunciation.trim() : names.trim();

  SongRequest copyWith({
    SongFor? songFor,
    String? names,
    String? pronunciation,
    Occasion? occasion,
    String? relationship,
    String? memories,
    String? avoid,
    SongLanguage? language,
    Vocal? vocal,
    Mood? mood,
  }) => SongRequest(
    songFor: songFor ?? this.songFor,
    names: names ?? this.names,
    pronunciation: pronunciation ?? this.pronunciation,
    occasion: occasion ?? this.occasion,
    relationship: relationship ?? this.relationship,
    memories: memories ?? this.memories,
    avoid: avoid ?? this.avoid,
    language: language ?? this.language,
    vocal: vocal ?? this.vocal,
    mood: mood ?? this.mood,
  );

  Map<String, dynamic> toJson() => {
    'songFor': songFor.name,
    'names': names,
    'pronunciation': pronunciation,
    'occasion': occasion.name,
    'relationship': relationship,
    'memories': memories,
    'avoid': avoid,
    'language': language.name,
    'vocal': vocal.name,
    'mood': mood.name,
  };

  factory SongRequest.fromJson(Map<String, dynamic> j) => SongRequest(
    songFor: _byName(SongFor.values, j['songFor'], SongFor.person),
    names: j['names'] as String? ?? '',
    pronunciation: j['pronunciation'] as String? ?? '',
    occasion: _byName(Occasion.values, j['occasion'], Occasion.birthday),
    relationship: j['relationship'] as String? ?? '',
    memories: j['memories'] as String? ?? '',
    avoid: j['avoid'] as String? ?? '',
    language: _byName(
      SongLanguage.values,
      j['language'],
      SongLanguage.hinglish,
    ),
    vocal: _byName(Vocal.values, j['vocal'], Vocal.male),
    mood: _byName(Mood.values, j['mood'], Mood.happy),
  );
}
