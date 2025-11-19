class PlayerModel {
  double x;
  double y;
  double hp;
  double maxHp;
  double shield;
  double maxShield;
  double width;
  double height;
  double speed;
  double damage;
  double fireRate; // en frames
  int playerDirection; // 1 o -1
  int abilityCooldown;
  int maxAbilityCooldown;
  bool isAbilityActive;
  int abilityTimer;
  int missileCooldown;
  int maxMissileCooldown;
  int lastHitTimer; // para la regeneración del escudo

  PlayerModel({
    this.x = 0,
    this.y = 0,
    this.hp = 100,
    this.maxHp = 100,
    this.shield = 50,
    this.maxShield = 50,
    this.width = 50.0,
    this.height = 40.0,
    this.speed = 7,
    this.damage = 10,
    this.fireRate = 10,
    this.playerDirection = 1,
    this.abilityCooldown = 0,
    this.maxAbilityCooldown = 300,
    this.isAbilityActive = false,
    this.abilityTimer = 0,
    this.missileCooldown = 0,
    this.maxMissileCooldown = 600,
    this.lastHitTimer = 0,
  });

  /// Reinicia el estado del jugador a los valores base
  void reset() {
    x = 0;
    y = 0;
    hp = maxHp;
    shield = maxShield;
    abilityCooldown = 0;
    isAbilityActive = false;
    abilityTimer = 0;
    missileCooldown = 0;
    lastHitTimer = 0;
  }

  /// Aplica daño al jugador (primero al escudo, luego a HP)
  void takeDamage(double damage) {
    lastHitTimer = 120; // 2 segundos a 60 FPS
    if (shield > 0) {
      double shieldDamage = shield - damage;
      if (shieldDamage >= 0) {
        shield = shieldDamage;
      } else {
        shield = 0;
        hp += shieldDamage; // suma el daño restante al HP
      }
    } else {
      hp -= damage;
    }
  }
}
