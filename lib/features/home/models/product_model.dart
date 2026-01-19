import 'package:intl/intl.dart';

class Product {
  final String id;
  final String sellerId;
  final String title;
  final String description;
  final double price;
  final List<String> imageUrls;
  final String category;
  final String condition;
  final bool isSold;
  final String country; // The country where the item is located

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
    required this.country, // Make this required or handle defaults carefully
  });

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
      price: double.tryParse(map['price'].toString()) ?? 0.0, 
      imageUrls: List<String>.from(map['image_urls'] ?? []), 
      category: map['category'] ?? 'General',
      condition: map['condition'] ?? 'Good',
      isSold: map['is_sold'] ?? false,
      // Change 'USA' to 'Unknown' or empty string so you can see if data is missing
      country: map['country'] ?? '', 
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'price': price,
      'category': category,
      'condition': condition,
      'image_urls': imageUrls,
      'country': country, 
      'seller_id': sellerId,
      'is_sold': isSold,
    };
  }
}