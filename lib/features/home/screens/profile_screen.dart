import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'my_listings_screen.dart';
import 'liked_items_screen.dart';
import 'account_settings_screen.dart';
import 'help_center_screen.dart';


class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  final Color thriftlyTeal = const Color(0xFF008080);

  // Helper to fetch counts from Supabase
  Future<Map<String, int>> _getStats() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return {'listings': 0, 'favorites': 0};

    // Fetch listing count
    final listings = await Supabase.instance.client
        .from('products')
        .select('id')
        .eq('seller_id', user.id);

    // Fetch favorites count
    final favorites = await Supabase.instance.client
        .from('favorites')
        .select('id')
        .eq('user_id', user.id);

    return {
      'listings': (listings as List).length,
      'favorites': (favorites as List).length,
    };
  }

  Future<void> _handleLogout(BuildContext context) async {
    await Supabase.instance.client.auth.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("My Profile", style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.black,
      ),
      body: SingleChildScrollView( // Added scrollability just in case
        child: Column(
          children: [
            const SizedBox(height: 20),
            // --- AVATAR & EMAIL ---
            Center(
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 55,
                    backgroundColor: thriftlyTeal.withValues(alpha: .1),
                    child: CircleAvatar(
                      radius: 50,
                      backgroundColor: thriftlyTeal,
                      child: const Icon(Icons.person, size: 50, color: Colors.white),
                    ),
                  ),
                  const SizedBox(height: 15),
                  Text(
                    user?.email?.split('@')[0] ?? "Thrifter", // Display username part of email
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  Text(user?.email ?? "", style: const TextStyle(color: Colors.grey)),
                ],
              ),
            ),
            
            const SizedBox(height: 30),

            // --- STATS ROW ---
            FutureBuilder<Map<String, int>>(
              future: _getStats(),
              builder: (context, snapshot) {
                final listings = snapshot.data?['listings'] ?? 0;
                final favorites = snapshot.data?['favorites'] ?? 0;
                
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildStatColumn("Listings", listings.toString()),
                    Container(width: 1, height: 30, color: Colors.grey[300]),
                    _buildStatColumn("Favorites", favorites.toString()),
                  ],
                );
              },
            ),

            const SizedBox(height: 40),

            // --- MENU OPTIONS ---
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  _profileTile(Icons.shopping_bag_outlined, "My Listings", () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const MyListingsScreen()),
                    );
                  }),
                  
                  _profileTile(Icons.favorite_border, "Liked Items", () {
  Navigator.push(
    context,
    MaterialPageRoute(builder: (context) => const LikedItemsScreen()),
  );
}),

                  _profileTile(Icons.settings_outlined, "Account Settings", () {
  Navigator.push(
    context,
    MaterialPageRoute(builder: (context) => const AccountSettingsScreen()),
  );
}),
                        
                         


                   _profileTile(Icons.help_outline, "Help Center", () {
                     Navigator.push(
                       context,
                          MaterialPageRoute(builder: (context) => const HelpCenterScreen()),
                              );
                                }),
const SizedBox(height: 20),
const Divider(),
                  _profileTile(
                    Icons.logout, 
                    "Log Out", 
                    () => _handleLogout(context), 
                    isDestructive: true
                  ),

                  
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatColumn(String label, String count) {
    return Column(
      children: [
        Text(count, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 14)),
      ],
    );
  }

  Widget _profileTile(IconData icon, String title, VoidCallback onTap, {bool isDestructive = false}) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 0, vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: isDestructive ? Colors.red[50] : Colors.grey[100],
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: isDestructive ? Colors.red : thriftlyTeal),
      ),
      title: Text(
        title, 
        style: TextStyle(
          color: isDestructive ? Colors.red : Colors.black87,
          fontWeight: FontWeight.w600
        )
      ),
      trailing: const Icon(Icons.chevron_right, size: 20, color: Colors.grey),
      onTap: onTap,
    );
  }
}