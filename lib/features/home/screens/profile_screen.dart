import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'my_listings_screen.dart';
import 'liked_items_screen.dart';
import 'account_settings_screen.dart';
import 'help_center_screen.dart';
import 'edit_profile_screen.dart'; // Ensure this is imported

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final Color thriftlyTeal = const Color(0xFF008080);
  final supabase = Supabase.instance.client;

  // Stream to listen to profile changes in Realtime
  // 1. Make the stream nullable to handle the "logged out" state safely
Stream<List<Map<String, dynamic>>>? _profileStream;

@override
void initState() {
  super.initState();
  _initializeProfileStream();
}

void _initializeProfileStream() {
  final user = supabase.auth.currentUser;
  if (user != null) {
    // Initialize the stream only if the user exists
    _profileStream = supabase
        .from('profiles')
        .stream(primaryKey: ['id'])
        .eq('id', user.id)
        .limit(1);
  }
}

  Future<Map<String, int>> _getStats() async {
    final user = supabase.auth.currentUser;
    if (user == null) return {'listings': 0, 'favorites': 0};

    final listings = await supabase.from('products').select('id').eq('seller_id', user.id);
    final favorites = await supabase.from('favorites').select('id').eq('user_id', user.id);

    return {
      'listings': (listings as List).length,
      'favorites': (favorites as List).length,
    };
  }

  Future<void> _handleLogout(BuildContext context) async {
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text("Log Out"),
      content: const Text("Are you sure you want to log out of your account?"),
      actions: [
        // --- CANCEL BUTTON ---
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("Cancel", style: TextStyle(color: Colors.grey)),
        ),
        // --- LOGOUT BUTTON ---
        TextButton(
          onPressed: () async {
            Navigator.pop(context); // Close the dialog
            await supabase.auth.signOut();
            // Optional: If you aren't using an Auth state listener in main.dart, 
            // navigate to login here:
            // Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
          },
          child: const Text(
            "Log Out", 
            style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)
          ),
        ),
      ],
    ),
  );
}

  @override
  Widget build(BuildContext context) {

    if (_profileStream == null) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("My Profile", style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.black,
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
         stream: _profileStream,
      builder: (context, snapshot) {
        // Handle loading state
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        // 3. Use safe access for profile data
        final profile = snapshot.data?.firstOrNull;
        final username = profile?['username'] ?? "Thrifter";
        final avatarUrl = profile?['avatar_url'];

          return SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 20),
                
                // --- DYNAMIC AVATAR & NAME ---
                GestureDetector(
                  onTap: () => Navigator.push(
                    context, 
                    MaterialPageRoute(builder: (context) => const EditProfileScreen())
                  ),
                  child: Column(
                    children: [
                      Stack(
                        children: [
                          CircleAvatar(
                            radius: 55,
                            backgroundColor: thriftlyTeal.withValues(alpha: .1),
                            child: CircleAvatar(
                              radius: 50,
                              backgroundColor: Colors.grey[200],
                              backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl) : null,
                              child: avatarUrl == null 
                                  ? const Icon(Icons.person, size: 50, color: Colors.grey) 
                                  : null,
                            ),
                          ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: CircleAvatar(
                              radius: 15,
                              backgroundColor: thriftlyTeal,
                              child: const Icon(Icons.edit, size: 15, color: Colors.white),
                            ),
                          )
                        ],
                      ),
                      const SizedBox(height: 15),
                      Text(
                        username,
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        supabase.auth.currentUser?.email ?? "", 
                        style: const TextStyle(color: Colors.grey)
                      ),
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
                        Navigator.push(context, MaterialPageRoute(builder: (context) => const MyListingsScreen()));
                      }),
                      _profileTile(Icons.favorite_border, "Liked Items", () {
                        Navigator.push(context, MaterialPageRoute(builder: (context) => const LikedItemsScreen()));
                      }),
                      _profileTile(Icons.settings_outlined, "Account Settings", () {
                        Navigator.push(context, MaterialPageRoute(builder: (context) => const AccountSettingsScreen()));
                      }),
                      _profileTile(Icons.help_outline, "Help Center", () {
                        Navigator.push(context, MaterialPageRoute(builder: (context) => const HelpCenterScreen()));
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
          );
        },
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
      contentPadding: EdgeInsets.zero,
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