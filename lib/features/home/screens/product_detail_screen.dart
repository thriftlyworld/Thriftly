import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/product_model.dart';
import 'view_profile_screen.dart';


class ProductDetailScreen extends StatefulWidget {
  final Product product;
  const ProductDetailScreen({super.key, required this.product});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  int _currentPage = 0;
  final Color thriftlyTeal = const Color(0xFF008080);
  final supabase = Supabase.instance.client;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true, // Allows image to go under status bar
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: CircleAvatar(
            backgroundColor: Colors.white.withValues(alpha: .9),
            child: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.black),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: CircleAvatar(
              backgroundColor: Colors.white.withValues(alpha: .9),
              child: IconButton(
                icon: const Icon(Icons.share_outlined, color: Colors.black),
                onPressed: () { /* Share logic */ },
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- IMAGE CAROUSEL ---
            _buildImageCarousel(),

            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // --- TITLE & PRICE ---
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          widget.product.title,
                          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                        ),
                      ),
                      Text(
      widget.product.formattedPrice, // <--- Now uses your robust formatter!
      style: TextStyle(
        fontSize: 24, 
        fontWeight: FontWeight.bold, 
        color: thriftlyTeal
      ),
    ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Divider(),
                  const SizedBox(height: 8),
                  
                  // --- TAGS (Category & Condition) ---
                  Row(
                    children: [
                      _buildChip(widget.product.category, Colors.grey[200]!, Colors.black87),
                      const SizedBox(width: 8),
                      _buildChip(widget.product.condition, thriftlyTeal.withValues(alpha: .1), thriftlyTeal),
                    ],
                  ),

                  const Divider(height: 40),

                  // --- DESCRIPTION ---
                  const Text("Description", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  Text(
                    widget.product.description,
                    style: TextStyle(fontSize: 16, height: 1.5, color: Colors.grey[800]),
                  ),

                  const SizedBox(height: 30),

                  // --- SELLER INFO SECTION ---
                  _buildSellerSection(),

                  const SizedBox(height: 30),

                  // --- SAFE BUYING TIP ---
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.amber[50],
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: Colors.amber[200]!),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.verified_user_outlined, color: Colors.amber[800]),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            "Meet in a public place and inspect the item before paying.",
                            style: TextStyle(fontSize: 13, color: Colors.black87),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 100), // Space for bottom bar
                ],
              ),
            ),
          ],
        ),
      ),
      bottomSheet: _buildBottomAction(),
    );
  }

  Widget _buildImageCarousel() {
    return Stack(
      children: [
        SizedBox(
          height: 450,
          child: PageView.builder(
            itemCount: widget.product.imageUrls.length,
            onPageChanged: (i) => setState(() => _currentPage = i),
            itemBuilder: (context, index) => Image.network(widget.product.imageUrls[index], fit: BoxFit.cover),
          ),
        ),
        if (widget.product.imageUrls.length > 1)
          Positioned(
            bottom: 30,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                widget.product.imageUrls.length,
                (index) => AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: _currentPage == index ? 20 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _currentPage == index ? thriftlyTeal : Colors.white.withValues(alpha: .5),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildChip(String label, Color bg, Color text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: TextStyle(color: text, fontWeight: FontWeight.bold, fontSize: 12)),
    );
  }

  Widget _buildSellerSection() {
    return Row(
      children: [
        CircleAvatar(
          radius: 25,
          backgroundColor: thriftlyTeal,
          child: const Icon(Icons.person, color: Colors.white),
        ),
        const SizedBox(width: 15),
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Seller Details", style: TextStyle(color: Colors.grey, fontSize: 12)),
            Text("Verified Thrifter", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        const Spacer(),
        OutlinedButton(
  onPressed: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ViewProfileScreen(sellerId: widget.product.sellerId),
      ),
    );
  },
  style: OutlinedButton.styleFrom(
    side: BorderSide(color: thriftlyTeal),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
  ),
  child: Text("View Profile", style: TextStyle(color: thriftlyTeal)),
)
      ],
    );
  }

  bool _isAddingToCart = false; // Add this variable at the top of your State class

  Widget _buildBottomAction() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .05), 
            blurRadius: 10, 
            offset: const Offset(0, -5)
          )
        ],
      ),
      child: Row(
        children: [
          // --- CART BUTTON ---
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey[300]!),
              borderRadius: BorderRadius.circular(15),
            ),
            child: IconButton(
              icon: _isAddingToCart 
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.shopping_cart_outlined, color: Colors.black87),
              onPressed: _isAddingToCart ? null : _addToCart,
            ),
          ),
          const SizedBox(width: 15),
          // --- CONTACT SELLER BUTTON ---
          Expanded(
            child: ElevatedButton(
              onPressed: () { /* Contact logic */ },
              style: ElevatedButton.styleFrom(
                backgroundColor: thriftlyTeal,
                minimumSize: const Size(double.infinity, 55),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                elevation: 0,
              ),
              child: const Text(
                "Contact Seller", 
                style: TextStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold)
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- ADD TO CART LOGIC ---
  Future<void> _addToCart() async {
  final userId = supabase.auth.currentUser?.id;
  if (userId == null) {
    _showSnackBar("Please login to add items to cart", isError: true);
    return;
  }

  setState(() => _isAddingToCart = true);

  try {
    // MATCHING YOUR SCHEMA: Using 'created_at' instead of 'added_at'
    await supabase.from('cart').insert({
      'user_id': userId,
      'product_id': widget.product.id,
      // 'created_at' is handled by your DB default, but you can pass it manually:
      'created_at': DateTime.now().toIso8601String(), 
    });

    if (mounted) {
      _showSnackBar("${widget.product.title} added to cart!");
    }
  } catch (e) {
    // If user tries to add the same item twice, the 'unique' constraint triggers an error
    if (mounted) {
      _showSnackBar("This item is already in your cart", isError: true);
    }
  } finally {
    if (mounted) setState(() => _isAddingToCart = false);
  }
}

// Reusable snackbar helper for this screen
void _showSnackBar(String message, {bool isError = false}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor: isError ? Colors.red : thriftlyTeal,
      duration: const Duration(seconds: 2),
    ),
  );
}
}