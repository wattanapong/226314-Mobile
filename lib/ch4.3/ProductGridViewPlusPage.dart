import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:logger/logger.dart';

import 'BasePage.dart';
import 'Product.dart';

final Logger log = Logger();

class ProductGridViewPlusPage extends StatefulWidget {
  const ProductGridViewPlusPage({super.key});

  @override
  State<ProductGridViewPlusPage> createState() => ProductGridViewPlusPageState();
}

class ProductGridViewPlusPageState extends State<ProductGridViewPlusPage> {
  static const String _apiHost = 'api.mercular.com';
  static const String _apiPath = '/api/browsing/brand/product';

  static const List<int> _categoryIds = [
    2157,
    2303,
    2304,
    2511,
    2305,
    2467,
    2510,
    2499,
    2500,
    2506,
  ];

  static const int _pageSize = 20;
  static const int _brandId = 1913;

  int _itemsPerRow = 2;

  // These values are the sort options shown in the supplied API response.
  static const Map<String, String> _sortOptions = {
    'recommended': 'แนะนำ',
    'price-asc': 'ราคาต่ำไปสูง',
    'price-desc': 'ราคาสูงไปต่ำ',
  };

  final ScrollController _scrollController = ScrollController();

  List<Product> products = [];

  String _sortBy = 'recommended';
  int _nextOffset = 0;
  int totalProducts = 0;

  bool isLoading = true;
  bool isLoadingMore = false;
  bool hasMore = true;

  String? errorMessage;
  String? loadMoreError;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadProducts(reset: true);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  Uri _buildApiUri({required int offset}) {
    final queryParameters = <String, String>{
      'from': offset.toString(),
      'size': _pageSize.toString(),
      'sortBy': _sortBy,
      'brandId': _brandId.toString(),
    };

    // Build the repeated categoryId[] query parameters explicitly.
    final categoryQuery = _categoryIds
        .map((id) => 'categoryId%5B%5D=$id')
        .join('&');

    final otherQuery = queryParameters.entries
        .map(
          (entry) =>
              '${Uri.encodeQueryComponent(entry.key)}='
              '${Uri.encodeQueryComponent(entry.value)}',
        )
        .join('&');

    return Uri.parse(
      'https://$_apiHost$_apiPath?$categoryQuery&$otherQuery',
    );
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;

    // Request the next page before the user reaches the end.
    if (_scrollController.position.extentAfter < 500) {
      _loadProducts();
    }
  }

  Future<void> _changeSort(String? newSort) async {
    if (newSort == null || newSort == _sortBy) return;

    setState(() {
      _sortBy = newSort;
    });

    // A different sort order requires a fresh first page.
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }

    await _loadProducts(reset: true);
  }

  Future<void> _loadProducts({bool reset = false}) async {
    if ((!reset && isLoadingMore) ||
        (!reset && (!hasMore || isLoading))) {
      return;
    }

    final int requestedOffset = reset ? 0 : _nextOffset;
    final String requestedSort = _sortBy;

    setState(() {
      if (reset) {
        isLoading = true;
        errorMessage = null;
        loadMoreError = null;
        isLoadingMore = false;
        hasMore = true;
        _nextOffset = 0;
        totalProducts = 0;
        products = [];
      } else {
        isLoadingMore = true;
        loadMoreError = null;
      }
    });

    try {
      final uri = _buildApiUri(offset: requestedOffset);

      log.i('Fetching products: $uri');

      final response = await http.get(
        uri,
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

      final int apiTotal = _toInt(data['totalProduct']);

      if (!mounted) return;

      // Ignore a response if the selected sorting mode has changed
      // while this request was in progress.
      if (requestedSort != _sortBy) return;

      setState(() {
        if (reset) {
          products = loadedProducts;
        } else {
          // Append the next page, avoiding duplicate product IDs.
          final existingIds = products.map((p) => p.id).toSet();

          products.addAll(
            loadedProducts.where(
              (product) => !existingIds.contains(product.id),
            ),
          );
        }

        totalProducts = apiTotal;
        _nextOffset = requestedOffset + productJson.length;

        // Stop when the API returns an empty/short page or all products
        // have been loaded.
        hasMore = productJson.length == _pageSize &&
            _nextOffset < totalProducts;

        isLoading = false;
        isLoadingMore = false;
        errorMessage = null;
        loadMoreError = null;
      });

      log.i(
        'Loaded ${products.length}/$totalProducts products. '
        'Next offset: $_nextOffset',
      );
    } catch (e, stackTrace) {
      log.e(
        'Error fetching Mercular products',
        error: e,
        stackTrace: stackTrace,
      );

      if (!mounted) return;

      setState(() {
        if (reset) {
          isLoading = false;
          errorMessage = e.toString();
        } else {
          isLoadingMore = false;
          loadMoreError = e.toString();
        }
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

  Widget _buildPaginationFooter() {
    if (isLoadingMore) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (loadMoreError != null) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text('Could not load more products.'),
            TextButton(
              onPressed: () => _loadProducts(),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (!hasMore && products.isNotEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(
          child: Text('All products loaded'),
        ),
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildProductGrid() {
    return OrientationBuilder(
      builder: (context, orientation) {
        final crossAxisCount =
            orientation == Orientation.portrait ? 1 : _itemsPerRow;

        // Use GridView.builder to lazy load for better performance with large lists.
        return GridView.builder(
          controller: _scrollController,
          padding: const EdgeInsets.all(8),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            childAspectRatio: 2 / 3,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
          ),
          itemCount: products.length +
              (hasMore || isLoadingMore || loadMoreError != null ? 1 : 0),
          itemBuilder: (context, index) {
            if (index >= products.length) {
              return _buildPaginationFooter();
            }

            return _buildProductCard(products[index]);
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget body;

    if (isLoading && products.isEmpty) {
      body = const Center(
        child: CircularProgressIndicator(),
      );
    } else if (errorMessage != null && products.isEmpty) {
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
                onPressed: () => _loadProducts(reset: true),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    } else if (products.isEmpty && !isLoading) {
      body = const Center(
        child: Text('No products found'),
      );
    } else {
      body = Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Products: ${products.length} / $totalProducts',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Text('Items/Row:'),
                const SizedBox(width: 8),
                DropdownButton<int>(
                  value: _itemsPerRow,
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _itemsPerRow = value;
                      });
                    }
                  },
                  items: [1,2,3,4,5]
                      .map((count) {
                    return DropdownMenuItem<int>(
                      value: count,
                      child: Text(count.toString()),
                    );
                  }).toList(),
                ),
                const Text('Sort:'),
                const SizedBox(width: 8),
                DropdownButton<String>(
                  value: _sortBy,
                  onChanged: isLoading ? null : _changeSort,
                  items: _sortOptions.entries.map((entry) {
                    return DropdownMenuItem<String>(
                      value: entry.key,
                      child: Text(entry.value),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          if (errorMessage != null)
            MaterialBanner(
              content: Text('Refresh failed: $errorMessage'),
              actions: [
                TextButton(
                  onPressed: () => _loadProducts(reset: true),
                  child: const Text('Retry'),
                ),
              ],
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => _loadProducts(reset: true),
              child: _buildProductGrid(),
            ),
          ),
        ],
      );
    }

    return BasePage(body: body, index: 2);
  }
}
