import 'package:tank_game2/models/player_model.dart';
import 'package:tank_game2/models/enemy_model.dart';
import 'package:tank_game2/data/enemy_data.dart';
import 'dart:math';

/// Aplica daño al jugador con lógica de escudo y habilidad
/// 
/// Si [player.isAbilityActive] es verdadero, no aplica daño.
/// El daño se aplica primero al escudo, luego al HP.
void playerTakeDamage(PlayerModel player, double damage) {
  // Si la habilidad está activa, el jugador es inmune
  if (player.isAbilityActive) {
    return;
  }

  // Reinicia el contador de último golpe (para regeneración de escudo)
  player.lastHitTimer = 180; // 3 segundos a 60 FPS

  // Aplica daño primero al escudo
  if (player.shield > 0) {
    if (player.shield >= damage) {
      // Todo el daño se absorbe con el escudo
      player.shield -= damage;
    } else {
      // El escudo se agota y el daño restante va al HP
      double remainingDamage = damage - player.shield;
      player.shield = 0;
      player.hp -= remainingDamage;
    }
  } else {
    // No hay escudo, el daño va directo al HP
    player.hp -= damage;
  }

  // Asegurar que los valores nunca sean negativos
  if (player.hp < 0) player.hp = 0;
  if (player.shield < 0) player.shield = 0;
}

/// Actualiza todos los timers y cooldowns del jugador
/// 
/// Reduce contadores, regenera escudo y gestiona la habilidad activa
void updatePlayerTimers(PlayerModel player) {
  // Reducir contadores de cooldown y timers
  if (player.fireRate > 0) player.fireRate--;
  if (player.abilityCooldown > 0) player.abilityCooldown--;
  if (player.missileCooldown > 0) player.missileCooldown--;
  if (player.abilityTimer > 0) player.abilityTimer--;
  if (player.lastHitTimer > 0) player.lastHitTimer--;

  // Regeneración de escudo (solo si pasó tiempo desde el último golpe)
  if (player.lastHitTimer <= 0 && player.shield < player.maxShield) {
    player.shield += 0.5; // 0.5 por frame a 60 FPS
    if (player.shield > player.maxShield) {
      player.shield = player.maxShield;
    }
  }

  // Gestionar habilidad activa de escudo
  if (player.isAbilityActive) {
    if (player.abilityTimer <= 0) {
      player.isAbilityActive = false;
    }
  }
}

/// Activa la habilidad de escudo del jugador si está disponible
/// 
/// Solo funciona si [player.abilityCooldown] es 0.
/// Establece la duración del escudo en 120 frames (2 segundos).
void activateAbility(PlayerModel player) {
  if (player.abilityCooldown == 0) {
    player.isAbilityActive = true;
    player.abilityTimer = 120; // 2 segundos a 60 FPS
    player.abilityCooldown = player.maxAbilityCooldown;
  }
}

/// Lanza un misil si está disponible
/// 
/// Solo se permite si [player.missileCooldown] es 0.
/// El daño del misil es [player.damage * 3].
/// Retorna null si el misil no se puede lanzar.
BulletModel? launchMissile(PlayerModel player) {
  if (player.missileCooldown > 0) {
    return null;
  }

  // Crear y lanzar el misil
  player.missileCooldown = player.maxMissileCooldown;

  return BulletModel(
    x: player.x,
    y: player.y,
    vx: player.playerDirection * 8, // velocidad en X según dirección
    vy: 0,
    damage: player.damage * 3,
    size: 8,
    isMissile: true,
  );
}

/// Crea un nuevo enemigo con estadísticas escaladas por dificultad
/// 
/// [enemyType] - Índice del tipo de enemigo en ENEMY_TYPES
/// [difficultyLevel] - Nivel de dificultad actual (afecta hp, damage, speed)
/// Retorna un EnemyModel con posición inicial aleatoria fuera de pantalla
EnemyModel createEnemy(int enemyType, int difficultyLevel, {double? playerY}) {
  if (!ENEMY_TYPES.containsKey(enemyType)) {
    enemyType = 0; // Por defecto, Tank_Light
  }

  final baseStats = ENEMY_TYPES[enemyType]!;

  // Factor de dificultad: +10% por nivel
  final difficultyMultiplier = 1.0 + (difficultyLevel - 1) * 0.1;

  // Escalar estadísticas
  final scaledHp = (baseStats['baseHp'] as int) * difficultyMultiplier;
  final scaledDamage = (baseStats['baseDamage'] as int) * difficultyMultiplier;
  final scaledSpeed = (baseStats['baseSpeed'] as double) * difficultyMultiplier;

  // Posición inicial aleatoria (fuera de pantalla)
  final random = Random();
  double initialX;
  if (random.nextBool()) {
    // Aparece en la izquierda, se mueve hacia la derecha
    initialX = -50.0;
  } else {
    // Aparece en la derecha, se mueve hacia la izquierda
    initialX = 850.0;
  }
  double initialY = playerY ?? (random.nextDouble() * 500 + 50); // Usar Y del jugador si se proporciona

  // Dirección aleatoria (-1 a la derecha, 1 a la izquierda)
  final direction = initialX < 400 ? 1 : -1;

  // Temporizador de disparo inicial aleatorio
  final randomShootTimer = random.nextInt(baseStats['baseShootInterval'] as int);

  return EnemyModel(
    x: initialX,
    y: initialY,
    hp: scaledHp,
    maxHp: scaledHp,
    speed: scaledSpeed,
    direction: direction,
    damage: scaledDamage,
    size: (baseStats['baseSize'] as int).toDouble(),
    points: (100 * difficultyMultiplier).toInt(),
    shootInterval: baseStats['baseShootInterval'] as int,
    bulletDamage: scaledDamage,
    crystalDropChance: baseStats['crystalDropChance'] as double,
    shootTimer: randomShootTimer,
    type: enemyType,
  );
}

/// Actualiza el estado de un enemigo
/// 
/// - Mueve el enemigo según su velocidad y dirección
/// - Reduce el temporizador de disparo
/// - Genera balas enemigas cuando el temporizador llega a 0
List<EnemyBulletModel> updateEnemy(EnemyModel enemy) {
  List<EnemyBulletModel> bulletsFired = [];

  // Actualizar posición
  enemy.x += enemy.speed * enemy.direction;

  // Actualizar temporizador de disparo
  if (enemy.shootTimer > 0) {
    enemy.shootTimer--;
  } else {
    // Generar bala enemiga
    final bullet = EnemyBulletModel(
      x: enemy.x,
      y: enemy.y,
      vx: -enemy.direction * 5, // Bala va hacia el jugador
      vy: 0,
      damage: enemy.bulletDamage,
      size: 6,
    );
    bulletsFired.add(bullet);

    // Reiniciar temporizador
    enemy.shootTimer = enemy.shootInterval;
  }

  return bulletsFired;
}

/// Verifica colisión rectangular (AABB) entre una bala y un enemigo
/// 
/// Retorna true si hay colisión
bool checkBulletHit(BulletModel bullet, EnemyModel enemy) {
  // AABB collision detection
  // Usar el tamaño como radio (ancho = 2 * size)
  final bulletWidth = bullet.size * 2;
  final bulletHeight = bullet.size * 2;
  final enemyWidth = enemy.size;
  final enemyHeight = enemy.size;

  return bullet.x < enemy.x + enemyWidth &&
      bullet.x + bulletWidth > enemy.x &&
      bullet.y < enemy.y + enemyHeight &&
      bullet.y + bulletHeight > enemy.y;
}

/// Verifica colisión rectangular (AABB) entre el jugador y un enemigo
/// 
/// Retorna true si hay contacto
bool checkEnemyContact(PlayerModel player, EnemyModel enemy) {
  // Dimensiones del jugador y enemigo
  const playerWidth = 30.0;
  const playerHeight = 30.0;

  final enemyWidth = enemy.size;
  final enemyHeight = enemy.size;

  return player.x < enemy.x + enemyWidth &&
      player.x + playerWidth > enemy.x &&
      player.y < enemy.y + enemyHeight &&
      player.y + playerHeight > enemy.y;
}

/// Modelo simple para proyectiles (balas y misiles)
class BulletModel {
  double x;
  double y;
  double vx; // velocidad en X
  double vy; // velocidad en Y
  double damage;
  double size;
  bool isMissile; // true si es un misil, false si es una bala normal

  BulletModel({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.damage,
    required this.size,
    this.isMissile = false,
  });

  /// Actualiza la posición del proyectil
  void update() {
    x += vx;
    y += vy;
  }

  /// Verifica si el proyectil está fuera de los límites de la pantalla
  bool isOffScreen({double screenWidth = 800, double screenHeight = 600}) {
    return x < -size || x > screenWidth + size || y < -size || y > screenHeight + size;
  }
}

/// Modelo para balas disparadas por enemigos
class EnemyBulletModel {
  double x;
  double y;
  double vx; // velocidad en X
  double vy; // velocidad en Y
  double damage;
  double size;

  EnemyBulletModel({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.damage,
    required this.size,
  });

  /// Actualiza la posición de la bala
  void update() {
    x += vx;
    y += vy;
  }

  /// Verifica si la bala está fuera de los límites
  bool isOffScreen({double screenWidth = 800, double screenHeight = 600}) {
    return x < -size || x > screenWidth + size || y < -size || y > screenHeight + size;
  }
}
