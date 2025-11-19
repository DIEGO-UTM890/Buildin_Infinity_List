import 'package:flutter/material.dart';
import 'package:tank_game2/data/enemy_data.dart';
import 'package:tank_game2/game/game_loop.dart';

class GamePainter extends CustomPainter {
  final GameLoopManager gameLoopManager;

  GamePainter({required this.gameLoopManager});
  static const double WORLD_WIDTH = 5000; // ancho del mundo para parallax y suelo

  @override
  void paint(Canvas canvas, Size size) {
    // Fondo base
    final bgPaint = Paint()..color = const Color(0xFF0f1720);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    // Datos del jugador y mission manager
    final player = gameLoopManager.player;
    final missionManager = gameLoopManager.missionManager;

    // Definiciones locales
    final double SCREEN_CENTER_X = size.width / 2;
    final double GROUND_Y = size.height - 100.0;
    final double PLAYER_HEIGHT = missionManager.player.height;
    final double PLAYER_WIDTH = missionManager.player.width;

    // 1) CAPA DE FONDO (PARALLAX LEJANO) - dibujada antes de aplicar la transformación principal
    canvas.save();
    // Factor de parallax (más lento que la cámara)
    canvas.translate(-missionManager.cameraX * 0.3, 0);
    final mountainPaint = Paint()..color = Colors.blueGrey.shade700.withOpacity(0.9);
    // Dibujar "montañas" simples a lo largo del mundo
    for (double x = -200; x < WORLD_WIDTH + 200; x += 400) {
      final rect = Rect.fromLTWH(x, size.height * 0.45, 300, size.height * 0.2);
      canvas.drawRect(rect, mountainPaint);
    }
    canvas.restore();

    // 2) TRANSFORMACIÓN PRINCIPAL: aplicar la cámara al mundo cercano
    canvas.save();
    canvas.translate(-missionManager.cameraX, 0);

    // Dibujar suelo amplio (cubre WORLD_WIDTH)
    final groundPaint = Paint()..color = Colors.grey.shade800;
    canvas.drawRect(Rect.fromLTWH(0, GROUND_Y, WORLD_WIDTH, size.height - GROUND_Y), groundPaint);

    // Añadir marcas sobre el suelo (rayas/huellas) cada 100px
    final stripePaint = Paint()..color = Colors.black.withOpacity(0.25);
    for (double x = 0; x < WORLD_WIDTH; x += 100) {
      // pequeñas marcas rectangulares sobre el suelo
      canvas.drawRect(Rect.fromLTWH(x, GROUND_Y + 6, 12, 6), stripePaint);
    }

    // CAPA 4: JUGADOR (dibujado después del suelo y antes de balas/enemigos)
    // Forzar color visible y brillante
    final playerPaint = Paint()..color = Colors.pink.shade400;

    // Calcular la X del jugador en coordenadas del mundo de forma que aparezca centrado
    // en la pantalla: worldX = cameraX + SCREEN_CENTER_X - halfWidth
    final double playerWorldX = missionManager.cameraX + SCREEN_CENTER_X - (PLAYER_WIDTH / 2);
    final Rect playerRect = Rect.fromLTWH(
      playerWorldX,
      // Asegurar que el jugador esté posicionado en el suelo
      GROUND_Y - PLAYER_HEIGHT,
      PLAYER_WIDTH,
      PLAYER_HEIGHT,
    );
    canvas.drawRect(playerRect, playerPaint);

    // CAPA 5: BALAS DEL JUGADOR (dibujadas después del jugador)
    final bulletPaint = Paint()..color = Colors.yellowAccent;
    for (var b in missionManager.playerBullets) {
      // Usar drawCircle para mejor visibilidad
      canvas.drawCircle(Offset(b.x, b.y), b.size, bulletPaint);
    }

    // CAPA 5b: BALAS ENEMIGAS
    final enemyBulletPaint = Paint()..color = Colors.orangeAccent;
    for (var b in missionManager.enemyBullets) {
      canvas.drawRect(Rect.fromLTWH(b.x, b.y, b.size, b.size), enemyBulletPaint);
    }

    // CAPA DE DEBUG: Dibujar los cuadrados de depuración
    for (var square in missionManager.debugSquares) {
      final paint = Paint()..color = square.color;
      canvas.drawRect(
        Rect.fromLTWH(square.x, square.y, square.width, square.height),
        paint,
      );
    }

    // CAPA 5c: ENEMIGOS (dibujados después de las balas)
    for (var e in missionManager.enemies) {
      final enemyPaint = Paint()..color = ENEMY_TYPES[e.type]?['color'] ?? Colors.grey;
      canvas.drawRect(Rect.fromLTWH(e.x, e.y, e.size, e.size), enemyPaint);
    }

    canvas.restore();

    // 3) HUD (sin transformaciones de cámara)
    _drawHUD(canvas, size, player, missionManager);
  }

  /// Dibuja el HUD (interfaz de usuario) sin transformación de cámara
  void _drawHUD(Canvas canvas, Size size, dynamic player, dynamic missionManager) {
    // Estilo de texto para HUD
    final barWidth = 120.0;
    final barX = size.width - (barWidth + 10);
    final barY = 12.0;

    // Barra HP
    _drawHUDHealthBar(canvas, barX, barY, barWidth, 14, player.hp, player.maxHp, Colors.green);
    // Texto encima
    final hpText = 'HP: ${player.hp.toStringAsFixed(0)}/${player.maxHp.toStringAsFixed(0)}';
    _drawText(canvas, hpText, barX + 6, barY - 2, TextStyle(color: Colors.white, fontSize: 10));

    // Barra Shield (debajo)
    final shieldY = barY + 18;
    _drawHUDHealthBar(canvas, barX, shieldY, barWidth, 14, player.shield, player.maxShield, Colors.cyan);
    final shieldText = 'Shield: ${player.shield.toStringAsFixed(0)}/${player.maxShield.toStringAsFixed(0)}';
    _drawText(canvas, shieldText, barX + 6, shieldY - 2, TextStyle(color: Colors.white, fontSize: 10));
  }

  /// Dibuja texto en el canvas
  void _drawText(Canvas canvas, String text, double x, double y, TextStyle style) {
    final textPainter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(canvas, Offset(x, y));
  }

  /// Dibuja una barra de salud/escudo en el HUD
  void _drawHUDHealthBar(
    Canvas canvas,
    double x,
    double y,
    double width,
    double height,
    double current,
    double max,
    Color color,
  ) {
    // Fondo de la barra
    final backgroundPaint = Paint()..color = Colors.black.withOpacity(0.7);
    canvas.drawRect(Rect.fromLTWH(x, y, width, height), backgroundPaint);

    // Barra de vida/escudo
    final percentage = (current / max).clamp(0, 1);
    final paint = Paint()..color = color;
    canvas.drawRect(
      Rect.fromLTWH(x, y, width * percentage, height),
      paint,
    );

    // Borde
    final borderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawRect(Rect.fromLTWH(x, y, width, height), borderPaint);
  }

  @override
  bool shouldRepaint(GamePainter oldDelegate) => true;

  @override
  bool shouldRebuildSemantics(GamePainter oldDelegate) => false;
}
