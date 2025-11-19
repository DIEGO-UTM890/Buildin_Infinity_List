import 'package:flutter/material.dart';

/// Tipos de enemigos disponibles en el juego
final Map<int, Map<String, dynamic>> ENEMY_TYPES = {
  0: {
    'name': 'Tank_Light',
    'baseHp': 30,
    'baseDamage': 5,
    'baseSpeed': 1.5,
    'baseShootInterval': 120, // frames
    'baseSize': 16,
    'crystalDropChance': 0.1,
    'color': Colors.redAccent,
  },
  1: {
    'name': 'Tank_Heavy',
    'baseHp': 80,
    'baseDamage': 12,
    'baseSpeed': 0.8,
    'baseShootInterval': 100,
    'baseSize': 24,
    'crystalDropChance': 0.25,
    'color': Colors.orangeAccent,
  },
  2: {
    'name': 'Drone',
    'baseHp': 20,
    'baseDamage': 3,
    'baseSpeed': 2.5,
    'baseShootInterval': 150,
    'baseSize': 12,
    'crystalDropChance': 0.15,
    'color': Colors.blueAccent,
  },
};
