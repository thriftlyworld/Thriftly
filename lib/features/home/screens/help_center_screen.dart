import 'package:flutter/material.dart';

class HelpCenterScreen extends StatelessWidget {
  const HelpCenterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const Color thriftlyTeal = Color(0xFF008080);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Help Center", style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0.5,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          const Text(
            "Frequently Asked Questions",
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          
          _buildFAQTile(
            "How do I list an item?",
            "Tap the '+' icon in the center of the navigation bar, fill in the details, add photos, and hit 'List Item'.",
          ),
          _buildFAQTile(
            "Is there a fee for selling?",
            "Thriftly is currently free to use! We don't take a commission on your sales.",
          ),
          _buildFAQTile(
            "How do I mark an item as sold?",
            "Go to 'Manage My Listings' in your profile and toggle the switch next to the item.",
          ),
          _buildFAQTile(
            "How do I buy an item?",
            "Browse the home feed, tap on an item you like, and use the 'Contact Seller' button to arrange a purchase.",
          ),
          _buildFAQTile(
            "Is my data safe?",
            "Yes, we use Supabase's secure authentication and database encryption to keep your information private.",
          ),

          const SizedBox(height: 40),
          const Center(
            child: Text("Still need help?", style: TextStyle(color: Colors.grey)),
          ),
          const SizedBox(height: 8),
          Center(
            child: ElevatedButton.icon(
              onPressed: () {
                // Future: Add email support logic
              },
              icon: const Icon(Icons.email_outlined),
              label: const Text("Contact Support"),
              style: ElevatedButton.styleFrom(
                backgroundColor: thriftlyTeal,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFAQTile(String question, String answer) {
    return ExpansionTile(
      title: Text(
        question,
        style: const TextStyle(fontWeight: FontWeight.w500, color: Colors.black87),
      ),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Text(
            answer,
            style: TextStyle(color: Colors.grey[700], height: 1.4),
          ),
        ),
      ],
    );
  }
}