import 'package:flutter/material.dart';

class RecipeDetailPage extends StatelessWidget {
  final int recipeId;
  final int? userId;

  const RecipeDetailPage({super.key, required this.recipeId, this.userId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Recipe Details'),
      ),
      body: Center(
        child: Text(
          'Recipe ID: $recipeId',
          style: const TextStyle(fontSize: 24),
        ),
      ),
    );
  }
}