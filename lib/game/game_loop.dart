import 'package:tank_game2/game/game_state.dart';
import 'package:tank_game2/game/mission_manager.dart';
import 'package:tank_game2/game/game_logic.dart';
import 'package:tank_game2/models/player_model.dart';
import 'dart:math';

/// Gestor principal del bucle de juego
class GameLoopManager {
  late MissionManager missionManager;
  GameState gameState = GameState.menu;
  late PlayerModel player;

  // Control de entrada (simulado para este ejemplo)
  double playerMoveDirection = 0; // -1, 0, 1
  bool shouldShoot = false;
  bool shouldActivateAbility = false;
  bool shouldLaunchMissile = false;

  // Dimensiones de pantalla
  static const double screenWidth = 800;
  static const double screenHeight = 600;

  GameLoopManager() {
    player = PlayerModel();
    missionManager = MissionManager(player: player);
  }

  /// Actualiza la entrada del jugador (en un juego real, vendría de input events)
  void handleInput({
    double moveDirection = 0,
    bool shoot = false,
    bool ability = false,
    bool missile = false,
  }) {
    playerMoveDirection = moveDirection.clamp(-1, 1);
    shouldShoot = shoot;
    shouldActivateAbility = ability;
    shouldLaunchMissile = missile;
  }

  /// Procesa el movimiento del jugador según la entrada
  void _processPlayerMovement() {
    if (playerMoveDirection != 0) {
      player.x += player.speed * playerMoveDirection;

      // Actualizar dirección del jugador
      if (playerMoveDirection > 0) {
        player.playerDirection = 1;
      } else if (playerMoveDirection < 0) {
        player.playerDirection = -1;
      }

      // Limitar posición a los límites de pantalla
      player.x = player.x.clamp(0, screenWidth - 30);
    }
  }

  /// Procesa los disparos del jugador
  void _processPlayerShooting() {
    if (shouldShoot && player.fireRate <= 0) {
      // Crear bala del jugador
      final bullet = BulletModel(
        x: player.x + 15, // Centro del jugador
        y: player.y,
        vx: player.playerDirection * 7, // Velocidad según dirección
        vy: 0,
        damage: player.damage,
        size: 4,
        isMissile: false,
      );

      missionManager.playerBullets.add(bullet);

      // Reiniciar temporizador de disparo
      player.fireRate = 10; // Cooldown de 10 frames
    }
    shouldShoot = false;
  }

  /// Procesa la habilidad defensiva del jugador
  void _processAbility() {
    if (shouldActivateAbility) {
      activateAbility(player);
    }
    shouldActivateAbility = false;
  }

  /// Procesa el lanzamiento de misiles
  void _processMissile() {
    if (shouldLaunchMissile) {
      final missile = launchMissile(player);
      if (missile != null) {
        missionManager.playerBullets.add(missile);
      }
    }
    shouldLaunchMissile = false;
  }

  /// Actualiza posiciones de todas las balas
  void _updateBullets() {
    // Actualizar balas del jugador
    for (var bullet in missionManager.playerBullets) {
      bullet.update();
    }

    // Actualizar balas enemigas
    for (var bullet in missionManager.enemyBullets) {
      bullet.update();
    }
  }

  /// Actualiza a todos los enemigos
  void _updateEnemies() {
    for (var enemy in missionManager.enemies) {
      final bulletsFired = updateEnemy(enemy);

      // Agregar las balas disparadas por este enemigo
      missionManager.enemyBullets.addAll(bulletsFired);
    }
  }



  /// Bucle principal del juego
  void gameLoop(double deltaTime) {
    switch (missionManager.gameState) {
      case GameState.menu:
        _handleMenuState();
        break;

      case GameState.playing:
        _handlePlayingState();
        break;

      case GameState.gameOver:
        _handleGameOverState();
        break;

      case GameState.storeScreen:
        _handleStoreScreen();
        break;

      case GameState.hangarScreen:
        _handleHangarScreen();
        break;
    }
  }

  /// Maneja la lógica del estado MENU
  void _handleMenuState() {
    // En un juego real, aquí se dibujaría el menú y se esperaría entrada
    // Por ahora, solo mostramos que el juego está en menu
  }

  /// Maneja la lógica del estado PLAYING (el bucle principal de juego)
  void _handlePlayingState() {
    // 1. PROCESAR ENTRADA DEL JUGADOR
    _processPlayerMovement();
    _processPlayerShooting();
    _processAbility();
    _processMissile();

    // 2. ACTUALIZAR TIMERS Y COOLDOWNS
    updatePlayerTimers(player);

    // 3. ACTUALIZAR POSICIONES Y LÓGICA
    _updateBullets();
    _updateEnemies();

    // 4. ACTUALIZAR DIFICULTAD Y SPAWN
    missionManager.updateDifficulty();
    missionManager.spawnEnemies(screenWidth: screenWidth);

    // 5. PROCESAR COMBATE
    missionManager.processCombat();

    // 6. LIMPIAR ENTIDADES FUERA DE PANTALLA O MUERTAS
    missionManager.cleanupEntities(
      screenWidth: screenWidth,
      screenHeight: screenHeight,
    );

    // 7. VERIFICAR DERROTA
    if (player.hp <= 0) {
      missionManager.endGame();
    }
  }

  /// Maneja la lógica del estado GAME_OVER
  void _handleGameOverState() {
    // En un juego real, aquí se mostraría la pantalla de game over
    // y se esperaría entrada para reiniciar o volver al menú
  }

  /// Maneja la tienda
  void _handleStoreScreen() {
    // Lógica para comprar mejoras con cristales
  }

  /// Maneja el hangar de selección de tanques
  void _handleHangarScreen() {
    // Lógica para seleccionar tanque
  }

  /// Inicia una nueva partida
  void startNewGame() {
    missionManager.startGame();
  }

  /// Reinicia la partida actual
  void restartGame() {
    missionManager.restartGame();
  }

  /// Vuelve al menú principal
  void returnToMenu() {
    missionManager.gameState = GameState.menu;
    missionManager.enemies.clear();
    missionManager.playerBullets.clear();
    missionManager.enemyBullets.clear();
  }

  /// Obtiene información del estado actual para renderizado
  Map<String, dynamic> getGameState() {
    return {
      'gameState': missionManager.gameState,
      'playerHp': player.hp,
      'playerMaxHp': player.maxHp,
      'playerShield': player.shield,
      'playerMaxShield': player.maxShield,
      'playerX': player.x,
      'playerY': player.y,
      'score': missionManager.score,
      'enemiesKilled': missionManager.enemiesKilled,
      'difficultyLevel': missionManager.difficultyLevel,
      'crystals': missionManager.crystals,
      'enemies': missionManager.enemies,
      'playerBullets': missionManager.playerBullets,
      'enemyBullets': missionManager.enemyBullets,
    };
  }

  /// Obtiene las estadísticas del tanque actual
  Map<String, dynamic>? getCurrentTankStats() {
    return missionManager.getEquippedTank();
  }
}
