class Recipe {
  final int id;
  final String title;
  final String ingredients;
  final String instructions;
  final String imagePath;
  final String cleanedIngredients;

  Recipe({
    required this.id,
    required this.title,
    required this.ingredients,
    required this.instructions,
    required this.imagePath,
    required this.cleanedIngredients,
  });

  factory Recipe.fromMap(Map<String, dynamic> map) {
    return Recipe(
      id: map['id'],
      title: map['title'],
      ingredients: map['ingredients'],
      instructions: map['instructions'],
      imagePath: map['image_path'],
      cleanedIngredients: map['cleaned_ingredients'] ?? '',
    );
  }
}
