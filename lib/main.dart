import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'providers/service_providers.dart';
import 'services/song_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final repo = await SongRepository.open();
  runApp(
    ProviderScope(
      overrides: [songRepositoryProvider.overrideWithValue(repo)],
      child: const PartySongApp(),
    ),
  );
}
