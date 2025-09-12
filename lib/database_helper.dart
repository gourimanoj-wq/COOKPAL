import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  static Database? _database;

  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path;

    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      // ✅ Desktop path
      const desktopPath = r'D:\cookbook_app\assets\db';
      await Directory(desktopPath).create(recursive: true);
      path = join(desktopPath, 'cookpal_database.db');
      print("📂 Using desktop database path: $path");
    } else {
      // ✅ Mobile path
      final dbDir = await getDatabasesPath();
      path = join(dbDir, 'cookpal_database.db');

      final exists = await databaseExists(path);
      if (!exists) {
        try {
          ByteData data = await rootBundle.load("assets/db/cookpal_database.db");
          List<int> bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
          await File(path).writeAsBytes(bytes, flush: true);
          print("✅ Copied preloaded DB from assets");
        } catch (e) {
          print("⚠️ No preloaded DB found, will create a new one...");
        }
      }
      print("📂 Using mobile database path: $path");
    }

    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // Create users table
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        email TEXT UNIQUE NOT NULL,
        password TEXT NOT NULL,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    // Create recipes table
    await db.execute('''
      CREATE TABLE recipes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        description TEXT,
        cooking_time INTEGER,
        servings INTEGER,
        difficulty_level TEXT,
        image_url TEXT,
        instructions TEXT,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        user_id INTEGER,
        FOREIGN KEY (user_id) REFERENCES users (id)
      )
    ''');

    // Create ingredients table
    await db.execute('''
      CREATE TABLE ingredients (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT UNIQUE NOT NULL,
        category TEXT
      )
    ''');

    // Create recipe_ingredients junction table
    await db.execute('''
      CREATE TABLE recipe_ingredients (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        recipe_id INTEGER NOT NULL,
        ingredient_id INTEGER NOT NULL,
        quantity REAL,
        unit TEXT,
        FOREIGN KEY (recipe_id) REFERENCES recipes (id) ON DELETE CASCADE,
        FOREIGN KEY (ingredient_id) REFERENCES ingredients (id)
      )
    ''');

    // Create favorites table
    await db.execute('''
      CREATE TABLE favorites (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        recipe_id INTEGER NOT NULL,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE,
        FOREIGN KEY (recipe_id) REFERENCES recipes (id) ON DELETE CASCADE,
        UNIQUE(user_id, recipe_id)
      )
    ''');

    // Create ratings table
    await db.execute('''
      CREATE TABLE ratings (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        recipe_id INTEGER NOT NULL,
        rating INTEGER CHECK(rating >= 1 AND rating <= 5),
        comment TEXT,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE,
        FOREIGN KEY (recipe_id) REFERENCES recipes (id) ON DELETE CASCADE,
        UNIQUE(user_id, recipe_id)
      )
    ''');

    // Create saved_recipes table
    await db.execute('''
      CREATE TABLE saved_recipes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        recipe_id INTEGER NOT NULL,
        created_at TEXT DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE,
        FOREIGN KEY (recipe_id) REFERENCES recipes (id) ON DELETE CASCADE,
        UNIQUE(user_id, recipe_id)
      )
    ''');

    // Insert sample data
    await _insertSampleData(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Handle database upgrades here
  }

  // Hash password for security
  String _hashPassword(String password) {
    var bytes = utf8.encode(password);
    var digest = sha256.convert(bytes);
    return digest.toString();
  }

  /// ✅ Insert new user with hashed password
  Future<int> createUser(String email, String password) async {
    final db = await database;
    final hashedPassword = _hashPassword(password);

    try {
      return await db.insert(
        'users',
        {
          'email': email.toLowerCase().trim(),
          'password': hashedPassword,
          'created_at': DateTime.now().toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.abort,
      );
    } catch (e) {
      print("❌ Error creating user: $e");
      if (e.toString().contains('UNIQUE constraint failed')) {
        throw Exception('User with this email already exists');
      }
      rethrow;
    }
  }

  /// ✅ Check login credentials with hashed password
  Future<bool> checkUserCredentials(String email, String password) async {
    final db = await database;
    final hashedPassword = _hashPassword(password);

    final result = await db.query(
      'users',
      where: 'email = ? AND password = ?',
      whereArgs: [email.toLowerCase().trim(), hashedPassword],
    );
    return result.isNotEmpty;
  }

  /// Get user ID by email
  Future<int?> getUserId(String email) async {
    final db = await database;
    final result = await db.query(
      'users',
      columns: ['id'],
      where: 'email = ?',
      whereArgs: [email.toLowerCase().trim()],
    );
    return result.isNotEmpty ? result.first['id'] as int : null;
  }

  /// Insert sample recipes and ingredients
  Future<void> _insertSampleData(Database db) async {
    // Insert sample ingredients
    List<Map<String, dynamic>> sampleIngredients = [
      {'name': 'chicken breast', 'category': 'meat'},
      {'name': 'rice', 'category': 'grains'},
      {'name': 'onion', 'category': 'vegetables'},
      {'name': 'garlic', 'category': 'vegetables'},
      {'name': 'tomato', 'category': 'vegetables'},
      {'name': 'olive oil', 'category': 'oils'},
      {'name': 'salt', 'category': 'seasonings'},
      {'name': 'black pepper', 'category': 'seasonings'},
      {'name': 'basil', 'category': 'herbs'},
      {'name': 'cheese', 'category': 'dairy'},
    ];

    for (var ingredient in sampleIngredients) {
      await db.insert('ingredients', ingredient);
    }

    // Insert sample recipes
    List<Map<String, dynamic>> sampleRecipes = [
      {
        'title': 'Chicken Fried Rice',
        'description': 'Delicious and easy chicken fried rice perfect for dinner',
        'cooking_time': 25,
        'servings': 4,
        'difficulty_level': 'easy',
        'instructions': '''1. Cook rice and set aside to cool
2. Cut chicken breast into small pieces
3. Heat oil in a large pan
4. Cook chicken until golden brown
5. Add diced onions and garlic
6. Add rice and mix well
7. Season with salt and pepper
8. Serve hot''',
      },
      {
        'title': 'Margherita Pizza',
        'description': 'Classic Italian pizza with tomatoes, mozzarella, and basil',
        'cooking_time': 30,
        'servings': 2,
        'difficulty_level': 'medium',
        'instructions': '''1. Prepare pizza dough
2. Roll out the dough
3. Spread tomato sauce evenly
4. Add mozzarella cheese
5. Add fresh basil leaves
6. Bake at 220°C for 12-15 minutes
7. Serve immediately''',
      },
    ];

    for (var recipe in sampleRecipes) {
      int recipeId = await db.insert('recipes', recipe);

      // Add ingredients for each recipe
      if (recipe['title'] == 'Chicken Fried Rice') {
        await db.insert('recipe_ingredients', {'recipe_id': recipeId, 'ingredient_id': 1, 'quantity': 500, 'unit': 'g'});
        await db.insert('recipe_ingredients', {'recipe_id': recipeId, 'ingredient_id': 2, 'quantity': 2, 'unit': 'cups'});
        await db.insert('recipe_ingredients', {'recipe_id': recipeId, 'ingredient_id': 3, 'quantity': 1, 'unit': 'piece'});
        await db.insert('recipe_ingredients', {'recipe_id': recipeId, 'ingredient_id': 4, 'quantity': 3, 'unit': 'cloves'});
      } else if (recipe['title'] == 'Margherita Pizza') {
        await db.insert('recipe_ingredients', {'recipe_id': recipeId, 'ingredient_id': 5, 'quantity': 2, 'unit': 'pieces'});
        await db.insert('recipe_ingredients', {'recipe_id': recipeId, 'ingredient_id': 10, 'quantity': 200, 'unit': 'g'});
        await db.insert('recipe_ingredients', {'recipe_id': recipeId, 'ingredient_id': 9, 'quantity': 10, 'unit': 'leaves'});
      }
    }
  }

  // Recipe CRUD operations
  Future<List<Map<String, dynamic>>> getAllRecipes() async {
    final db = await database;
    return await db.rawQuery('''
      SELECT r.*, 
             AVG(rt.rating) as average_rating,
             COUNT(rt.rating) as rating_count
      FROM recipes r
      LEFT JOIN ratings rt ON r.id = rt.recipe_id
      GROUP BY r.id
      ORDER BY r.created_at DESC
    ''');
  }

  Future<Map<String, dynamic>?> getRecipeById(int recipeId) async {
    final db = await database;
    final result = await db.query(
      'recipes',
      where: 'id = ?',
      whereArgs: [recipeId],
    );
    return result.isNotEmpty ? result.first : null;
  }

  Future<List<Map<String, dynamic>>> getRecipeIngredients(int recipeId) async {
    final db = await database;
    return await db.rawQuery('''
      SELECT i.name, ri.quantity, ri.unit
      FROM recipe_ingredients ri
      JOIN ingredients i ON ri.ingredient_id = i.id
      WHERE ri.recipe_id = ?
    ''', [recipeId]);
  }

  Future<List<Map<String, dynamic>>> searchRecipes(String query) async {
    final db = await database;
    return await db.rawQuery('''
      SELECT DISTINCT r.*, 
             AVG(rt.rating) as average_rating,
             COUNT(rt.rating) as rating_count
      FROM recipes r
      LEFT JOIN ratings rt ON r.id = rt.recipe_id
      WHERE r.title LIKE ? OR r.description LIKE ?
      GROUP BY r.id
      ORDER BY r.title
    ''', ['%$query%', '%$query%']);
  }

  Future<List<Map<String, dynamic>>> getRecipesByIngredients(List<String> ingredients) async {
    final db = await database;
    String placeholders = ingredients.map((_) => '?').join(',');

    return await db.rawQuery('''
      SELECT r.*, COUNT(ri.ingredient_id) as matched_ingredients,
             AVG(rt.rating) as average_rating,
             COUNT(rt.rating) as rating_count
      FROM recipes r
      JOIN recipe_ingredients ri ON r.id = ri.recipe_id
      JOIN ingredients i ON ri.ingredient_id = i.id
      LEFT JOIN ratings rt ON r.id = rt.recipe_id
      WHERE i.name IN ($placeholders)
      GROUP BY r.id
      ORDER BY matched_ingredients DESC, r.title
    ''', ingredients);
  }

  // Favorites operations
  Future<void> toggleFavorite(int userId, int recipeId) async {
    final db = await database;
    final existing = await db.query(
      'favorites',
      where: 'user_id = ? AND recipe_id = ?',
      whereArgs: [userId, recipeId],
    );

    if (existing.isEmpty) {
      await db.insert('favorites', {
        'user_id': userId,
        'recipe_id': recipeId,
        'created_at': DateTime.now().toIso8601String(),
      });
    } else {
      await db.delete(
        'favorites',
        where: 'user_id = ? AND recipe_id = ?',
        whereArgs: [userId, recipeId],
      );
    }
  }

  Future<bool> isFavorite(int userId, int recipeId) async {
    final db = await database;
    final result = await db.query(
      'favorites',
      where: 'user_id = ? AND recipe_id = ?',
      whereArgs: [userId, recipeId],
    );
    return result.isNotEmpty;
  }

  Future<List<Map<String, dynamic>>> getUserFavorites(int userId) async {
    final db = await database;
    return await db.rawQuery('''
      SELECT r.*, f.created_at as favorited_at,
             AVG(rt.rating) as average_rating,
             COUNT(rt.rating) as rating_count
      FROM favorites f
      JOIN recipes r ON f.recipe_id = r.id
      LEFT JOIN ratings rt ON r.id = rt.recipe_id
      WHERE f.user_id = ?
      GROUP BY r.id
      ORDER BY f.created_at DESC
    ''', [userId]);
  }

  // Rating operations
  Future<void> rateRecipe(int userId, int recipeId, int rating, String? comment) async {
    final db = await database;
    await db.insert(
      'ratings',
      {
        'user_id': userId,
        'recipe_id': recipeId,
        'rating': rating,
        'comment': comment,
        'created_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> getRecipeRatings(int recipeId) async {
    final db = await database;
    return await db.rawQuery('''
      SELECT r.*, u.email
      FROM ratings r
      JOIN users u ON r.user_id = u.id
      WHERE r.recipe_id = ?
      ORDER BY r.created_at DESC
    ''', [recipeId]);
  }

  // Close database
  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
    }
  }
}