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
  final Color thriftlyTeal = const Color(0xFF008080);
  final supabase = Supabase.instance.client;

  final Set<String> _favoriteIds = {};

 // "none" = default (newest), "low" = Price: Low to High, "high" = Price: High to Low
String _sortBy = "none";


  String _searchQuery = ""; 
  final TextEditingController _searchCtrl = TextEditingController();
  
  String _selectedCategory = "All";
 final List<String> _displayCategories = ['All', 'Clothing', 'Shoes', 'Accessories', 'Electronics', 'Other'];
 
  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }
  
  @override
void initState() {
  super.initState();
  _fetchFavorites();
}

Future<void> _fetchFavorites() async {
  final userId = supabase.auth.currentUser?.id;
  if (userId == null) return;

  final data = await supabase
    .from('favorites')
    .select('product_id')
    .eq('user_id', userId);

// CHECK IF MOUNTED HERE
if (!mounted) return; 

setState(() {
  _favoriteIds.addAll(
    (data as List).map((fav) => fav['product_id'].toString()),
  );
});
}


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: Column(
        children: [
          _buildHeader(), // Categories are now inside here
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                setState(() {});
                await Future.delayed(const Duration(seconds: 1));
              },
              color: thriftlyTeal,
              child: StreamBuilder<List<Map<String, dynamic>>>(
                stream: supabase.from('products').stream(primaryKey: ['id']),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return const Center(child: Text("No items for sale yet!"));
                  }

                  // 1. Convert and Filter
                  final products = snapshot.data!
    .map((item) => Product.fromMap(item))
    .where((product) {
      // 1. Check Search Match
      final matchesSearch = product.title.toLowerCase().contains(_searchQuery.toLowerCase());
      
      // 2. Check Category Match (including the special Favorites case)
      bool matchesCategory;
      if (_selectedCategory == "Favorites") {
        matchesCategory = _favoriteIds.contains(product.id);
      } else {
        matchesCategory = _selectedCategory == "All" || product.category == _selectedCategory;
      }
      
      // 3. Combine everything with the Sold check
      // We only return true if it matches search, category, AND is not sold
      return matchesSearch && matchesCategory && !product.isSold;
      
    }).toList();

// 2. Sorting Logic (Keep this as is)
if (_sortBy == "low") {
  products.sort((a, b) => a.price.compareTo(b.price));
} else if (_sortBy == "high") {
  products.sort((a, b) => b.price.compareTo(a.price));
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
    // --- UPDATED TITLE SECTION WITH SORT BUTTON ---
    Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          "Find your items",
          style: TextStyle(
              color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
        ),
        PopupMenuButton<String>(
          icon: const Icon(Icons.sort, color: Colors.white),
          tooltip: "Sort by price",
          onSelected: (value) {
            setState(() => _sortBy = value);
          },
          itemBuilder: (context) => [
            const PopupMenuItem(value: "none", child: Text("Newest First")),
            const PopupMenuItem(value: "low", child: Text("Price: Low to High")),
            const PopupMenuItem(value: "high", child: Text("Price: High to Low")),
          ],
        ),
      ],
    ),
    // ----------------------------------------------
    const SizedBox(height: 15),
    TextField(
      controller: _searchCtrl,
      onChanged: (value) {
        setState(() {
          _searchQuery = value;
        });
      },
      decoration: InputDecoration(
        hintText: "Search thrift items...",
        prefixIcon: const Icon(Icons.search, color: Colors.grey),
        suffixIcon: _searchQuery.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.cancel, color: Colors.grey),
                onPressed: () {
                  _searchCtrl.clear();
                  setState(() {
                    _searchQuery = "";
                  });
                },
              )
            : null,
        fillColor: Colors.white,
        filled: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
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
              onSelected: (selected) {
                setState(() => _selectedCategory = cat);
              },
              selectedColor: Colors.white,
              backgroundColor: const Color.fromARGB(255, 100, 100, 100).withValues(alpha: 0.2),
              labelStyle: TextStyle(
                color: isSelected ? thriftlyTeal : const Color.fromARGB(255, 0, 0, 0),
                fontWeight: FontWeight.bold,
              ),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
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

  Color _getConditionColor(String condition) {
    switch (condition) {
      case 'New': return Colors.green;
      case 'Good': return Colors.orange;
      case 'Fair': return Colors.red;
      default: return Colors.grey;
    }
  }

  Widget _productCard(Product product) {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ProductDetailScreen(product: product),
          ),
        );
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: .05), 
              blurRadius: 10
            )
          ],
        ),
        child: Column(
          children: [
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                      // --- FIXED IMAGE LOGIC ---
                      child: product.imageUrls.isNotEmpty
                          ? Image.network(
                              product.imageUrls.first, // Show the first image in the list
                              fit: BoxFit.cover,
                              loadingBuilder: (context, child, loadingProgress) {
                                if (loadingProgress == null) return child;
                                return Center(child: CircularProgressIndicator(value: loadingProgress.expectedTotalBytes != null ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes! : null));
                              },
                              errorBuilder: (context, error, stackTrace) => Container(
                                color: Colors.grey[200],
                                child: const Icon(Icons.broken_image, color: Colors.grey),
                              ),
                            )
                          : Container(
                              color: Colors.grey[200],
                              child: const Icon(Icons.image, color: Colors.grey),
                            ),
                    ),
                  ),
                  
                      // Inside your _productCard method, within the Stack:
Stack(
  children: [
    Positioned.fill(
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        child: product.imageUrls.isNotEmpty
            ? Image.network(product.imageUrls.first, fit: BoxFit.cover)
            : Container(color: Colors.grey[200]),
      ),
    ),
    
    // --- NEW FAVORITE HEART ICON ---
    Positioned(
      top: 8,
      left: 8,
      child: GestureDetector(
        // Inside the heart icon GestureDetector
onTap: () => _toggleFavorite(product.id),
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
    
    // Condition Tag (Already there)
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
  ],
),

                  // Condition Tag
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: _getConditionColor(product.condition).withValues(alpha: .9),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        product.condition,
                        style: const TextStyle(
                          color: Colors.white, 
                          fontSize: 10, 
                          fontWeight: FontWeight.bold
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
                    "\$${product.price.toStringAsFixed(2)}",
                    style: TextStyle(
                      color: thriftlyTeal, 
                      fontWeight: FontWeight.bold
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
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
      // Remove from Supabase
      await supabase
          .from('favorites')
          .delete()
          .eq('user_id', userId)
          .eq('product_id', productId);
    } else {
      // Add to Supabase
      await supabase.from('favorites').insert({
        'user_id': userId,
        'product_id': productId,
      });
    }
  } catch (e) {
    // If it fails, revert the UI state
    setState(() {
      if (isCurrentlyFavorited) {
        _favoriteIds.add(productId);
      } else {
        _favoriteIds.remove(productId);
      }
    });

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Failed to update favorite")),
    );
  }
}
}