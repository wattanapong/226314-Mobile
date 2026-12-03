import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:logger/logger.dart';

import 'BasePage.dart';
import 'Product.dart';

final Logger log = Logger();

class ProductGridViewPage extends StatefulWidget {
  const ProductGridViewPage({super.key});

  @override
  State<ProductGridViewPage> createState() => ProductGridViewPageState();
}

class ProductGridViewPageState extends State<ProductGridViewPage> {
  List<Product> products = [];
  bool isLoading = true;
  String? errorMessage;
  int totalProducts = 0;

  static const String productUrl =
      'https://api.mercular.com/api/browsing/brand/product'
      '?categoryId%5B%5D=2157'
      '&categoryId%5B%5D=2303'
      '&categoryId%5B%5D=2304'
      '&categoryId%5B%5D=2511'
      '&categoryId%5B%5D=2305'
      '&categoryId%5B%5D=2467'
      '&categoryId%5B%5D=2510'
      '&categoryId%5B%5D=2499'
      '&categoryId%5B%5D=2500'
      '&categoryId%5B%5D=2506'
      '&from=0'
      '&size=20'
      '&sortBy=recommended'
      '&brandId=1913';

  @override
  void initState() {
    super.initState();
    fetchProducts();
  }

  Future<void> fetchProducts() async {
    if (mounted) {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });
    }

    try {
      final response = await http.get(
        Uri.parse(productUrl),
        headers: const {
          'Accept': 'application/json',
        },
      );

      if (response.statusCode != 200) {
        throw Exception(
          'HTTP ${response.statusCode}: ${response.reasonPhrase}',
        );
      }

      final Map<String, dynamic> responseJson =
          jsonDecode(response.body) as Map<String, dynamic>;

      final int apiStatus = _toInt(responseJson['status']);
      if (apiStatus != 200) {
        throw Exception('Mercular API returned status $apiStatus');
      }

      final Map<String, dynamic> data =
          responseJson['data'] as Map<String, dynamic>;

      final List<dynamic> productJson =
          data['products'] as List<dynamic>;

      final List<Product> loadedProducts = productJson
          .map(
            (item) => Product.fromJson(
              item as Map<String, dynamic>,
            ),
          )
          .toList();

      if (!mounted) return;

      setState(() {
        products = loadedProducts;
        totalProducts = _toInt(data['totalProduct']);
        isLoading = false;
      });

      log.i('Loaded ${products.length} products; total=$totalProducts');
    } catch (e, stackTrace) {
      log.e(
        'Error fetching Mercular products',
        error: e,
        stackTrace: stackTrace,
      );

      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = e.toString();
      });
    }
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  Widget _buildProductCard(Product product) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 5,
            child: Stack(
              children: [
                Positioned.fill(
                  child: product.imageUrl.isEmpty
                      ? const Center(
                          child: Text('Image not available'),
                        )
                      : Image.network(
                          product.imageUrl,
                          fit: BoxFit.contain,
                          loadingBuilder: (context, child, progress) {
                            if (progress == null) return child;

                            return Center(
                              child: CircularProgressIndicator(
                                value: progress.expectedTotalBytes != null
                                    ? progress.cumulativeBytesLoaded /
                                        progress.expectedTotalBytes!
                                    : null,
                              ),
                            );
                          },
                          errorBuilder: (context, error, stackTrace) {
                            return const Center(
                              child: Text('Image not available'),
                            );
                          },
                        ),
                ),
                if (product.discountPercent > 0)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '-${product.discountPercent.toStringAsFixed(0)}%',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                if (product.isSoldOut)
                  Positioned.fill(
                    child: Container(
                      color: Colors.black54,
                      alignment: Alignment.center,
                      child: const Text(
                        'SOLD OUT',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
            child: Text(
              product.name,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ),

          Text(
            'Brand: ${product.brand.isEmpty ? 'N/A' : product.brand}',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[700],
            ),
          ),

          Text(
            'SKU: ${product.sku}',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey[600],
            ),
          ),

          const SizedBox(height: 6),

          Text(
            '${product.price.toStringAsFixed(2)} บาท',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: product.isSoldOut ? Colors.grey : Colors.blue,
            ),
          ),

          if (product.priceStart > product.price)
            Text(
              'ราคาปกติ: ${product.priceStart.toStringAsFixed(2)} บาท',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
                decoration: TextDecoration.lineThrough,
              ),
            ),

          if (product.priceDiff > 0)
            Padding(
              padding: const EdgeInsets.only(top: 3, bottom: 8),
              child: Text(
                'ประหยัด ${product.priceDiff.toStringAsFixed(2)} บาท',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.green,
                  fontWeight: FontWeight.w600,
                ),
              ),
            )
          else
            const SizedBox(height: 8),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget body;

    if (isLoading) {
      body = const Center(
        child: CircularProgressIndicator(),
      );
    } else if (errorMessage != null) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                color: Colors.red,
                size: 40,
              ),
              const SizedBox(height: 8),
              const Text(
                'Unable to load products',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                errorMessage!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: fetchProducts,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    } else if (products.isEmpty) {
      body = const Center(
        child: Text('No products found'),
      );
    } else {
      body = OrientationBuilder(
        builder: (context, orientation) {
          final crossAxisCount =
              orientation == Orientation.portrait ? 1 : 3;

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Products: ${products.length} / $totalProducts',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.all(8),
                  gridDelegate:
                      SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    childAspectRatio: 2 / 3,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
                  itemCount: products.length,
                  itemBuilder: (context, index) {
                    return _buildProductCard(products[index]);
                  },
                ),
              ),
            ],
          );
        },
      );
    }

    return BasePage(body: body, index: 1);
  }
}

