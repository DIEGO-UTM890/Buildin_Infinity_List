import 'package:flutter/material.dart';
import 'package:tank_game2/game/game_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tank Game 2',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.black87,
      ),
      home: const GameScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}
