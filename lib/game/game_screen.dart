import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:tank_game2/game/game_loop.dart';
import 'package:tank_game2/game/game_painter.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({Key? key}) : super(key: key);

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with TickerProviderStateMixin {
  late GameLoopManager gameLoopManager;
  late Ticker gameTicker;
  // Dirección de entrada actual: -1 (izquierda), 0 (ninguna), 1 (derecha)
  int _currentInputDirection = 0;

  @override
  void initState() {
    super.initState();

    // Inicializar el gestor del bucle de juego
    gameLoopManager = GameLoopManager();

    // Iniciar una nueva partida
    gameLoopManager.startNewGame();

    // Ajustar la posición del jugador cuando tengamos el tamaño real
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final size = MediaQuery.of(context).size;
      // Reiniciar la partida con las dimensiones conocidas
      gameLoopManager.missionManager.startGame(screenWidth: size.width, screenHeight: size.height);

      // POSICIONAMIENTO RÍGIDO Y CENTRADO (se inicializa una vez y no se modifica posteriormente)
      final player = gameLoopManager.missionManager.player;
      final double GROUND_Y = size.height - 100.0;

      // Fijar Y en el suelo
      player.y = GROUND_Y - player.height;

      // Fijar X en el centro visual de la pantalla UNA VEZ (no modificar después)
      player.x = (size.width / 2) - (player.width / 2);

      // Cámara en cero
      gameLoopManager.missionManager.cameraX = 0.0;

      // Dirección inicial
      player.playerDirection = 0;
    });

    // Configurar el ticker para el bucle de juego (60 FPS) — ahora mueve la cámara
    gameTicker = createTicker(_updateGameLoop);
    gameTicker.start();
  }

  @override
  void dispose() {
    gameTicker.dispose();
    super.dispose();
  }

  /// Bucle de actualización: mueve la cámara según la dirección de entrada
  void _updateGameLoop(Duration elapsed) {
    final missionManager = gameLoopManager.missionManager;
    final player = missionManager.player;

    // Actualizar la dirección del modelo (referencia)
    player.playerDirection = _currentInputDirection;

    // Mover la cámara en función de la dirección del jugador
    missionManager.cameraX += player.speed * (player.playerDirection);

    // Actualizar lógica de juego (balas, enemigos, limpieza)
    final size = MediaQuery.of(context).size;
    missionManager.updateGameLogic(screenWidth: size.width, screenHeight: size.height);

    // Redibujar
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    // Layout mínimo: CustomPaint + controles táctiles overlay
    return Scaffold(
      body: Stack(
        children: [
          // Canvas principal
          Positioned.fill(
            child: CustomPaint(
              painter: GamePainter(gameLoopManager: gameLoopManager),
              child: Container(),
            ),
          ),

          // Botón izquierda (lado inferior izquierdo)
          Positioned(
            left: 12,
            bottom: 12,
            width: 80,
            height: 80,
            child: GestureDetector(
              onLongPressStart: (_) => setState(() {
                _currentInputDirection = -1;
              }),
              onLongPressEnd: (_) => setState(() {
                _currentInputDirection = 0;
              }),
              behavior: HitTestBehavior.opaque,
              child: Container(
                decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(8)),
                child: const Center(child: Icon(Icons.arrow_left, color: Colors.white)),
              ),
            ),
          ),

          // Botón derecha (lado inferior izquierdo, a la derecha del izquierdo)
          Positioned(
            left: 104,
            bottom: 12,
            width: 80,
            height: 80,
            child: GestureDetector(
              onLongPressStart: (_) => setState(() {
                _currentInputDirection = 1;
              }),
              onLongPressEnd: (_) => setState(() {
                _currentInputDirection = 0;
              }),
              behavior: HitTestBehavior.opaque,
              child: Container(
                decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(8)),
                child: const Center(child: Icon(Icons.arrow_right, color: Colors.white)),
              ),
            ),
          ),

          // Botón disparo (lado inferior derecho)
          Positioned(
            right: 12,
            bottom: 12,
            width: 80,
            height: 80,
            child: GestureDetector(
              onTap: () => setState(() {
                gameLoopManager.missionManager.shoot();
              }),
              behavior: HitTestBehavior.opaque,
              child: Container(
                decoration: BoxDecoration(color: Colors.redAccent, borderRadius: BorderRadius.circular(8)),
                child: const Center(child: Icon(Icons.bolt, color: Colors.white)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
