import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/product_model.dart';
import 'product_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {

  String _getSortLabel(String value) {
  switch (value) {
    case 'low': return 'Price: Low to High';
    case 'high': return 'Price: High to Low';
    case 'random': return 'Discovering';
    default: return 'Newest';
  }
}
  final Color thriftlyTeal = const Color(0xFF008080);
  final supabase = Supabase.instance.client;

  final Set<String> _favoriteIds = {};
  
  // "newest" = default, "random" = shuffle, "low" = price asc, "high" = price desc
  String _sortBy = "newest";
  String _searchQuery = "";
  final TextEditingController _searchCtrl = TextEditingController();

  String _selectedCategory = "All";
  final List<String> _displayCategories = ['All', 'Favorites', 'Clothing', 'Shoes', 'Accessories', 'Electronics', 'Other'];
  
  bool _isGlobal = false; // Start with Local feed
  String userCountry = ""; // Will be filled from Supabase
  bool _isLoadingCountry = true; // To show a loader while fetching profile
  @override
  void initState() {
    super.initState();
    _fetchFavorites();
    _fetchUserCountry(); // Add this
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchFavorites() async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return;

    try {
      final data = await supabase
          .from('favorites')
          .select('product_id')
          .eq('user_id', userId);

      if (!mounted) return;

      setState(() {
        _favoriteIds.clear();
        _favoriteIds.addAll(
          (data as List).map((fav) => fav['product_id'].toString()),
        );
      });
    } catch (e) {
      debugPrint("Error fetching favorites: $e");
    }
  }

  void _clearFilters() {
    setState(() {
      _searchQuery = "";
      _searchCtrl.clear();
      _selectedCategory = "All";
      _sortBy = "newest";
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                await _fetchFavorites();
                setState(() {});
              },
              color: thriftlyTeal,
              child: StreamBuilder<List<Map<String, dynamic>>>(
  stream: supabase.from('products').stream(primaryKey: ['id']),
  builder: (context, snapshot) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const Center(child: CircularProgressIndicator());
    }

    if (!snapshot.hasData || snapshot.data!.isEmpty) {
      return _buildEmptyState("No items for sale yet!", showReset: false);
    }

    // 1. Convert and Filter
 // 1. Convert and Filter
final products = snapshot.data!
    .map((item) => Product.fromMap(item))
    .where((product) {
  final matchesSearch = product.title.toLowerCase().contains(_searchQuery.toLowerCase());
  
  bool matchesCategory;
  if (_selectedCategory == "Favorites") {
    matchesCategory = _favoriteIds.contains(product.id);
  } else {
    matchesCategory = _selectedCategory == "All" || product.category == _selectedCategory;
  }

  // --- UPDATED LOCATION LOGIC ---
  bool matchesLocation = true;
  if (!_isGlobal) {
    // If we are in "Local" mode, the product MUST match the user's fetched country
    matchesLocation = product.country == userCountry;
  }
  
  return matchesSearch && matchesCategory && matchesLocation;
}).toList();

// 2. Advanced Sorting Logic
products.sort((a, b) {
  // First Priority: Available items always stay above Sold items
  if (a.isSold != b.isSold) {
    return a.isSold ? 1 : -1; 
  }

  // Second Priority: User's chosen Sort Method
  if (_sortBy == "low") {
    return a.price.compareTo(b.price);
  } else if (_sortBy == "high") {
    return b.price.compareTo(a.price);
  } else {
    // Default: Newest First (Sort by ID or created_at)
    return b.id.compareTo(a.id);
  }
});

// Handle Random separately
if (_sortBy == "random") {
  products.shuffle();
}

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.75,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: products.length,
      itemBuilder: (context, index) => _productCard(products[index]),
    );
  },
),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(String message, {required bool showReset}) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off_rounded, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(message, style: TextStyle(color: Colors.grey[600], fontSize: 16)),
          if (showReset) ...[
            const SizedBox(height: 20),
            TextButton(
              onPressed: _clearFilters,
              child: Text("Clear all filters", style: TextStyle(color: thriftlyTeal, fontWeight: FontWeight.bold)),
            ),
          ]
        ],
      ),
    );
  }

  Widget _buildHeader() {
  return Container(
    padding: const EdgeInsets.only(top: 60, left: 20, right: 20, bottom: 20),
    decoration: BoxDecoration(
      color: thriftlyTeal,
      borderRadius: const BorderRadius.only(
        bottomLeft: Radius.circular(30),
        bottomRight: Radius.circular(30),
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Title and Icons Row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "Find your items",
              style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
            ),
            Row(
              children: [
                IconButton(
                  icon: Icon(_isGlobal ? Icons.public : Icons.location_on, color: Colors.white),
                  onPressed: () => setState(() => _isGlobal = !_isGlobal),
                ),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.sort, color: Colors.white),
                  onSelected: (value) => setState(() => _sortBy = value),
                  itemBuilder: (context) => [
                    const PopupMenuItem(value: "newest", child: Text("Newest First")),
                    const PopupMenuItem(value: "random", child: Text("Discover (Random)")),
                    const PopupMenuItem(value: "low", child: Text("Price: Low to High")),
                    const PopupMenuItem(value: "high", child: Text("Price: High to Low")),
                  ],
                ),
              ],
            ),
          ],
        ),

        // --- NEW: Filter Status Indicators ---
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Wrap(
            spacing: 8,
            children: [
            
              
              // Inside _buildHeader Wrap widget:
               if (!_isLoadingCountry) ...[
                _buildSmallBadge(
               _isGlobal ? "Global Feed" : "Local: $userCountry",
                Icons.language,
                ),
                _buildSmallBadge(
                _getSortLabel(_sortBy),
               Icons.filter_list_rounded,
              ),
]
            ],
          ),
        ),

        // Search Bar
        TextField(
          controller: _searchCtrl,
          onChanged: (value) => setState(() => _searchQuery = value),
          decoration: InputDecoration(
            hintText: "Search thrift items...",
            prefixIcon: const Icon(Icons.search, color: Colors.grey),
            fillColor: Colors.white,
            filled: true,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
          ),
        ),
        const SizedBox(height: 20),
          SizedBox(
            height: 40,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _displayCategories.length,
              itemBuilder: (context, index) {
                final cat = _displayCategories[index];
                final isSelected = _selectedCategory == cat;
                return Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: ChoiceChip(
                    label: Text(cat),
                    selected: isSelected,
                    onSelected: (selected) => setState(() => _selectedCategory = cat),
                    selectedColor: Colors.white,
                    backgroundColor: Colors.white.withValues(alpha: 0.2),
                    labelStyle: TextStyle(
                      color: isSelected ? thriftlyTeal : Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    side: BorderSide.none,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _productCard(Product product) {
    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => ProductDetailScreen(product: product)),
      ),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10)],
        ),
        child: Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  // 1. The Image
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                      child: ColorFiltered(
                        colorFilter: product.isSold 
                          ? ColorFilter.mode(Colors.black.withValues(alpha: 0.3), BlendMode.darken)
                          : const ColorFilter.mode(Colors.transparent, BlendMode.multiply),
                        child: product.imageUrls.isNotEmpty
                            ? Image.network(product.imageUrls.first, fit: BoxFit.cover)
                            : Container(color: Colors.grey[200], child: const Icon(Icons.image)),
                      ),
                    ),
                  ),

                  // 2. Favorite Heart (THIS FIXES THE UNUSED ELEMENT ERROR)
                  if (!product.isSold)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: GestureDetector(
                        onTap: () => _toggleFavorite(product.id), // Calling the function here
                        child: CircleAvatar(
                          radius: 16,
                          backgroundColor: Colors.white.withValues(alpha: 0.8),
                          child: Icon(
                            _favoriteIds.contains(product.id) ? Icons.favorite : Icons.favorite_border,
                            color: _favoriteIds.contains(product.id) ? Colors.red : Colors.grey,
                            size: 18,
                          ),
                        ),
                      ),
                    ),

                  // 3. Condition Tag (Hide if sold)
                  if (!product.isSold)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: _getConditionColor(product.condition).withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          product.condition,
                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),

                  // 4. THE BOLD RED SOLD BANNER
                  if (product.isSold)
                    Center(
                      child: Transform.rotate(
                        angle: -0.15,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.red[700], // Bold Red
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: Colors.white, width: 2.5),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.3),
                                blurRadius: 4,
                                offset: const Offset(2, 2),
                              ),
                            ],
                          ),
                          child: const Text(
                            "SOLD",
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.title,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    product.formattedPrice,
                    style: TextStyle(color: thriftlyTeal, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getConditionColor(String condition) {
    switch (condition) {
      case 'New': return Colors.green;
      case 'Good': return Colors.orange;
      case 'Fair': return Colors.red;
      default: return Colors.grey;
    }
  }

Widget _buildSmallBadge(String label, IconData icon) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: Colors.white70),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    ),
  );
}

  Future<void> _fetchUserCountry() async {
  final user = supabase.auth.currentUser;
  if (user == null) return;

  try {
    final data = await supabase
        .from('profiles')
        .select('country')
        .eq('id', user.id)
        .single();

    if (mounted) {
      setState(() {
        userCountry = data['country'] ?? "Global"; 
        _isLoadingCountry = false;
      });
    }
  } catch (e) {
    debugPrint("Error fetching country: $e");
    if (mounted) setState(() => _isLoadingCountry = false);
  }
}
  Future<void> _toggleFavorite(String productId) async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return;

    final isCurrentlyFavorited = _favoriteIds.contains(productId);

    setState(() {
      if (isCurrentlyFavorited) {
        _favoriteIds.remove(productId);
      } else {
        _favoriteIds.add(productId);
      }
    });

    try {
      if (isCurrentlyFavorited) {
        await supabase.from('favorites').delete().eq('user_id', userId).eq('product_id', productId);
      } else {
        await supabase.from('favorites').insert({'user_id': userId, 'product_id': productId});
      }
    } catch (e) {
      setState(() {
        if (isCurrentlyFavorited) {
          _favoriteIds.add(productId);
        } else {
          _favoriteIds.remove(productId);
        }
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Failed to update favorite")));
    }
  }
}