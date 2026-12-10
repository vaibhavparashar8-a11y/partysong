import 'package:material_ui/material_ui.dart';

import 'screens/home_screen.dart';
import 'theme.dart';

class PartySongApp extends StatelessWidget {
  const PartySongApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PartySong',
      debugShowCheckedModeBanner: false,
      theme: buildPartyTheme(),
      darkTheme: buildPartyTheme(),
      themeMode: ThemeMode.dark,
      home: const HomeScreen(),
    );
  }
}
