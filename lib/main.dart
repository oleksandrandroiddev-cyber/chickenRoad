import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'bootstrap/ats.dart';
import 'bootstrap/fbc.dart';
import 'bootstrap/ucc.dart';
import 'theme.dart';
import 'game/game_config.dart';
import 'game/game_controller.dart';
import 'screens/loader_screen.dart';
import 'screens/menu_screen.dart';
import 'screens/game_screen.dart';
import 'screens/game_over_screen.dart';
import 'ui/afs.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);

  final firebase = Fbc();
  await firebase.start();
  final workerEndpoint = await Ucf.rwe();

  runApp(CluckLaneApp(firebase: firebase, workerEndpoint: workerEndpoint));
}

enum AppScreen { loader, menu, game, gameover }

class CluckLaneApp extends StatelessWidget {
  const CluckLaneApp({
    this.firebase,
    this.workerEndpoint,
    this.client = const Ucc(),
    this.attributionService,
    super.key,
  });

  final Fbc? firebase;
  final String? workerEndpoint;
  final Ucc client;
  final Ats? attributionService;

  @override
  Widget build(BuildContext context) {
    final coordinator = firebase ?? Fbc.disabled();

    return MaterialApp(
      title: 'CLUCK LANE',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: Afs(
        firebase: coordinator,
        wep: workerEndpoint ?? Ucf.wep,
        client: client,
        attributionService: attributionService,
        loadingBuilder: (_) => LoaderScreen(onDone: () {}),
        localBuilder: (_, gameConfig) => RootFlow(
          initialScreen: AppScreen.menu,
          gameTuning: GameTuning.fromWorkerMap(gameConfig),
        ),
      ),
    );
  }
}

class RootFlow extends StatefulWidget {
  const RootFlow({
    super.key,
    this.initialScreen = AppScreen.loader,
    this.gameTuning = GameTuning.standard,
  });

  final AppScreen initialScreen;
  final GameTuning gameTuning;

  @override
  State<RootFlow> createState() => _RootFlowState();
}

class _RootFlowState extends State<RootFlow> {
  late AppScreen _screen;

  // Result carried into the GameOver screen.
  int _bestCrossings = 0;
  int _lastCrossings = 0;
  double _lastSpeed = 1.0;
  bool _lastWin = false;
  LoseReason _lastReason = LoseReason.none;

  @override
  void initState() {
    super.initState();
    _screen = widget.initialScreen;
  }

  void _goMenu() => setState(() => _screen = AppScreen.menu);

  void _startGame() => setState(() => _screen = AppScreen.game);

  void _onGameOver(bool win, int crossings, double speed, LoseReason reason) {
    setState(() {
      _lastWin = win;
      _lastCrossings = crossings;
      _lastSpeed = speed;
      _lastReason = reason;
      if (crossings > _bestCrossings) _bestCrossings = crossings;
      _screen = AppScreen.gameover;
    });
  }

  Widget _current() {
    switch (_screen) {
      case AppScreen.loader:
        return LoaderScreen(key: const ValueKey('loader'), onDone: _goMenu);
      case AppScreen.menu:
        return MenuScreen(
          key: const ValueKey('menu'),
          bestCrossings: _bestCrossings,
          onPlay: _startGame,
        );
      case AppScreen.game:
        return GameScreen(
          key: const ValueKey('game'),
          tuning: widget.gameTuning,
          onGameOver: _onGameOver,
        );
      case AppScreen.gameover:
        return GameOverScreen(
          key: const ValueKey('gameover'),
          win: _lastWin,
          crossings: _lastCrossings,
          speed: _lastSpeed,
          best: _bestCrossings,
          reason: _lastReason,
          onPlayAgain: _startGame,
          onMenu: _goMenu,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgDeep,
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        switchInCurve: Curves.easeOut,
        child: _current(),
      ),
    );
  }
}
