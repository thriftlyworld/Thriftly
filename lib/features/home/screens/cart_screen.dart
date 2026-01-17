import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final supabase = Supabase.instance.client;
  final Color thriftlyTeal = const Color(0xFF008080);
  late final Stream<List<Map<String, dynamic>>> _cartStream;

  @override
  void initState() {
    super.initState();
    final userId = supabase.auth.currentUser?.id;
    
    // Listening to the 'cart' table. Ensure Realtime is enabled in Supabase Dashboard.
    _cartStream = supabase
        .from('cart')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId ?? '')
        .order('created_at');
  }

  // Logic from your Listing Screen: Show the "Deleting..." popup
  void _showLoadingDialog(String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(color: thriftlyTeal),
            const SizedBox(width: 20),
            Text(message, style: const TextStyle(fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }

  // Logic from your Listing Screen: Handle the removal flow
  Future<void> _handleDelete(String cartEntryId, String productTitle) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Remove from Cart?"),
        content: Text("Are you sure you want to remove '$productTitle'?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Remove"),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    _showLoadingDialog("Removing item...");

    try {
      await supabase.from('cart').delete().eq('id', cartEntryId);
      if (mounted) Navigator.pop(context); // Close loading dialog
      _showSnackBar("Item removed");
    } catch (e) {
      if (mounted) Navigator.pop(context);
      _showSnackBar("Error removing item", isError: true);
    }
  }

  // Logic to clear the entire cart
  Future<void> _handleClearAll() async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Clear All Items?"),
        content: const Text("This will remove everything from your cart."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Clear All", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    _showLoadingDialog("Clearing cart...");
    try {
      await supabase.from('cart').delete().eq('user_id', userId);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) Navigator.pop(context);
      _showSnackBar("Failed to clear cart", isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text("My Cart", style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0.5,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep_outlined, color: Colors.redAccent),
            onPressed: _handleClearAll,
            tooltip: "Clear All",
          ),
        ],
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _cartStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return _buildEmptyCart();
          }

          final cartItems = snapshot.data!;

          return Column(
            children: [
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  itemCount: cartItems.length,
                  itemBuilder: (context, index) {
                    final item = cartItems[index];
                    
                    return FutureBuilder(
                      // Adding a Key ensures Flutter tracks this specific item during deletion
                      key: ValueKey(item['id']), 
                      future: supabase.from('products').select().eq('id', item['product_id']).single(),
                      builder: (context, productSnapshot) {
                        if (!productSnapshot.hasData) return const SizedBox.shrink();
                        final product = productSnapshot.data!;
                        return _buildCartItem(item['id'], product);
                      },
                    );
                  },
                ),
              ),
              _buildTotalSection(cartItems),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCartItem(String cartEntryId, Map<String, dynamic> product) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      elevation: 0,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12), 
          side: BorderSide(color: Colors.grey[200]!)
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                (product['image_urls'] as List).first,
                width: 70, height: 70, fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  width: 70, height: 70, color: Colors.grey[100], 
                  child: const Icon(Icons.image, color: Colors.grey)
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product['title'], 
                    maxLines: 1, 
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)
                  ),
                  const SizedBox(height: 4),
                  Text("\$${product['price']}", 
                    style: TextStyle(color: thriftlyTeal, fontWeight: FontWeight.bold)
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
              onPressed: () => _handleDelete(cartEntryId, product['title']),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTotalSection(List<Map<String, dynamic>> cartItems) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: supabase
          .from('products')
          .select()
          .filter('id', 'in', cartItems.map((item) => item['product_id']).toList()),
      builder: (context, snapshot) {
        double total = 0;
        if (snapshot.hasData) {
          for (var product in snapshot.data!) {
            total += (product['price'] as num).toDouble();
          }
        }

        return Container(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10)],
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Total Estimate", style: TextStyle(fontSize: 16, color: Colors.grey)),
              Text(
                "\$${total.toStringAsFixed(2)}",
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message), 
        backgroundColor: isError ? Colors.red : thriftlyTeal,
        behavior: SnackBarBehavior.floating
      ),
    );
  }

  Widget _buildEmptyCart() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.shopping_basket_outlined, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 16),
          const Text("Your cart is empty", style: TextStyle(color: Colors.grey, fontSize: 16)),
        ],
      ),
    );
  }
}