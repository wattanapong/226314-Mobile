
class Product {
  final String name;
  final double price;
  final double priceStart;
  final double priceDiff;
  final String category;
  final String socket;
  final String imageUrl;

  Product({required this.name, required this.price, required this.priceStart, 
  required this.priceDiff, required this.category, required this.socket, required this.imageUrl});

// Factory constructor to create a Product from a Map<String, dynamic>
  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      name: json['product'],
      price: json['price_sale'].toDouble(),
      priceStart: json['price_start'].toDouble(),
      priceDiff: json['price_diff'].toDouble(),
      category: json['category'],
      socket: json['socket'],
      imageUrl: json['pic_url'],
    );
  }
}
