import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'game/iso/iso_dungeon_game.dart';
import 'models/game_stats.dart';
import 'ui/hub_screen.dart';
import 'ui/iso_hud.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  runApp(const ShadowSlayerApp());
}

class ShadowSlayerApp extends StatefulWidget {
  const ShadowSlayerApp({super.key});

  @override
  State<ShadowSlayerApp> createState() => _ShadowSlayerAppState();
}

class _ShadowSlayerAppState extends State<ShadowSlayerApp> {
  late final GameStats _stats;
  late final IsoDungeonGame _game;

  @override
  void initState() {
    super.initState();
    _stats = GameStats();
    _game = IsoDungeonGame(stats: _stats);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kader Sığınağı: İzometrik Aksiyon RPG',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            GameWidget(game: _game),
            IsoHud(game: _game, stats: _stats),
            HubScreen(
              game: _game,
              stats: _stats,
              onEnterDungeon: _game.enterDungeon,
            ),
          ],
        ),
      ),
    );
  }
}
