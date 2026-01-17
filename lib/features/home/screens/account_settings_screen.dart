import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'privacy_policy_screen.dart';
import 'terms_of_service_screen.dart';


class AccountSettingsScreen extends StatefulWidget {
  const AccountSettingsScreen({super.key});

  @override
  State<AccountSettingsScreen> createState() => _AccountSettingsScreenState();
}

class _AccountSettingsScreenState extends State<AccountSettingsScreen> {
  final supabase = Supabase.instance.client;
  final Color thriftlyTeal = const Color(0xFF008080);
  
  // Local state for toggles (Usually you'd fetch these from a 'preferences' table)
  bool _notificationsEnabled = true;

  @override
  Widget build(BuildContext context) {
    final user = supabase.auth.currentUser;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Account Settings", style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 10),
        children: [
          // --- PERSONAL INFO ---
          _buildSectionHeader("Personal Information"),
          _buildSettingsTile(
            icon: Icons.email_outlined,
            title: "Email",
            subtitle: user?.email ?? "Not available",
            onTap: () {
              // Show a read-only dialog or email change flow
            },
          ),
          _buildSettingsTile(
            icon: Icons.person_outline,
            title: "Edit Profile Details",
            subtitle: "Change username, bio, and location",
            onTap: () {
              // Navigate to Edit Profile screen
            },
          ),

          const Divider(indent: 16, endIndent: 16, height: 32),

          // --- PREFERENCES ---
          _buildSectionHeader("Preferences"),
          SwitchListTile(
            secondary: Icon(Icons.notifications_none_outlined, color: thriftlyTeal),
            title: const Text("Push Notifications"),
            subtitle: const Text("Get alerts for new sales and messages"),
            value: _notificationsEnabled,
            activeThumbColor: thriftlyTeal,
            onChanged: (bool value) {
              setState(() => _notificationsEnabled = value);
            },
          ),

          const Divider(indent: 16, endIndent: 16, height: 32),

          // --- SECURITY & PRIVACY ---
          _buildSectionHeader("Security & Privacy"),
          _buildSettingsTile(
            icon: Icons.lock_open_outlined,
            title: "Change Password",
            onTap: () {
              // Logic to send Supabase password reset
            },
          ),
          _buildSettingsTile(
            icon: Icons.visibility_outlined,
            title: "Blocked Users",
            onTap: () {},
          ),

          const Divider(indent: 16, endIndent: 16, height: 32),

          // --- LEGAL ---
          _buildSectionHeader("Legal"),
          _buildSettingsTile(
  icon: Icons.description_outlined,
  title: "Terms of Service",
  onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const TermsOfServiceScreen()),
    );
  },
),
           _buildSettingsTile(
  icon: Icons.gavel_outlined,
  title: "Privacy Policy",
  onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const PrivacyPolicyScreen()),
    );
  },
),

          const SizedBox(height: 30),

          // --- DANGER ZONE ---
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextButton(
              onPressed: _confirmAccountDeletion,
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text("Delete Account permanently"),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // --- REUSABLE UI COMPONENTS ---

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.grey[600],
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required String title,
    String? subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: thriftlyTeal),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
      subtitle: subtitle != null ? Text(subtitle) : null,
      trailing: const Icon(Icons.chevron_right, size: 20),
      onTap: onTap,
    );
  }

  void _confirmAccountDeletion() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Are you sure?"),
        content: const Text("Deleting your account will remove all your listings and order history. This action cannot be undone."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () {
              // Typically requires a request to a backend/Edge function
              Navigator.pop(context);
            },
            child: const Text("Confirm Delete"),
          ),
        ],
      ),
    );
  }
}