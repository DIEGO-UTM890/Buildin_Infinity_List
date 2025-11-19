import 'package:tank_game2/game/game_state.dart';
import 'package:tank_game2/models/player_model.dart';
import 'package:tank_game2/models/enemy_model.dart';
import 'package:tank_game2/data/tank_data.dart';
import 'package:tank_game2/game/game_logic.dart';
import 'package:flutter/material.dart';
import 'dart:math';

/// Gestor de misiones que controla el estado del juego y del jugador
class MissionManager {
  late PlayerModel player;
  GameState gameState;
  int score;
  int enemiesKilled;
  int difficultyLevel;
  double cameraX = 0.0;
  late Map<int, Map<String, dynamic>> playerInventory;
  int spawnTimer;
  int maxSpawnInterval;
  late List<EnemyModel> enemies;
  late List<BulletModel> playerBullets;
  late List<EnemyBulletModel> enemyBullets;
  int crystals;
  late List<DebugSquare> debugSquares;

  MissionManager({
    PlayerModel? player,
    this.gameState = GameState.menu,
    this.score = 0,
    this.enemiesKilled = 0,
    this.difficultyLevel = 1,
    Map<int, Map<String, dynamic>>? playerInventory,
    this.spawnTimer = 0,
    this.maxSpawnInterval = 180,
    List<EnemyModel>? enemies,
    List<BulletModel>? playerBullets,
    List<EnemyBulletModel>? enemyBullets,
    this.crystals = 0,
  }) {
    this.player = player ?? PlayerModel();
    this.playerInventory = playerInventory ?? _initializeDefaultInventory();
    this.enemies = enemies ?? [];
    this.playerBullets = playerBullets ?? [];
    this.enemyBullets = enemyBullets ?? [];

    // Inicializar cuadrados de depuración
    debugSquares = [
      DebugSquare(x: 900, y: 460, speed: 1.0, color: Colors.red, width: this.player.width, height: this.player.height),
      DebugSquare(x: 1000, y: 460, speed: 2.5, color: Colors.green, width: this.player.width, height: this.player.height),
      DebugSquare(x: 1100, y: 460, speed: 4.0, color: Colors.blue, width: this.player.width, height: this.player.height),
    ];
  }

  /// Crea una bala del jugador y la añade a la lista de balas
  /// Usa la dirección actual del jugador; si es 0 usa 1 por defecto
  void spawnPlayerBullet() {
    final dir = player.playerDirection == 0 ? 1 : player.playerDirection;
    final bullet = BulletModel(
      x: player.x + player.width,
      // Posicionar la bala en el centro vertical del tanque para que salga del cañón
      y: player.y + player.height / 2,
      vx: dir * 8,
      vy: 0,
      damage: player.damage,
      size: 4,
      isMissile: false,
    );
    playerBullets.add(bullet);
  }

  /// Alias público para disparar desde la UI
  void shoot() {
    // Disparar solo si el cooldown permite
    if (player.fireRate <= 0) {
      // Crear la bala explícitamente y asegurarnos de añadirla a la lista
      final dir = player.playerDirection == 0 ? 1 : player.playerDirection;
      // La X de la bala debe considerar la cámara para nacer donde el jugador es visible
      final playerVisibleX = cameraX + (800 / 2); // 800 es el ancho de la pantalla
      final bulletSize = 6.0; // radio de la bala
      final bullet = BulletModel(
        x: playerVisibleX, // Nace en el centro visible del jugador
        y: player.y + (player.height / 2) - (bulletSize / 2), // Centrada verticalmente en el tanque
        vx: dir * 8,
        vy: 0,
        damage: player.damage,
        size: bulletSize,
        isMissile: false,
      );

      // Añadir a la lista de balas del jugador para que existan en el mundo
      playerBullets.add(bullet);

      // Reiniciar cooldown de disparo (ej. 10 frames)
      player.fireRate = 10;
    }
  }

  /// Inicializa el inventario por defecto con el tanque Escorpión
  static Map<int, Map<String, dynamic>> _initializeDefaultInventory() {
    return {
      1: {
        'equipped': true,
        'tankIndex': 0, // Escorpión
        'currentHp': 100,
        'currentShield': 50,
        'upgrades': {},
      },
    };
  }

  /// Inicia una nueva misión
  /// 
  /// 1. Establece el estado a [GameState.playing]
  /// 2. Reinicia score, enemiesKilled y difficultyLevel
  /// 3. Carga las estadísticas del tanque equipado desde el inventario
  void startGame({double screenWidth = 800.0, double screenHeight = 600.0}) {
    gameState = GameState.playing;
    score = 0;
    enemiesKilled = 0;
    difficultyLevel = 1;

    // Buscar el tanque equipado en el inventario
    int equippedTankId = 1; // ID por defecto para el prototipo
    for (var entry in playerInventory.entries) {
      if (entry.value['equipped'] == true) {
        equippedTankId = entry.key;
        break;
      }
    }

    // Obtener los datos del tanque equipado
    final tankData = playerInventory[equippedTankId];
    if (tankData != null) {
      final tankIndex = tankData['tankIndex'] as int;
      if (tankIndex >= 0 && tankIndex < TANK_MODELS.length) {
        final baseTankStats = TANK_MODELS[tankIndex];

        // Actualizar las propiedades del jugador con las estadísticas del tanque
        player.maxHp = baseTankStats['baseHP'].toDouble();
        player.hp = baseTankStats['baseHP'].toDouble();
        player.maxShield = baseTankStats['baseShield'].toDouble();
        player.shield = baseTankStats['baseShield'].toDouble();
        player.speed = baseTankStats['baseSpeed'].toDouble();
        player.fireRate = baseTankStats['baseFireRate'].toDouble();
        player.damage = baseTankStats['baseDamage'].toDouble();
        player.maxAbilityCooldown = baseTankStats['baseAbilityCooldown'] as int;
        player.maxMissileCooldown = baseTankStats['baseMissileCooldown'] as int;

        // Inicializar posición y contadores
        // Posición X inicial centrada en la pantalla visible
        player.x = (screenWidth / 2) - (player.width / 2);
        // Posición Y justo por encima del suelo (GROUND_Y = screenHeight - 100)
        player.y = (screenHeight - 100.0) - player.height;
        // Inicializar la cámara centrada en el jugador
        cameraX = (player.x - (screenWidth / 2)).clamp(0.0, double.infinity);
        player.abilityCooldown = 0;
        player.isAbilityActive = false;
        player.abilityTimer = 0;
        player.missileCooldown = 0;
        player.lastHitTimer = 0;
        player.playerDirection = 0;
      }
    }
  }

  /// Helper para activar la habilidad del jugador desde el MissionManager
  void activatePlayerAbility() {
    activateAbility(player);
  }

  /// Termina la misión actual
  /// 
  /// 1. Establece el estado a [GameState.gameOver]
  /// 2. Guarda el estado actual del jugador en el inventario
  void endGame() {
    gameState = GameState.gameOver;

    // Guardar el estado actual del jugador en el inventario
    int equippedTankId = 1;
    for (var entry in playerInventory.entries) {
      if (entry.value['equipped'] == true) {
        equippedTankId = entry.key;
        break;
      }
    }

    if (playerInventory.containsKey(equippedTankId)) {
      playerInventory[equippedTankId]!['currentHp'] = player.hp;
      playerInventory[equippedTankId]!['currentShield'] = player.shield;
    }
  }

  /// Actualiza el nivel de dificultad según la puntuación
  /// 
  /// difficultyLevel = (score / 500).floor() + 1
  void updateDifficulty() {
    difficultyLevel = (score / 500).floor() + 1;
  }

  /// Añade puntos y actualiza la dificultad
  void addScore(int points) {
    score += points;
    updateDifficulty();
  }

  /// Incrementa el contador de enemigos derrotados
  void incrementEnemiesKilled() {
    enemiesKilled++;
  }

  /// Reinicia la misión sin cambiar el inventario
  void restartGame() {
    startGame();
  }

  /// Obtiene el tanque equipado actual
  Map<String, dynamic>? getEquippedTank() {
    for (var entry in playerInventory.entries) {
      if (entry.value['equipped'] == true) {
        return entry.value;
      }
    }
    return null;
  }

  /// Obtiene las estadísticas del tanque por su índice
  Map<String, dynamic>? getTankStats(int tankIndex) {
    if (tankIndex >= 0 && tankIndex < TANK_MODELS.length) {
      return TANK_MODELS[tankIndex];
    }
    return null;
  }

  /// Obtiene el multiplicador de dificultad actual
  double getDifficultyMultiplier() {
    return 1.0 + (difficultyLevel - 1) * 0.2; // +20% por nivel de dificultad
  }

  /// Actualiza la lógica de spawn de enemigos
  /// 
  /// - Reduce el temporizador de spawn
  /// - Genera enemigos cuando el temporizador llega a 0
  /// - Ajusta la cadencia de spawn según el nivel de dificultad
  /// - Retorna una lista de enemigos recién creados
  /// Gestiona la lógica de aparición de enemigos
  void spawnEnemies({required double screenWidth}) {
    // Reducir temporizador de spawn
    if (spawnTimer > 0) {
      spawnTimer--;
      return;
    }

    // Es hora de generar un nuevo enemigo, reiniciar temporizador
    updateSpawnInterval();
    spawnTimer = maxSpawnInterval;

    final random = Random();
    final randomEnemyType = random.nextInt(3); // Tipos 0, 1, 2
    final newEnemy = createEnemy(
      randomEnemyType,
      difficultyLevel,
      playerY: player.y,
    );

    // Posicionar al enemigo fuera de la pantalla, a la derecha, para que se mueva hacia la izquierda
    newEnemy.x = cameraX + screenWidth + 50; // 50px de margen
    newEnemy.direction = -1; // Moverse hacia la izquierda

    enemies.add(newEnemy);
  }

  /// Actualiza el intervalo máximo de spawn según la dificultad
  /// 
  /// Base: 180 frames, reduce 5 frames por nivel
  void updateSpawnInterval() {
    maxSpawnInterval = (180 - (difficultyLevel - 1) * 5).clamp(60, 180);
  }

  /// Procesa toda la lógica de combate del juego
  /// 
  /// - Detecta colisiones entre balas del jugador y enemigos
  /// - Detecta colisiones entre balas enemigas y el jugador
  /// - Detecta contacto directo entre jugador y enemigos
  void processCombat() {
    // Lista de índices para eliminar (trabajar hacia atrás para evitar problemas de índice)
    List<int> bulletsToRemove = [];
    List<int> enemiesToRemove = [];
    List<int> enemyBulletsToRemove = [];

    // Processar colisiones entre balas del jugador y enemigos
    for (int i = 0; i < playerBullets.length; i++) {
      final bullet = playerBullets[i];

      for (int j = 0; j < enemies.length; j++) {
        final enemy = enemies[j];

        if (checkBulletHit(bullet, enemy)) {
          // Aplicar daño al enemigo
          enemy.takeDamage(bullet.damage);

          // Marcar bala para eliminación
          if (!bulletsToRemove.contains(i)) {
            bulletsToRemove.add(i);
          }

          // Si el enemigo muere
          if (enemy.hp <= 0) {
            // Añadir puntos
            addScore(enemy.points);

            // Incrementar contador de enemigos eliminados
            incrementEnemiesKilled();

            // Marcar enemigo para eliminación
            if (!enemiesToRemove.contains(j)) {
              enemiesToRemove.add(j);
            }
          }

          break; // Una bala solo golpea un enemigo
        }
      }
    }

    // Processar colisiones entre balas enemigas y el jugador
    for (int i = 0; i < enemyBullets.length; i++) {
      final bullet = enemyBullets[i];

      // Detectar colisión con el jugador
      const playerWidth = 30.0;
      const playerHeight = 30.0;

      if (bullet.x < player.x + playerWidth &&
          bullet.x + bullet.size * 2 > player.x &&
          bullet.y < player.y + playerHeight &&
          bullet.y + bullet.size * 2 > player.y) {
        // Colisión detectada
        playerTakeDamage(player, bullet.damage);
        enemyBulletsToRemove.add(i);
      }
    }

    // Processar contacto directo entre jugador y enemigos
    for (int i = 0; i < enemies.length; i++) {
      final enemy = enemies[i];

      if (checkEnemyContact(player, enemy)) {
        // Aplicar daño al jugador por contacto
        playerTakeDamage(player, enemy.damage);

        // Marcar enemigo para eliminación
        if (!enemiesToRemove.contains(i)) {
          enemiesToRemove.add(i);
        }

        // Lógica de crystal drop
        final random = Random();
        if (random.nextDouble() < enemy.crystalDropChance) {
          crystals++;
        }

        // Verificar si el jugador muere
        if (player.hp <= 0) {
          endGame();
          return;
        }
      }
    }

    // Eliminar balas y enemigos (en orden inverso para no afectar los índices)
    bulletsToRemove.sort((a, b) => b.compareTo(a));
    for (final index in bulletsToRemove) {
      if (index < playerBullets.length) {
        playerBullets.removeAt(index);
      }
    }

    enemyBulletsToRemove.sort((a, b) => b.compareTo(a));
    for (final index in enemyBulletsToRemove) {
      if (index < enemyBullets.length) {
        enemyBullets.removeAt(index);
      }
    }

    enemiesToRemove.sort((a, b) => b.compareTo(a));
    for (final index in enemiesToRemove) {
      if (index < enemies.length) {
        enemies.removeAt(index);
      }
    }
  }

  /// Limpia entidades (balas y enemigos) que están fuera de pantalla o muertos
  /// 
  /// - Elimina balas fuera de los límites visibles
  /// - Elimina enemigos fuera de los límites visibles
  /// - Elimina enemigos con hp <= 0
  void cleanupEntities({double screenWidth = 800, double screenHeight = 600}) {
    const double WORLD_WIDTH = 5000.0; // Ancho total del mundo del juego

    // Eliminar balas del jugador fuera de los límites del MUNDO
    playerBullets.removeWhere((bullet) {
      return bullet.x < -bullet.size ||
          bullet.x > WORLD_WIDTH + bullet.size || // Usar WORLD_WIDTH
          bullet.y < -bullet.size ||
          bullet.y > screenHeight + bullet.size;
    });

    // Eliminar balas enemigas fuera de pantalla
    enemyBullets.removeWhere((bullet) {
      return bullet.x < -bullet.size ||
          bullet.x > screenWidth + bullet.size ||
          bullet.y < -bullet.size ||
          bullet.y > screenHeight + bullet.size;
    });

    // Eliminar enemigos fuera de pantalla o muertos
    enemies.removeWhere((enemy) {
      return enemy.hp <= 0 ||
          enemy.x < -enemy.size ||
          enemy.x > screenWidth + enemy.size ||
          enemy.y < -enemy.size ||
          enemy.y > screenHeight + enemy.size;
    });
  }





  void updateDebugSquares({required double screenWidth}) {
    final playerVisibleX = cameraX + (screenWidth / 2);
    for (var square in debugSquares) {
      if (square.x > playerVisibleX) {
        square.x -= square.speed;
      } else {
        square.x += square.speed;
      }
    }
  }

  /// Ejecuta el ciclo completo de lógica del juego
  /// 
  /// Secuencia de actualización:
  /// a. Actualizar Timers del Jugador
  /// b. Actualizar Movimiento de Balas
  /// c. Actualizar Lógica de Spawn de Enemigos
  /// d. Actualizar Movimiento de Enemigos
  /// e. Procesar Combate y Colisiones
  /// f. Limpieza de Entidades
  /// g. Verificar Fin de Juego
  void updateGameLogic({double screenWidth = 800.0, double screenHeight = 600.0}) {
    if (gameState != GameState.playing) {
      return;
    }

    // a. Actualizar Timers del Jugador
    updatePlayerTimers(player);

    // Actualizar cuadrados de depuración
    updateDebugSquares(screenWidth: screenWidth);

    // b. Actualizar Movimiento de Balas (player y enemigas)
    for (int i = 0; i < playerBullets.length; i++) {
      playerBullets[i].update();
    }
    for (int i = 0; i < enemyBullets.length; i++) {
      enemyBullets[i].update();
    }

    // c. Actualizar Lógica de Spawn de Enemigos
    spawnEnemies(screenWidth: screenWidth);

    // d. Actualizar Movimiento de Enemigos
    final playerVisibleX = cameraX + (screenWidth / 2);
    for (var enemy in enemies) {
      final bulletsFired = updateEnemy(enemy);
      enemyBullets.addAll(bulletsFired);
    }

    // e. Procesar Combate y Colisiones
    processCombat();

    // f. Limpieza de Entidades (usar los límites de pantalla actuales)
    cleanupEntities(screenWidth: screenWidth, screenHeight: screenHeight);

    // g. Verificar Fin de Juego
    if (player.hp <= 0) {
      endGame();
    }
  }
}

/// Clase simple para representar un cuadrado de depuración
class DebugSquare {
  double x;
  double y;
  double speed;
  Color color;
  double width;
  double height;

  DebugSquare({
    required this.x,
    required this.y,
    required this.speed,
    required this.color,
    required this.width,
    required this.height,
  });
}




