import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'services/app_storage.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const OneClickRecapProApp());
}

class OneClickRecapProApp extends StatelessWidget {
  const OneClickRecapProApp({super.key});

  @override
  Widget build(BuildContext context) {
    final storage = AppStorage();
    return MaterialApp(
      title: '1Click Recap Pro',
      debugShowCheckedModeBanner: false,
      theme: buildProDarkTheme(),
      home: HomeScreen(storage: storage),
    );
  }
}
