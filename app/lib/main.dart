import 'package:flutter/material.dart';
import 'pages/recipe_page.dart';

void main() {
  runApp(const MyeonApp());
}

class MyeonApp extends StatelessWidget {
  const MyeonApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: RecipePage(),
    );
  }
}