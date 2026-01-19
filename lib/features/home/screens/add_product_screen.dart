import 'dart:io';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart'; // New Import
import '../models/product_model.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/services.dart';

class AddProductScreen extends StatefulWidget {
  final Product? productToEdit;
  final VoidCallback? onUploadComplete;

  const AddProductScreen({
    super.key, 
    this.productToEdit,
    this.onUploadComplete,
  });

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final supabase = Supabase.instance.client;

  String _selectedCategory = 'Clothing';
  String _selectedCondition = 'Good';
  bool _isLoading = false;
  bool _showSuccess = false;
  bool _isPickingImage = false;

  final List<File> _newImageFiles = [];
  List<String> _existingUrls = [];
  
  final ImagePicker _picker = ImagePicker();
  final List<String> _categories = ['Clothing', 'Shoes', 'Accessories', 'Electronics', 'Other'];
  final Color thriftlyTeal = const Color(0xFF008080);

  @override
  void initState() {
    super.initState();
    if (widget.productToEdit != null) {
      _titleCtrl.text = widget.productToEdit!.title;
      _descCtrl.text = widget.productToEdit!.description;
      _priceCtrl.text = widget.productToEdit!.price.toString();
      _selectedCategory = widget.productToEdit!.category;
      _selectedCondition = widget.productToEdit!.condition;
      _existingUrls = List<String>.from(widget.productToEdit!.imageUrls);
    }
  }

  // --- UPDATED: PERMISSION HANDLING ---
   Future<void> _pickImages() async {
  if (_isPickingImage) return;
   // --- LIMIT CHECK ---
  final int totalCurrentImages = _newImageFiles.length + _existingUrls.length;
  if (totalCurrentImages >= 5) {
    _showSnackBar("Maximum of 5 photos allowed.", isError: true);
    return;
  }
  PermissionStatus status;

  // 1. Version-aware Permission Request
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
    await Future.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;
    setState(() => _isPickingImage = true);
    
    try {
      final List<XFile> selected = await _picker.pickMultiImage(imageQuality: 70);
      
      if (!mounted) return;

      if (selected.isNotEmpty) {
        setState(() {
          // Only add up to the remaining slots
          int remainingSlots = 5 - totalCurrentImages;
          _newImageFiles.addAll(
            selected.take(remainingSlots).map((x) => File(x.path)).toList()
          );
          
          if (selected.length > remainingSlots) {
            _showSnackBar("Only the first $remainingSlots images were added (Limit: 5)");
          }
        });
      }
    } catch (e) {
      debugPrint("Error picking images: $e");
    } finally {
      if (mounted) setState(() => _isPickingImage = false);
    }
  } else if (status.isPermanentlyDenied) {
    _showPermissionDialog();
  } else {
    _showSnackBar("Permission denied. Access required to list items.", isError: true);
  }
}

  void _showPermissionDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Photo Access Required"),
        content: const Text("Please enable storage access in settings to select product photos."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          TextButton(onPressed: () => openAppSettings(), child: const Text("Settings")),
        ],
      ),
    );
  }

  // --- UPDATED: ASYNC GAP FIXES ---
  Future<void> _uploadProduct() async {
    FocusManager.instance.primaryFocus?.unfocus();

    if (!_formKey.currentState!.validate()) return;

    if (_newImageFiles.isEmpty && _existingUrls.isEmpty) {
      _showSnackBar("Please add at least one photo", isError: true);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final user = supabase.auth.currentUser;
      if (user == null) throw "User not logged in"; // Extra safety

      // --- ADDED: Fetch User's Country ---
      final profileResponse = await supabase
          .from('profiles')
          .select('country')
          .eq('id', user.id)
          .single();
      
      final String sellerCountry = profileResponse['country'] ?? 'Ghana'; 
      // -----------------------------------

      List<String> allImageUrls = [..._existingUrls];

      // Upload Images
      for (int i = 0; i < _newImageFiles.length; i++) {
        final file = _newImageFiles[i];
        final fileName = '${user.id}/${DateTime.now().millisecondsSinceEpoch}_$i.jpg';
        final path = 'public/$fileName';

        await supabase.storage.from('product-images').upload(path, file);
        final url = supabase.storage.from('product-images').getPublicUrl(path);
        allImageUrls.add(url);
      }

      final productData = {
        'seller_id': user.id,
        'title': _titleCtrl.text.trim(),
        'description': _descCtrl.text.trim(),
        'price': double.parse(_priceCtrl.text),
        'category': _selectedCategory,
        'image_urls': allImageUrls,
        'condition': _selectedCondition,
        'country': sellerCountry, // --- ADDED: Include country in DB record ---
      };

      if (widget.productToEdit == null) {
        await supabase.from('products').insert(productData);
      } else {
        // When editing, we usually keep the original country 
        // unless you want them to be able to change it
        await supabase.from('products').update(productData).eq('id', widget.productToEdit!.id);
      }

      if (!mounted) return; // Guard for Success State

      setState(() {
        _isLoading = false;
        _showSuccess = true;
      });

      await Future.delayed(const Duration(milliseconds: 1500));

      if (!mounted) return; // Final guard before navigation/snackbars

      if (widget.productToEdit != null) {
        Navigator.of(context).pop();
        _showSnackBar("Item Updated!");
      } else {
        // Reset Form
        _titleCtrl.clear();
        _descCtrl.clear();
        _priceCtrl.clear();
        setState(() {
          _newImageFiles.clear();
          _showSuccess = false;
        });

        if (widget.onUploadComplete != null) {
          widget.onUploadComplete!();
        }
        _showSnackBar("Item Listed Successfully!");
      }

    } catch (e) {
  // This will print the exact DB error (e.g., 'numeric field overflow')
  debugPrint("Upload Error Details: $e"); 
  
  if (mounted) {
    setState(() => _isLoading = false);
    // Show a more helpful message
    String errorMsg = e.toString().contains("overflow") 
        ? "Price is too large for the database." 
        : "Error: Could not save item.";
        
    _showSnackBar(errorMsg, isError: true);
  }
}
  }

  

  @override
  Widget build(BuildContext context) {
    bool isEditing = widget.productToEdit != null;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(isEditing ? "Edit Item" : "List an Item", 
          style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        centerTitle: true,
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    // --- UPDATED SECTION START ---
    Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _buildLabel("Product Photos"),
        Text(
          "${_newImageFiles.length + _existingUrls.length} / 5",
          style: TextStyle(
            color: (_newImageFiles.length + _existingUrls.length) >= 5 
                ? Colors.red 
                : Colors.grey,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      ],
    ),
    // --- UPDATED SECTION END ---

    SizedBox(
      height: 110,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _buildAddPhotoButton(),
          ..._existingUrls.map((url) => _imageThumbnail(url: url)),
          ..._newImageFiles.map((file) => _imageThumbnail(file: file)),
        ],
      ),
    ),
    const SizedBox(height: 30),
    _buildLabel("Title"),
    _buildTextField(_titleCtrl, "e.g. Vintage Nike Sweatshirt"),
    const SizedBox(height: 20),
    _buildLabel("Description"),
    _buildTextField(_descCtrl, "Tell buyers about size, fit, and flaws", maxLines: 4),
    const SizedBox(height: 20),
    Row(
      children: [
        Expanded(child: _buildPriceField()),
        const SizedBox(width: 16),
        Expanded(child: _buildCategoryDropdown()),
      ],
    ),
    const SizedBox(height: 30),
    _buildLabel("Condition"),
    Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _conditionChip("New", Colors.green),
        _conditionChip("Good", Colors.orange),
        _conditionChip("Fair", Colors.red),
      ],
    ),
    const SizedBox(height: 40),
    _buildSubmitButton(isEditing),
  ],
),
            ),
          ),
          
          if (_isLoading || _showSuccess)
            Container(
              color: Colors.white.withValues(alpha: .9),
              child: Center(
                child: _showSuccess 
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.check_circle, color: Colors.green, size: 80),
                        const SizedBox(height: 16),
                        Text("Item Listed!", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: thriftlyTeal)),
                      ],
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(color: thriftlyTeal),
                        const SizedBox(height: 16),
                        const Text("Uploading listing...", style: TextStyle(fontWeight: FontWeight.w500)),
                      ],
                    ),
              ),
            ),
        ],
      ),
    );
  }

  // --- UI HELPERS ---

  Widget _buildAddPhotoButton() {
  final bool isFull = (_newImageFiles.length + _existingUrls.length) >= 5;

  return GestureDetector(
    onTap: (isFull || _isPickingImage) ? null : _pickImages,
    child: Container(
      width: 100,
      margin: const EdgeInsets.only(right: 12),
      decoration: BoxDecoration(
        color: isFull ? Colors.grey[50] : Colors.grey[100],
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: isFull ? Colors.grey[200]! : Colors.grey[300]!, 
          style: BorderStyle.solid
        ),
      ),
      child: _isPickingImage 
        ? Center(child: CircularProgressIndicator(strokeWidth: 2, color: thriftlyTeal))
        : Icon(
            Icons.add_a_photo_outlined, 
            color: isFull ? Colors.grey[400] : thriftlyTeal, 
            size: 28
          ),
    ),
  );
}

  Widget _buildPriceField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel("Price (\$)"),
        _buildTextField(_priceCtrl, "0.00", isNumber: true),
      ],
    );
  }

  Widget _buildCategoryDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel("Category"),
        DropdownButtonFormField<String>(
          initialValue: _selectedCategory,
          decoration: _inputDecoration("Select"),
          items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c, style: const TextStyle(fontSize: 14)))).toList(),
          onChanged: (val) => setState(() => _selectedCategory = val!),
        ),
      ],
    );
  }

  Widget _buildSubmitButton(bool isEditing) {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: ElevatedButton(
        onPressed: (_isLoading || _showSuccess) ? null : _uploadProduct,
        style: ElevatedButton.styleFrom(
          backgroundColor: thriftlyTeal,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          elevation: 0,
        ),
        child: Text(isEditing ? "Update Listing" : "Post Item",
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      filled: true,
      fillColor: Colors.grey[50],
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey[200]!)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey[200]!)),
    );
  }

  Widget _imageThumbnail({String? url, File? file}) {
    return Container(
      width: 100,
      margin: const EdgeInsets.only(right: 12),
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: file != null 
              ? Image.file(file, width: 100, height: 110, fit: BoxFit.cover)
              : Image.network(url!, width: 100, height: 110, fit: BoxFit.cover),
          ),
          Positioned(
            top: 5,
            right: 5,
            child: GestureDetector(
              onTap: () => setState(() {
                if (file != null) _newImageFiles.remove(file);
                if (url != null) _existingUrls.remove(url);
              }),
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                child: const Icon(Icons.close, size: 16, color: Colors.red),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLabel(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(text, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
  );

  Widget _buildTextField(TextEditingController ctrl, String hint, {bool isNumber = false, int maxLines = 1}) {
  return TextFormField(
    controller: ctrl,
    keyboardType: isNumber ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
    maxLines: maxLines,
    // Add these formatters to control the input strictly
    inputFormatters: isNumber ? [
      // 1. Limit to 8 digits (enough for 90,000,000)
      LengthLimitingTextInputFormatter(8),
      // 2. Allow only numbers and one decimal point
      FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
    ] : null,
    validator: (val) {
      if (val == null || val.isEmpty) return "Required";
      
      if (isNumber) {
        final price = double.tryParse(val);
        if (price == null) return "Invalid number";
        if (price > 90000000) return "Max price is \$90,000,000";
        if (price < 0) return "Price cannot be negative";
      }
      return null;
    },
    decoration: _inputDecoration(hint),
  );
}

  Widget _conditionChip(String label, Color color) {
    bool isSelected = _selectedCondition == label;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (bool selected) => setState(() => _selectedCondition = label),
      selectedColor: color.withValues(alpha: 0.2),
      labelStyle: TextStyle(color: isSelected ? color : Colors.grey, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: BorderSide(color: isSelected ? color : Colors.grey[300]!)),
    );
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: isError ? Colors.red : thriftlyTeal),
    );
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _priceCtrl.dispose();
    super.dispose();
  }
}