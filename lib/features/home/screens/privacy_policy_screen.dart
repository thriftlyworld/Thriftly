import 'package:flutter/material.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const Color thriftlyTeal = Color(0xFF008080);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Privacy Policy", style: TextStyle(fontWeight: FontWeight.bold)),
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
              "Last Updated: January 2026",
              style: TextStyle(color: Colors.grey, fontSize: 14),
            ),
            const SizedBox(height: 24),
            
            _buildPolicySection(
              "1. Information We Collect",
              "When you use Thriftly, we collect information that you provide directly to us, such as your name, email address, and profile pictures. When you list an item, we collect product photos, descriptions, and pricing data.",
            ),
            
            _buildPolicySection(
              "2. How We Use Your Data",
              "We use your data to provide our services, process transactions, and improve the user experience. Your public profile information and listings are visible to other users of the platform.",
            ),
            
            _buildPolicySection(
              "3. Data Storage (Supabase)",
              "Your data is securely stored using Supabase. We utilize industry-standard encryption to protect your account information and personal data from unauthorized access.",
            ),
            
            _buildPolicySection(
              "4. Third-Party Services",
              "We do not sell your personal data to third parties. We may share information with service providers (like payment processors) only as necessary to complete your transactions.",
            ),
            
            _buildPolicySection(
              "5. Your Rights",
              "You have the right to access, update, or delete your personal information at any time through the Account Settings menu. For complete account deletion, please contact our support team.",
            ),
            
            const SizedBox(height: 40),
            Center(
              child: Text(
                "Questions? Contact support@thriftly.com",
                style: TextStyle(color: thriftlyTeal, fontWeight: FontWeight.w500),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildPolicySection(String title, String content) {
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
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            content,
            style: TextStyle(
              fontSize: 15,
              color: Colors.grey[800],
              height: 1.5, // Improves readability
            ),
          ),
        ],
      ),
    );
  }
}