import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:permission_handler/permission_handler.dart'; // 1. Add import
import 'package:device_info_plus/device_info_plus.dart'; // 2. Add import

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final supabase = Supabase.instance.client;
  final Color thriftlyTeal = const Color(0xFF008080);
  
  final _usernameController = TextEditingController();
  final _bioController = TextEditingController();
  final _locationController = TextEditingController();
  
  bool _isLoading = false;
  bool _isFetching = true; // Tracks initial data load
  File? _imageFile;
  String? _currentAvatarUrl;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final user = supabase.auth.currentUser;
    if (user == null) return;
    
    try {
      // Ensure we fetch the most recent data from the 'profiles' table
      final data = await supabase
          .from('profiles')
          .select()
          .eq('id', user.id)
          .single();

      if (mounted) {
        setState(() {
          _usernameController.text = data['username'] ?? '';
          _bioController.text = data['bio'] ?? '';
          // Fetches the 'location' (e.g., "Ghana") saved during signup
          _locationController.text = data['location'] ?? 'Not set'; 
          _currentAvatarUrl = data['avatar_url'];
          _isFetching = false;
        });
      }
    } catch (e) { 
      debugPrint("Error loading user: $e"); 
      if (mounted) setState(() => _isFetching = false);
    }
  }

  Future<void> _pickImage() async {
  PermissionStatus status;

  if (Platform.isAndroid) {
    final androidInfo = await DeviceInfoPlugin().androidInfo;
    
    // API 33 is Android 13
    if (androidInfo.version.sdkInt >= 33) {
      status = await Permission.photos.request();
    } else {
      status = await Permission.storage.request();
    }
  } else {
    // iOS and others
    status = await Permission.photos.request();
  }

  // --- ASYNC GAP GUARD ---
  // Fixes the "Don't use BuildContexts across async gaps" error
  if (!mounted) return;

  if (status.isGranted) {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
    );

    if (!mounted) return; // Guard again after the second await

    if (pickedFile != null) {
      setState(() => _imageFile = File(pickedFile.path));
    }
  } else if (status.isPermanentlyDenied) {
    _showPermissionDialog();
  } else {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Permission denied. We need access to select photos."),
        backgroundColor: Colors.red,
      ),
    );
  }
}

void _showPermissionDialog() {
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text("Permission Required"),
      content: const Text("Please enable storage access in settings to upload images."),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("Cancel"),
        ),
        TextButton(
          onPressed: () => openAppSettings(),
          child: const Text("Settings"),
        ),
      ],
    ),
  );
}

  Future<void> _saveProfile() async {
    setState(() => _isLoading = true);
    final user = supabase.auth.currentUser;
    
    try {
      String? avatarUrl = _currentAvatarUrl;

      // 1. Upload new avatar if selected
      if (_imageFile != null) {
        final fileExt = _imageFile!.path.split('.').last.toLowerCase();
        final fileName = '${user!.id}/avatar_${DateTime.now().millisecondsSinceEpoch}.$fileExt';
        
        await supabase.storage.from('avatars').upload(
          fileName, 
          _imageFile!,
          fileOptions: const FileOptions(upsert: true),
        );
        avatarUrl = supabase.storage.from('avatars').getPublicUrl(fileName);
      }
      
      // 2. Update Profile Data 
      // We exclude 'location' to prevent users from bypassing the signup selection
      await supabase.from('profiles').update({
  'username': _usernameController.text.trim(),
  'bio': _bioController.text.trim(),
  'avatar_url': avatarUrl,
  'updated_at': DateTime.now().toIso8601String(),
}).eq('id', user!.id);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Profile updated successfully!"), backgroundColor: Color(0xFF008080)),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: ${e.toString()}"), backgroundColor: Colors.red),
      );
    } finally { 
      if (mounted) setState(() => _isLoading = false); 
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Edit Profile", style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        centerTitle: true,
      ),
      body: _isFetching 
        ? Center(child: CircularProgressIndicator(color: thriftlyTeal))
        : RefreshIndicator(
            onRefresh: _loadUserData,
            color: thriftlyTeal,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  _buildAvatarPicker(),
                  const SizedBox(height: 40),
                  _buildTextField("Username", _usernameController, Icons.alternate_email),
                  const SizedBox(height: 20),
                  
                  // READ-ONLY LOCATION (Official Signup Data)
                  _buildTextField(
                    "Account Location", 
                    _locationController, 
                    Icons.public,
                    isReadOnly: true,
                    suffix: const Icon(Icons.lock_outline, size: 18, color: Colors.grey),
                  ),
                  
                  const SizedBox(height: 20),
                  _buildTextField("Bio", _bioController, Icons.info_outline, maxLines: 4),
                ],
              ),
            ),
          ),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  // --- SUB-WIDGETS ---

  Widget _buildAvatarPicker() {
    return GestureDetector(
      onTap: _pickImage,
      child: Stack(
        children: [
          CircleAvatar(
            radius: 60,
            backgroundColor: Colors.grey[200],
            backgroundImage: _imageFile != null 
                ? FileImage(_imageFile!) 
                : (_currentAvatarUrl != null ? NetworkImage(_currentAvatarUrl!) : null) as ImageProvider?,
            child: (_imageFile == null && _currentAvatarUrl == null)
                ? const Icon(Icons.person, size: 60, color: Colors.grey)
                : null,
          ),
          Positioned(
            bottom: 0,
            right: 4,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: thriftlyTeal, shape: BoxShape.circle),
              child: const Icon(Icons.camera_alt, color: Colors.white, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, IconData icon, {int maxLines = 1, Widget? suffix, bool isReadOnly = false}) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      readOnly: isReadOnly,
      style: TextStyle(color: isReadOnly ? Colors.grey[600] : Colors.black87),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: thriftlyTeal.withValues(alpha: 0.7)),
        prefixIcon: Icon(icon, color: thriftlyTeal),
        suffixIcon: suffix,
        filled: true,
        fillColor: isReadOnly ? Colors.grey[100] : Colors.grey[50], 
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: thriftlyTeal, width: 2),
        ),
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 10, 24, 30),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, -5))
        ]
      ),
      child: ElevatedButton(
        onPressed: _isLoading ? null : _saveProfile,
        style: ElevatedButton.styleFrom(
          backgroundColor: thriftlyTeal,
          minimumSize: const Size(double.infinity, 55),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        ),
        child: _isLoading 
          ? const CircularProgressIndicator(color: Colors.white)
          : const Text("Save Changes", style: TextStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }
}