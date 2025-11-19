class EnemyModel {
  double x;
  double y;
  double hp;
  double maxHp;
  double speed;
  int direction; // 1 o -1
  double damage;
  double size;
  int points;
  int shootInterval;
  double bulletDamage;
  double crystalDropChance;
  int shootTimer; // temporizador para disparos
  final int type; // 0: Light, 1: Heavy, 2: Drone

  EnemyModel({
    required this.x,
    required this.y,
    required this.hp,
    required this.maxHp,
    required this.speed,
    required this.direction,
    required this.damage,
    required this.size,
    required this.points,
    required this.shootInterval,
    required this.bulletDamage,
    required this.crystalDropChance,
    required this.type,
    this.shootTimer = 0,
  });

  /// Constructor que recibe el tipo base y un factor de dificultad
  factory EnemyModel.fromBase({
    required String baseType,
    required double x,
    required double y,
    required double difficultyFactor,
  }) {
    // Estadísticas base para diferentes tipos de enemigos
    late double baseHp;
    late double baseSpeed;
    late double baseDamage;
    late double baseSize;
    late int basePoints;
    late int baseShootInterval;
    late double baseBulletDamage;
    late double baseCrystalDropChance;
    late int enemyType;

    switch (baseType) {
      case 'scout':
        baseHp = 30;
        baseSpeed = 3;
        baseDamage = 5;
        baseSize = 12;
        basePoints = 50;
        baseShootInterval = 120;
        baseBulletDamage = 8;
        baseCrystalDropChance = 0.1;
        enemyType = 0;
        break;
      case 'medium':
        baseHp = 60;
        baseSpeed = 2;
        baseDamage = 10;
        baseSize = 18;
        basePoints = 100;
        baseShootInterval = 100;
        baseBulletDamage = 12;
        baseCrystalDropChance = 0.15;
        enemyType = 1;
        break;
      case 'heavy':
        baseHp = 120;
        baseSpeed = 1.5;
        baseDamage = 15;
        baseSize = 24;
        basePoints = 200;
        baseShootInterval = 80;
        baseBulletDamage = 18;
        baseCrystalDropChance = 0.25;
        enemyType = 2;
        break;
      case 'boss':
        baseHp = 300;
        baseSpeed = 1;
        baseDamage = 25;
        baseSize = 36;
        basePoints = 500;
        baseShootInterval = 60;
        baseBulletDamage = 30;
        baseCrystalDropChance = 0.5;
        enemyType = 1; // Asignar a un tipo existente
        break;
      default:
        baseHp = 30;
        baseSpeed = 3;
        baseDamage = 5;
        baseSize = 12;
        basePoints = 50;
        baseShootInterval = 120;
        baseBulletDamage = 8;
        baseCrystalDropChance = 0.1;
        enemyType = 0;
    }

    return EnemyModel(
      x: x,
      y: y,
      hp: baseHp * difficultyFactor,
      maxHp: baseHp * difficultyFactor,
      speed: baseSpeed,
      direction: 1,
      damage: baseDamage * difficultyFactor,
      size: baseSize,
      points: (basePoints * difficultyFactor).toInt(),
      shootInterval: baseShootInterval,
      bulletDamage: baseBulletDamage * difficultyFactor,
      crystalDropChance: baseCrystalDropChance,
      type: enemyType,
    );
  }

  /// Aplica daño al enemigo
  void takeDamage(double damage) {
    hp -= damage;
  }

  /// Verifica si el enemigo está muerto
  bool isDead() => hp <= 0;
}
