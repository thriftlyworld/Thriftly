import 'package:flutter/material.dart';

class TermsOfServiceScreen extends StatelessWidget {
  const TermsOfServiceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Terms of Service", style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0.5,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Effective Date: January 2026",
              style: TextStyle(color: Colors.grey, fontSize: 14),
            ),
            const SizedBox(height: 24),
            
            _buildTermSection(
              "1. Acceptance of Terms",
              "By creating an account or using the Thriftly app, you agree to be bound by these Terms of Service and all applicable laws and regulations.",
            ),
            
            _buildTermSection(
              "2. User Conduct",
              "Users are prohibited from listing illegal items, counterfeit goods, or using offensive language in product descriptions. We reserve the right to remove any listing that violates our community standards.",
            ),
            
            _buildTermSection(
              "3. Transactions & Payments",
              "Thriftly provides a platform for users to connect. We are not responsible for disputes between buyers and sellers. Users are encouraged to meet in safe locations for local pick-ups.",
            ),
            
            _buildTermSection(
              "4. Account Security",
              "You are responsible for maintaining the confidentiality of your account credentials. You agree to notify us immediately of any unauthorized use of your account.",
            ),
            
            _buildTermSection(
              "5. Limitation of Liability",
              "Thriftly is provided 'as is' without warranties of any kind. We shall not be liable for any indirect, incidental, or consequential damages resulting from your use of the service.",
            ),
            
            _buildTermSection(
              "6. Changes to Terms",
              "We may update these terms from time to time. Your continued use of the app after such changes constitutes your acceptance of the new Terms of Service.",
            ),
            
            const SizedBox(height: 40),
            const Center(
              child: Text(
                "Thank you for being part of Thriftly!",
                style: TextStyle(fontSize: 14, fontStyle: FontStyle.italic, color: Colors.grey),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  // Pass the color into the helper or use it directly
  Widget _buildTermSection(String title, String content) {
    // Define the color inside the helper to make it easy to use
    const Color thriftlyTeal = Color(0xFF008080);

    return Padding(
      padding: const EdgeInsets.only(bottom: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              // USE THE VARIABLE HERE:
              color: thriftlyTeal, 
            ),
          ),
          const SizedBox(height: 8),
          Text(
            content,
            style: TextStyle(
              fontSize: 15,
              color: Colors.grey[800],
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}