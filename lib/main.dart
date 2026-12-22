import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'game/game_constants.dart';
import 'ui/game_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: GameColors.voidBlack,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const IncursionApp());
}

class IncursionApp extends StatelessWidget {
  const IncursionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'INCURSION: Rift Defense',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true).copyWith(
        scaffoldBackgroundColor: GameColors.voidBlack,
        colorScheme: const ColorScheme.dark(
          primary: GameColors.doomEmerald,
          secondary: GameColors.riftViolet,
          surface: GameColors.obsidian,
        ),
      ),
      home: const GamePage(),
    );
  }
}
