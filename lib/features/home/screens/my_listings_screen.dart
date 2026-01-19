import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../home/models/product_model.dart';
import '../../home/screens/add_product_screen.dart';

class MyListingsScreen extends StatefulWidget {
  const MyListingsScreen({super.key});

  @override
  State<MyListingsScreen> createState() => _MyListingsScreenState();
  
}

class _MyListingsScreenState extends State<MyListingsScreen> {
  
  final supabase = Supabase.instance.client;
  String _searchQuery = "";
  final Color thriftlyTeal = const Color(0xFF008080);
  

  // Function to show the "Deleting..." popup
  void _showLoadingDialog() {
    showDialog(
      context: context,
      barrierDismissible: false, // User must wait
      builder: (context) => AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(color: thriftlyTeal),
            const SizedBox(width: 20),
            const Text("Deleting item...", style: TextStyle(fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final userId = supabase.auth.currentUser?.id;

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text("Manage My Listings", style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0.5,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              onChanged: (val) => setState(() => _searchQuery = val),
              decoration: InputDecoration(
                hintText: "Search my items...",
                prefixIcon: const Icon(Icons.search),
                contentPadding: EdgeInsets.zero,
                filled: true,
                fillColor: Colors.grey[100],
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
          ),
        ),
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: supabase
    .from('products')
    .stream(primaryKey: ['id']) // Make sure this matches your DB exactly
    .eq('seller_id', userId ?? ''),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return _buildEmptyState();
          }

          final myProducts = snapshot.data!
              .map((item) => Product.fromMap(item))
              .where((p) => p.title.toLowerCase().contains(_searchQuery.toLowerCase()))
              .toList();

          if (myProducts.isEmpty) return _buildEmptyState();

          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: myProducts.length,
            itemBuilder: (context, index) {
              final item = myProducts[index];
              return ListingItem(
                key: ValueKey(item.id),
                product: item,
                onDelete: () => _handleDelete(item),
                onToggleStatus: (newStatus) => _toggleSoldStatus(item, newStatus),
                thriftlyTeal: thriftlyTeal,
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _toggleSoldStatus(Product product, bool isSold) async {
    try {
      await supabase.from('products').update({'is_sold': isSold}).eq('id', product.id);
    } catch (e) {
      _showSnackBar("Update failed", isError: true);
    }
  }

  // Handles the full deletion flow: Confirm -> Loading Popup -> Delete
  Future<void> _handleDelete(Product product) async {
  // 1. Confirmation Dialog
  final confirm = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text("Delete Listing?"),
      content: Text("Are you sure you want to delete '${product.title}'?"),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancel")),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
          onPressed: () => Navigator.pop(context, true),
          child: const Text("Delete"),
        ),
      ],
    ),
  );

  if (confirm != true) return;

  // 2. Show the "Deleting..." loading popup
  _showLoadingDialog();

  try {
    // 3. Delete from Database
    await supabase.from('products').delete().eq('id', product.id);
    
    // 4. Close the loading popup
    if (mounted) Navigator.pop(context); 

    // 5. Success Feedback
    _showSnackBar("Listing removed successfully");

    /* Note: If you ran 'REPLICA IDENTITY FULL' in the SQL editor, 
       the item below will vanish INSTANTLY because of the StreamBuilder.
    */
  } catch (e) {
    if (mounted) Navigator.pop(context); // Close loading popup on error
    _showSnackBar("Error deleting item: $e", isError: true);
  }
}

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: isError ? Colors.red : thriftlyTeal, behavior: SnackBarBehavior.floating),
    );
  }

  Widget _buildEmptyState() {
    return Center(child: Text("No items found", style: TextStyle(color: Colors.grey[400])));
  }
}

class ListingItem extends StatefulWidget {
  final Product product;
  final VoidCallback onDelete;
  final Function(bool) onToggleStatus;
  final Color thriftlyTeal;

  const ListingItem({
    super.key,
    required this.product,
    required this.onDelete,
    required this.onToggleStatus,
    required this.thriftlyTeal,
  });

  @override
  State<ListingItem> createState() => _ListingItemState();
}

class _ListingItemState extends State<ListingItem> {
  late bool _localIsSold;

  @override
  void initState() {
    super.initState();
    _localIsSold = widget.product.isSold;
  }

  @override
  void didUpdateWidget(ListingItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.product.isSold != widget.product.isSold) {
      _localIsSold = widget.product.isSold;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0.5,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: ListTile(
          // --- UPDATED LEADING WITH SOLD BANNER ---
          leading: SizedBox(
            width: 60,
            height: 60,
            child: Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: ColorFiltered(
                    colorFilter: _localIsSold
                        ? ColorFilter.mode(Colors.black.withValues(alpha: .3), BlendMode.darken)
                        : const ColorFilter.mode(Colors.transparent, BlendMode.multiply),
                    child: widget.product.imageUrls.isNotEmpty
                        ? Image.network(widget.product.imageUrls.first, width: 60, height: 60, fit: BoxFit.cover)
                        : Container(width: 60, height: 60, color: Colors.grey[200], child: const Icon(Icons.image)),
                  ),
                ),
                if (_localIsSold)
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        "SOLD",
                        style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // ------------------------------------------
          title: Text(
            widget.product.title,
            style: const TextStyle(fontWeight: FontWeight.bold),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Text(
                widget.product.formattedPrice, // Using your new professional getter
                style: TextStyle(color: widget.thriftlyTeal, fontWeight: FontWeight.bold),
              ),
              Row(
                children: [
                  Text(
                    _localIsSold ? "Marked as Sold" : "Available",
                    style: TextStyle(color: _localIsSold ? Colors.red : Colors.green, fontSize: 12),
                  ),
                  Transform.scale(
                    scale: 0.6,
                    child: Switch(
                      value: _localIsSold,
                      onChanged: (val) {
                        setState(() => _localIsSold = val);
                        widget.onToggleStatus(val);
                      },
                      activeThumbColor: Colors.red,
                      activeTrackColor: Colors.red.withValues(alpha: 0.2),
                      inactiveThumbColor: Colors.green,
                      inactiveTrackColor: Colors.green.withValues(alpha: 0.2),
                    ),
                  ),
                ],
              ),
            ],
          ),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                child: IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  icon: const Icon(Icons.edit_outlined, color: Colors.blue, size: 20),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => AddProductScreen(productToEdit: widget.product),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                  onPressed: widget.onDelete,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}