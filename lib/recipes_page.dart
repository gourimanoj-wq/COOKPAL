import 'package:flutter/material.dart';
import 'database_helper.dart';
import 'recipe_detail_page.dart' as recipe_detail;

class RecipesPage extends StatefulWidget {
  final int? userId;

  const RecipesPage({super.key, this.userId});

  @override
  State<RecipesPage> createState() => _RecipesPageState();
}

class _RecipesPageState extends State<RecipesPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final DatabaseHelper _dbHelper = DatabaseHelper();
  
  List<Map<String, dynamic>> _allRecipes = [];
  List<Map<String, dynamic>> _filteredRecipes = [];
  bool _isLoading = true;
  String _selectedCategory = 'All';

  final List<Map<String, String>> _categories = [
    {'name': 'All', 'icon': '🍽️'},
    {'name': 'Indian', 'icon': '🍛'},
    {'name': 'Italian', 'icon': '🍝'},
    {'name': 'Chinese', 'icon': '🥢'},
    {'name': 'Thai', 'icon': '🌶️'},
    {'name': 'Mexican', 'icon': '🌮'},
    {'name': 'Drinks', 'icon': '🥤'},
    {'name': 'Desserts', 'icon': '🍰'},
    {'name': 'Quick Meals', 'icon': '⚡'},
    {'name': 'Healthy', 'icon': '🥗'},
    {'name': 'Snacks', 'icon': '🍿'},
    {'name': 'Sweet', 'icon': '🍯'},
    {'name': 'Spicy', 'icon': '🔥'},
    {'name': 'Comfort Food', 'icon': '🍲'},
    {'name': 'Fusion', 'icon': '🌍'},
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _categories.length, vsync: this);
    _loadRecipes();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadRecipes() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final recipes = await _dbHelper.getAllRecipes();
      setState(() {
        _allRecipes = recipes;
        _filteredRecipes = recipes;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading recipes: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _filterRecipesByCategory(String category) {
    setState(() {
      _selectedCategory = category;
      if (category == 'All') {
        _filteredRecipes = _allRecipes;
      } else {
        _filteredRecipes = _allRecipes.where((recipe) {
          final recipeCategory = recipe['category']?.toString().toLowerCase() ?? '';
          final recipeTags = recipe['tags']?.toString().toLowerCase() ?? '';
          final categoryLower = category.toLowerCase();

          // Check if recipe matches the category or has related tags
          return recipeCategory.contains(categoryLower) ||
              recipeTags.contains(categoryLower) ||
              _isRelatedCategory(recipe, category);
        }).toList();
      }
    });
  }

  bool _isRelatedCategory(Map<String, dynamic> recipe, String category) {
    final title = recipe['title']?.toString().toLowerCase() ?? '';
    final description = recipe['description']?.toString().toLowerCase() ?? '';
    final categoryLower = category.toLowerCase();

    switch (categoryLower) {
      case 'quick meals':
        return (recipe['cooking_time'] != null && recipe['cooking_time'] <= 30) ||
            title.contains('quick') || title.contains('easy');
      case 'healthy':
        return title.contains('salad') || title.contains('grilled') ||
            title.contains('steamed') || description.contains('healthy');
      case 'spicy':
        return title.contains('spicy') || title.contains('hot') ||
            description.contains('chili') || description.contains('pepper');
      case 'sweet':
        return title.contains('sweet') || categoryLower.contains('dessert') ||
            title.contains('cake') || title.contains('cookie');
      case 'comfort food':
        return title.contains('soup') || title.contains('stew') ||
            title.contains('casserole') || title.contains('mac');
      default:
        return false;
    }
  }

  Future<void> _toggleFavorite(int recipeId) async {
    if (widget.userId != null) {
      try {
        await _dbHelper.toggleFavorite(widget.userId!, recipeId);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Recipe updated in favorites!'),
            duration: Duration(seconds: 2),
          ),
        );
      } catch (e) {
        print('Error toggling favorite: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: SafeArea(
        child: Column(
          children: [
            _buildAppBar(),
            _buildCategoryTabs(),
            Expanded(child: _buildRecipesList()),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back, color: Colors.black87),
          ),
          const Expanded(
            child: Center(
              child: Text(
                'All Recipes',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                  color: Colors.black87,
                ),
              ),
            ),
          ),
          IconButton(
            onPressed: () {
              // Add search functionality
            },
            icon: const Icon(Icons.search, color: Colors.black87),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryTabs() {
    return Container(
      height: 120,
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _categories.length,
        itemBuilder: (context, index) {
          final category = _categories[index];
          final isSelected = _selectedCategory == category['name'];

          return GestureDetector(
            onTap: () => _filterRecipesByCategory(category['name']!),
            child: Container(
              margin: const EdgeInsets.only(right: 12),
              child: Column(
                children: [
                  Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      color: isSelected ? Colors.black87 : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        category['icon']!,
                        style: const TextStyle(fontSize: 28),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: 70,
                    child: Text(
                      category['name']!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isSelected ? Colors.black87 : Colors.grey[600],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildRecipesList() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_filteredRecipes.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.restaurant_menu,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              _selectedCategory == 'All'
                  ? 'No recipes found'
                  : 'No $_selectedCategory recipes found',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => _filterRecipesByCategory('All'),
              child: const Text('View All Recipes'),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        // Recipe count header
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Text(
                '${_filteredRecipes.length} ${_selectedCategory == 'All' ? 'Recipes' : _selectedCategory + ' Recipes'}',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[800],
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: () {
                  // Add sort/filter options
                  _showSortOptions();
                },
                icon: Icon(Icons.sort, color: Colors.grey[600]),
              ),
            ],
          ),
        ),
        // Recipes grid
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadRecipes,
            child: GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 0.75,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
              ),
              itemCount: _filteredRecipes.length,
              itemBuilder: (context, index) {
                final recipe = _filteredRecipes[index];
                return RecipeGridCard(
                  recipe: recipe,
                  userId: widget.userId,
                  onFavoriteToggle: () => _toggleFavorite(recipe['id']),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => recipe_detail.RecipeDetailPage(
                          recipeId: recipe['id'],
                          userId: widget.userId,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  void _showSortOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Sort By',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(Icons.star),
              title: const Text('Highest Rated'),
              onTap: () {
                Navigator.pop(context);
                _sortRecipes('rating');
              },
            ),
            ListTile(
              leading: const Icon(Icons.access_time),
              title: const Text('Cooking Time'),
              onTap: () {
                Navigator.pop(context);
                _sortRecipes('time');
              },
            ),
            ListTile(
              leading: const Icon(Icons.abc),
              title: const Text('Alphabetical'),
              onTap: () {
                Navigator.pop(context);
                _sortRecipes('name');
              },
            ),
          ],
        ),
      ),
    );
  }

  void _sortRecipes(String sortBy) {
    setState(() {
      switch (sortBy) {
        case 'rating':
          _filteredRecipes.sort((a, b) =>
              (b['average_rating'] ?? 0.0).compareTo(a['average_rating'] ?? 0.0));
          break;
        case 'time':
          _filteredRecipes.sort((a, b) =>
              (a['cooking_time'] ?? 999).compareTo(b['cooking_time'] ?? 999));
          break;
        case 'name':
          _filteredRecipes.sort((a, b) =>
              (a['title'] ?? '').toString().compareTo(b['title'] ?? ''));
          break;
      }
    });
  }
}

class RecipeGridCard extends StatefulWidget {
  final Map<String, dynamic> recipe;
  final int? userId;
  final VoidCallback? onFavoriteToggle;
  final VoidCallback? onTap;

  const RecipeGridCard({
    super.key,
    required this.recipe,
    this.userId,
    this.onFavoriteToggle,
    this.onTap,
  });

  @override
  State<RecipeGridCard> createState() => _RecipeGridCardState();
}

class _RecipeGridCardState extends State<RecipeGridCard> {
  bool _isFavorite = false;
  final DatabaseHelper _dbHelper = DatabaseHelper();

  @override
  void initState() {
    super.initState();
    _checkFavoriteStatus();
  }

  Future<void> _checkFavoriteStatus() async {
    if (widget.userId != null) {
      try {
        final isFavorite = await _dbHelper.isFavorite(
          widget.userId!,
          widget.recipe['id'],
        );
        if (mounted) {
          setState(() {
            _isFavorite = isFavorite;
          });
        }
      } catch (e) {
        print('Error checking favorite status: $e');
      }
    }
  }

  String _formatCookingTime(int? minutes) {
    if (minutes == null) return '';
    if (minutes < 60) {
      return '${minutes}m';
    } else {
      int hours = minutes ~/ 60;
      int remainingMinutes = minutes % 60;
      return remainingMinutes > 0 ? '${hours}h ${remainingMinutes}m' : '${hours}h';
    }
  }

  Color _getDifficultyColor(String? difficulty) {
    switch (difficulty?.toLowerCase()) {
      case 'easy':
        return Colors.green;
      case 'medium':
        return Colors.orange;
      case 'hard':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final recipe = widget.recipe;
    final cookingTime = _formatCookingTime(recipe['cooking_time']);
    final rating = recipe['average_rating']?.toDouble() ?? 0.0;

    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 15,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image Section
            Expanded(
              flex: 3,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                  gradient: LinearGradient(
                    colors: [Colors.orange.shade300, Colors.red.shade300],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Stack(
                  children: [
                    const Center(
                      child: Icon(
                        Icons.restaurant,
                        size: 40,
                        color: Colors.white,
                      ),
                    ),
                    // Favorite button
                    Positioned(
                      top: 8,
                      right: 8,
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            _isFavorite = !_isFavorite;
                          });
                          widget.onFavoriteToggle?.call();
                        },
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.9),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            _isFavorite ? Icons.favorite : Icons.favorite_border,
                            color: Colors.red,
                            size: 16,
                          ),
                        ),
                      ),
                    ),
                    // Difficulty badge
                    if (recipe['difficulty_level'] != null)
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: _getDifficultyColor(recipe['difficulty_level']),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            recipe['difficulty_level'].toString().toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 8,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            // Content Section
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title
                    Text(
                      recipe['title'] ?? 'Unknown Recipe',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Spacer(),
                    // Rating and time
                    Row(
                      children: [
                        if (rating > 0) ...[
                          const Icon(Icons.star, color: Colors.amber, size: 12),
                          const SizedBox(width: 2),
                          Text(
                            rating.toStringAsFixed(1),
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                        const Spacer(),
                        if (cookingTime.isNotEmpty) ...[
                          Icon(Icons.access_time, size: 12, color: Colors.grey[600]),
                          const SizedBox(width: 2),
                          Text(
                            cookingTime,
                            style: TextStyle(fontSize: 10, color: Colors.grey[600]),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}