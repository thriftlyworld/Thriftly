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

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'].toString(),
      sellerId: map['seller_id'],
      title: map['title'],
      description: map['description'],
      price: (map['price'] as num).toDouble(),
      // Handle the Postgres array conversion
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