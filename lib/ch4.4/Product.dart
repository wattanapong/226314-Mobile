class Product {
  final int id;
  final String sku;
  final String name;
  final double price;
  final double priceStart;
  final double priceDiff;
  final double discountPercent;
  final String imageUrl;
  final String imageUrlHover;
  final String brand;
  final bool isSoldOut;
  final String slug;

  const Product({
    required this.id,
    required this.sku,
    required this.name,
    required this.price,
    required this.priceStart,
    required this.priceDiff,
    required this.discountPercent,
    required this.imageUrl,
    required this.imageUrlHover,
    required this.brand,
    required this.isSoldOut,
    required this.slug,
  });

  /// Maps one item from data.products in the Mercular API response.
  factory Product.fromJson(Map<String, dynamic> json) {
    final double normalPrice = _toDouble(json['normalPrice']);
    final double discountPrice = _toDouble(json['discountPrice']);

    final dynamic brandJson = json['brand'];
    final dynamic brandTitle =
        brandJson is Map ? brandJson['title'] : null;

    String brandName = '';
    if (brandTitle is Map) {
      brandName = (brandTitle['th'] ?? brandTitle['en'] ?? '').toString();
    } else if (brandTitle != null) {
      brandName = brandTitle.toString();
    }

    return Product(
      id: _toInt(json['id']),
      sku: (json['sku'] ?? '').toString(),
      name: (json['title'] ?? '').toString(),
      price: discountPrice,
      priceStart: normalPrice,
      // Positive value means the customer saves this amount.
      priceDiff: normalPrice - discountPrice,
      discountPercent: _toDouble(json['discountPercent']),
      imageUrl: (json['imageThumb'] ?? '').toString(),
      imageUrlHover: (json['imageThumbHover'] ?? '').toString(),
      brand: brandName,
      isSoldOut: json['isSoldOut'] == true,
      slug: (json['slug'] ?? '').toString(),
    );
  }

  static double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    if (value == null) return 0.0;
    return double.tryParse(value.toString().replaceAll(',', '')) ?? 0.0;
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}

