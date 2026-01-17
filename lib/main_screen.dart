import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart'; // Added for the StreamBuilder
import '../features/home/screens/home_screen.dart';
import '../features/home/screens/add_product_screen.dart';
import '../features/home/screens/profile_screen.dart';
import '../features/home/screens/cart_screen.dart'; // Import the actual CartScreen

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;
  final PageController _pageController = PageController();
  final Color thriftlyTeal = const Color(0xFF008080);
  final supabase = Supabase.instance.client;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  void _onItemTapped(int index) {
    _pageController.jumpToPage(index);
  }

  // Helper to switch to Home Tab
  void _goToHomeTab() {
    _onItemTapped(0); 
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> screens = [
      const HomeScreen(),
      const CartScreen(), // Replaced placeholder with actual CartScreen
      AddProductScreen(
        onUploadComplete: _goToHomeTab,
      ),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: PageView(
        controller: _pageController,
        physics: const NeverScrollableScrollPhysics(),
        onPageChanged: _onPageChanged,
        children: screens,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        selectedItemColor: thriftlyTeal,
        unselectedItemColor: Colors.grey,
        showSelectedLabels: true,
        showUnselectedLabels: false,
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined), 
            activeIcon: Icon(Icons.home), 
            label: 'Home'
          ),
          
          // --- UPDATED CART ITEM WITH REAL-TIME BADGE ---
          BottomNavigationBarItem(
            icon: StreamBuilder<List<Map<String, dynamic>>>(
              stream: supabase
                  .from('cart')
                  .stream(primaryKey: ['id'])
                  .eq('user_id', supabase.auth.currentUser?.id ?? ''),
              builder: (context, snapshot) {
                int count = snapshot.data?.length ?? 0;
                return Badge(
                  label: Text(count.toString()),
                  isLabelVisible: count > 0,
                  backgroundColor: Colors.red,
                  child: const Icon(Icons.shopping_cart_outlined),
                );
              },
            ),
            activeIcon: StreamBuilder<List<Map<String, dynamic>>>(
              stream: supabase
                  .from('cart')
                  .stream(primaryKey: ['id'])
                  .eq('user_id', supabase.auth.currentUser?.id ?? ''),
              builder: (context, snapshot) {
                int count = snapshot.data?.length ?? 0;
                return Badge(
                  label: Text(count.toString()),
                  isLabelVisible: count > 0,
                  backgroundColor: Colors.red,
                  child: const Icon(Icons.shopping_cart),
                );
              },
            ),
            label: 'Cart',
          ),

          const BottomNavigationBarItem(
            icon: Icon(Icons.add_circle_outline), 
            activeIcon: Icon(Icons.add_circle), 
            label: 'Sell'
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.person_outline), 
            activeIcon: Icon(Icons.person), 
            label: 'Profile'
          ),
        ],
      ),
    );
  }
}