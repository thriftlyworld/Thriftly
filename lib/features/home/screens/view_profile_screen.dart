import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/product_model.dart';
import 'product_detail_screen.dart';

class ViewProfileScreen extends StatefulWidget {
  final String sellerId; // We pass the ID to fetch the specific user

  const ViewProfileScreen({super.key, required this.sellerId});

  @override
  State<ViewProfileScreen> createState() => _ViewProfileScreenState();
}

class _ViewProfileScreenState extends State<ViewProfileScreen> {
  final supabase = Supabase.instance.client;
  final Color thriftlyTeal = const Color(0xFF008080);
  late final Stream<List<Map<String, dynamic>>> _profileStream;

  @override
  void initState() {
    super.initState();
    // Listen to changes for THIS specific seller
    _profileStream = supabase
        .from('profiles')
        .stream(primaryKey: ['id'])
        .eq('id', widget.sellerId)
        .limit(1);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        title: const Text("Seller Profile"),
        centerTitle: true,
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _profileStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text("Seller not found"));
          }

          final profile = snapshot.data!.first;

          return SingleChildScrollView(
            child: Column(
              children: [
                // --- PROFILE HEADER ---
                _buildProfileHeader(profile),

                const Divider(height: 40, thickness: 1, indent: 20, endIndent: 20),

                // --- SELLER'S LISTINGS TITLE ---
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      const Text(
                        "Items for Sale",
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const Spacer(),
                      _buildBadge("${profile['username']}'s Shop"),
                    ],
                  ),
                ),

                // --- SELLER'S PRODUCTS GRID ---
                _buildSellerProductsGrid(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildProfileHeader(Map<String, dynamic> profile) {
    return Container(
      padding: const EdgeInsets.all(20),
      width: double.infinity,
      child: Column(
        children: [
          CircleAvatar(
            radius: 50,
            backgroundColor: thriftlyTeal.withValues(alpha: 0.1),
            backgroundImage: profile['avatar_url'] != null
                ? NetworkImage(profile['avatar_url'])
                : null,
            child: profile['avatar_url'] == null
                ? Icon(Icons.person, size: 50, color: thriftlyTeal)
                : null,
          ),
          const SizedBox(height: 16),
          Text(
            profile['username'] ?? "Anonymous User",
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          if (profile['location'] != null) ...[
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.location_on_outlined, size: 16, color: Colors.grey[600]),
                Text(
                  profile['location'],
                  style: TextStyle(color: Colors.grey[600]),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              profile['bio'] ?? "No bio available yet.",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[800], height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSellerProductsGrid() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: supabase.from('products').select().eq('seller_id', widget.sellerId),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox(height: 200);
        
        final products = snapshot.data!.map((p) => Product.fromMap(p)).toList();

        if (products.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(40),
            child: Text("This seller has no listings yet."),
          );
        }

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: 0.75,
            crossAxisSpacing: 15,
            mainAxisSpacing: 15,
          ),
          itemCount: products.length,
          itemBuilder: (context, index) {
            final product = products[index];
            return GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => ProductDetailScreen(product: product)),
              ),
              child: _buildCompactProductCard(product),
            );
          },
        );
      },
    );
  }

  Widget _buildCompactProductCard(Product product) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(product.imageUrls.first, fit: BoxFit.cover, width: double.infinity),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          product.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        Text(
          "\$${product.price.toStringAsFixed(2)}",
          style: TextStyle(color: thriftlyTeal, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget _buildBadge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: thriftlyTeal.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(color: thriftlyTeal, fontSize: 12, fontWeight: FontWeight.bold),
      ),
    );
  }
}