import 'package:intl/intl.dart';


class Product {
  final String id;
  final String sellerId;
  final String title;
  final String description;
  final double price;
  final List<String> imageUrls; // Changed to List
  final String category;
  final String condition;
  final bool isSold;


  Product({
    required this.id,
    required this.sellerId,
    required this.title,
    required this.description,
    required this.price,
    required this.imageUrls,
    required this.category,
    required this.condition,
    this.isSold = false,
  });
   // You'll need the 'intl' package for this (flutter pub add intl)
// import 'package:intl/intl.dart';

String get formattedPrice {
  return NumberFormat.currency(
    symbol: '\$', 
    decimalDigits: 2,
    locale: "en_US"
  ).format(price);
}
  factory Product.fromMap(Map<String, dynamic> map) {
  return Product(
    id: map['id'].toString(),
    sellerId: map['seller_id'] ?? '',
    title: map['title'] ?? '',
    description: map['description'] ?? '',
    // --- ROBUST PRICE PARSING ---
    // This handles cases where price might be an int, double, or String
    price: double.tryParse(map['price'].toString()) ?? 0.0, 
    // ----------------------------
    imageUrls: List<String>.from(map['image_urls'] ?? []), 
    category: map['category'] ?? 'General',
    condition: map['condition'] ?? 'Good',
    isSold: map['is_sold'] ?? false,
  );
}

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'price': price,
      'category': category,
      'condition': condition,
      'image_urls': imageUrls, // Store as array
      'seller_id': sellerId,
    };
  }
}