import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:permission_handler/permission_handler.dart'; // 1. Add import
import 'package:device_info_plus/device_info_plus.dart'; // 2. Add import
import 'package:thriftly/main_screen.dart';
import 'package:country_picker/country_picker.dart';

class EditProfileScreen extends StatefulWidget {
  // 1. Define the parameter
  final bool isFirstTime; 

  // 2. Update the constructor to accept it
  const EditProfileScreen({
    super.key, 
    this.isFirstTime = false, // Default to false for regular edits
  });

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {

 String _selectedCountry = ''; 
 String _initialCountry = '';

  final supabase = Supabase.instance.client;
  final Color thriftlyTeal = const Color(0xFF008080);
  
  late final TextEditingController _usernameController;
  late final TextEditingController _bioController;
  late final TextEditingController _locationController;

  // Variables to track initial state for the "Discard" check
  String _initialUsername = '';
  String _initialBio = '';
  
  bool _isLoading = false;
  bool _isFetching = true; 
  bool _isPickingImage = false;
  File? _imageFile;
  String? _currentAvatarUrl;

  @override
  void initState() {
    super.initState();
    _usernameController = TextEditingController();
    _bioController = TextEditingController();
    _locationController = TextEditingController();
    _loadUserData();
    
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _bioController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _loadUserData() async {
  final user = supabase.auth.currentUser;
  if (user == null) return;
  
  try {
    final data = await supabase.from('profiles').select().eq('id', user.id).single();

    if (mounted) {
      setState(() {
        _initialUsername = data['username'] ?? '';
        _initialBio = data['bio'] ?? '';
        
        // --- FETCH THE COUNTRY FROM SIGNUP ---
        _initialCountry = data['country'] ?? ''; 
        _selectedCountry = _initialCountry;
        
        _usernameController.text = _initialUsername;
        _bioController.text = _initialBio;
        
        // Update the location controller text for the UI
        _locationController.text = _selectedCountry.isEmpty ? "Not set" : _selectedCountry;
        
        _currentAvatarUrl = data['avatar_url'];
        _isFetching = false;
      });
    }
  } catch (e) { 
    debugPrint("Error loading user: $e"); 
    if (mounted) setState(() => _isFetching = false);
  }
}

  // --- NEW LOGIC FOR DISCARD CHANGES ---

  bool _hasUnsavedChanges() {
    // Check if current text differs from what we loaded initially
    final usernameChanged = _usernameController.text.trim() != _initialUsername;
    final bioChanged = _bioController.text.trim() != _initialBio;
    final imageChanged = _imageFile != null;

    return usernameChanged || bioChanged || imageChanged;
  }

  Future<bool> _showDiscardDialog() async {
    return await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Discard Changes?"),
        content: const Text("You have unsaved changes. Are you sure you want to leave?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Keep Editing", style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Discard", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    ) ?? false;
  }

   Future<void> _pickImage() async {
  if (_isPickingImage) return;

  PermissionStatus status;

  try {
    // 1. Request appropriate permissions based on Platform
    if (Platform.isAndroid) {
      final androidInfo = await DeviceInfoPlugin().androidInfo;
      if (androidInfo.version.sdkInt >= 33) {
        status = await Permission.photos.request();
      } else {
        status = await Permission.storage.request();
      }
    } else {
      status = await Permission.photos.request();
    }

    if (!mounted) return;

    if (status.isGranted) {
      // --- THE CRITICAL FIX ---
      // Adding a 300ms delay gives the OS time to finish dismissing the 
      // permission dialog before the Image Picker tries to take over.
      await Future.delayed(const Duration(milliseconds: 300));
      
      if (!mounted) return;
      setState(() => _isPickingImage = true);

      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 70,
      );

      if (!mounted) return;

      if (pickedFile != null) {
        setState(() => _imageFile = File(pickedFile.path));
      }
    } else if (status.isPermanentlyDenied) {
      _showPermissionDialog();
    } else {
      _showSnackBar("Permission denied", isError: true);
    }
  } catch (e) {
    debugPrint("Error picking image: $e");
  } finally {
    // Release the lock so the user can try again
    if (mounted) setState(() => _isPickingImage = false);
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
  // 1. Basic validation
  if (_usernameController.text.trim().isEmpty) {
    _showSnackBar("Please enter a username", isError: true);
    return;
  }

  setState(() => _isLoading = true);
  final user = supabase.auth.currentUser;

  try {
    String? avatarUrl = _currentAvatarUrl;

    // 2. Handle Image Upload (if a new one was picked)
    if (_imageFile != null) {
      final fileExt = _imageFile!.path.split('.').last.toLowerCase();
      // Organizing by user ID folder
      final fileName = '${user!.id}/avatar_${DateTime.now().millisecondsSinceEpoch}.$fileExt';
      
      await supabase.storage.from('avatars').upload(
        fileName,
        _imageFile!,
        fileOptions: const FileOptions(upsert: true),
      );
      
      avatarUrl = supabase.storage.from('avatars').getPublicUrl(fileName);
    }

    // 3. Update Database
    // Note: We use _bioController here to match your UI controllers
    // Inside _saveProfile()
await supabase.from('profiles').update({
  'username': _usernameController.text.trim(),
  'bio': _bioController.text.trim(),
  'country': _selectedCountry, // Add this line!
  'avatar_url': avatarUrl,
  'updated_at': DateTime.now().toIso8601String(),
}).eq('id', user!.id);
    // --- ASYNC GAP GUARD ---
    if (!mounted) return;

    // 4. Handle Navigation based on if it's the first time
    // --- Inside _saveProfile after the database update is successful ---
    if (!mounted) return;

    if (widget.isFirstTime) {
      _showSnackBar("Welcome to Thriftly!");
      
      // MANUALLY NAVIGATE to MainScreen and clear the navigation stack
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const MainScreen()),
        (route) => false,
      );
    } else {
      _showSnackBar("Profile updated successfully!");
      Navigator.pop(context);
    }

  } catch (e) {
    debugPrint("Save Profile Error: $e");
    if (mounted) {
      _showSnackBar("Error saving profile: $e", isError: true);
    }
  } finally {
    if (mounted) setState(() => _isLoading = false);
  }
}



void _showSnackBar(String message, {bool isError = false}) {
  if (!mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor: isError ? Colors.red : thriftlyTeal,
      behavior: SnackBarBehavior.floating,
    ),
  );
}
  @override
  @override
  Widget build(BuildContext context) {
    // WRAP EVERYTHING IN POPSCOPE
    return PopScope(
      canPop: false, // We handle the pop logic manually
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;

        // If it's first-time setup, we might want to force them to finish 
        // or allow them to exit depending on your flow. 
        // Here, we allow immediate exit if no changes or if it's first time.
        if (!_hasUnsavedChanges() || widget.isFirstTime) {
          Navigator.of(context).pop();
          return;
        }

        final shouldPop = await _showDiscardDialog();
        if (shouldPop && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          title: Text(widget.isFirstTime ? "Set Up Profile" : "Edit Profile"),
          automaticallyImplyLeading: !widget.isFirstTime, 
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

// --- REPLACED OLD LOCATION FIELD WITH THIS ---
GestureDetector(
  onTap: () {
    showCountryPicker(
      context: context,
      onSelect: (Country country) {
        setState(() {
          _selectedCountry = country.name;
          _locationController.text = "${country.flagEmoji} ${country.name}";        });
      },
    );
  },
  child: AbsorbPointer(
    child: _buildTextField(
      "Account Country", 
      _locationController, 
      Icons.public,
      isReadOnly: true, 
      suffix: const Icon(Icons.arrow_drop_down, color: Colors.grey),
    ),
  ),
),
// ----------------------------------------------

const SizedBox(height: 20),

_buildTextField("Bio", _bioController, Icons.info_outline, maxLines: 4),
                    if (widget.isFirstTime) ...[
                      const SizedBox(height: 20),
                      TextButton(
                        onPressed: () async {
                          await supabase.auth.signOut();
                        },
                        child: Text("Use a different account? Log Out", style: TextStyle(color: thriftlyTeal)),
                      ),
                    ],
                  ],
                ),
              ),
            ),
        bottomNavigationBar: _buildBottomBar(),
      ),
    );
  }

  // --- SUB-WIDGETS ---

  Widget _buildAvatarPicker() {
  return GestureDetector(
    onTap: _isPickingImage ? null : _pickImage, // Disable while loading
    child: Stack(
      children: [
        CircleAvatar(
          radius: 60,
          backgroundColor: Colors.grey[200],
          backgroundImage: _imageFile != null 
              ? FileImage(_imageFile!) 
              : (_currentAvatarUrl != null ? NetworkImage(_currentAvatarUrl!) : null) as ImageProvider?,
          child: _isPickingImage 
              ? CircularProgressIndicator(color: thriftlyTeal) // Show loader
              : (_imageFile == null && _currentAvatarUrl == null)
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