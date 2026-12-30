import 'package:flutter/material.dart';

import '../models/recipe.dart';

class RecipeDetailPage extends StatelessWidget {
  final Recipe recipe;
  final int likeCount;

  const RecipeDetailPage({
    super.key,
    required this.recipe,
    required this.likeCount,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(recipe.title),
        backgroundColor: Colors.amber,
        centerTitle: true,
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Text(
              recipe.title,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),

            Text('작성자: ${recipe.author}'),
            Text('조리시간: ${recipe.cookingTime}분'),
            Text('좋아요: $likeCount개'),

            const SizedBox(height: 20),

            Text(recipe.description),

            const SizedBox(height: 20),

            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
              },

              child: const Text('목록으로 돌아가기'),
            ),
          ],
        ),
      ),
    );
  }
}