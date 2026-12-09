import 'package:supabase_flutter/supabase_flutter.dart';

import 'brand_model.dart';

/// One option of a product, e.g. size 42, with its own price and stock.
class ProductVariationModel {
  final String id;
  final String sku;
  final Map<String, String> attributes;
  final double price;
  final double? salePrice;
  final int stock;

  const ProductVariationModel({
    required this.id,
    required this.sku,
    required this.attributes,
    required this.price,
    this.salePrice,
    this.stock = 0,
  });

  factory ProductVariationModel.fromJson(Map<String, dynamic> json) {
    final raw = json['attributes'];
    return ProductVariationModel(
      id: json['id'] ?? '',
      sku: json['sku'] ?? '',
      attributes: raw is Map
          ? raw.map((k, v) => MapEntry(k.toString(), v.toString()))
          : const {},
      price: (json['price'] as num?)?.toDouble() ?? 0,
      salePrice: (json['salePrice'] as num?)?.toDouble(),
      stock: (json['stock'] as num?)?.toInt() ?? 0,
    );
  }
}

/// A product from the 'products' table, with its brand, pictures and options.
class ProductModel {
  final String id;
  final String sku;
  final String title;
  final String description;
  final double price;
  final double? salePrice;
  final int stock;

  /// Web address of the small picture used on product cards.
  final String thumbnail;

  /// Web addresses of all pictures, in display order.
  final List<String> images;
  final BrandModel? brand;
  final String categoryId;
  final bool isFeatured;
  final double rating;
  final int reviewsCount;
  final String productType;
  final String warranty;
  final String shipping;
  final String returnPolicy;
  final List<ProductVariationModel> variations;

  const ProductModel({
    required this.id,
    required this.sku,
    required this.title,
    this.description = '',
    required this.price,
    this.salePrice,
    this.stock = 0,
    this.thumbnail = '',
    this.images = const [],
    this.brand,
    this.categoryId = '',
    this.isFeatured = false,
    this.rating = 0,
    this.reviewsCount = 0,
    this.productType = 'single',
    this.warranty = '',
    this.shipping = '',
    this.returnPolicy = '',
    this.variations = const [],
  });

  /// Columns to request from Supabase for a full product.
  static const String selectQuery =
      '*, brand:brands(*), images:product_images(url, sortOrder), '
      'variations:product_variants(*), reviews:product_reviews(count)';

  /// Name of the storage bucket that holds product pictures and logos.
  static const String bucket = 'product-images';

  /// Turns a picture path stored in the database (e.g. 'ABC-001/1.webp')
  /// into its public web address. Full addresses are returned unchanged.
  static String imageUrl(String? path) {
    if (path == null || path.trim().isEmpty) return '';
    if (path.startsWith('http')) return path;
    return Supabase.instance.client.storage.from(bucket).getPublicUrl(path);
  }

  bool get isOnSale => salePrice != null && salePrice! < price;

  /// The price the customer pays.
  double get finalPrice => isOnSale ? salePrice! : price;

  /// Discount in percent, e.g. 25 for 25% off (0 when not on sale).
  int get discountPercent =>
      isOnSale ? (((price - salePrice!) / price) * 100).round() : 0;

  bool get inStock => stock > 0;

  bool get hasVariations => productType == 'variable' && variations.isNotEmpty;

  /// All values of one option in a natural order,
  /// e.g. 'Size' -> ['S', 'M', 'L', 'XL'] or ['40', '41', ...].
  List<String> attributeValues(String name) {
    const clothing = ['XXS', 'XS', 'S', 'M', 'L', 'XL', 'XXL', 'XXXL'];
    int rank(String v) {
      final i = clothing.indexOf(v.toUpperCase());
      if (i >= 0) return i;
      return 100 + (double.tryParse(v) ?? 0).round();
    }
    return variations
        .map((v) => v.attributes[name])
        .whereType<String>()
        .toSet()
        .toList()
      ..sort((a, b) {
        final byRank = rank(a).compareTo(rank(b));
        return byRank != 0 ? byRank : a.compareTo(b);
      });
  }

  /// Names of the options this product has, e.g. ['Size'].
  List<String> get attributeNames =>
      variations.expand((v) => v.attributes.keys).toSet().toList();

  static ProductModel empty() =>
      const ProductModel(id: '', sku: '', title: '', price: 0);

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    final imageRows = (json['images'] as List? ?? [])
        .whereType<Map>()
        .toList()
      ..sort((a, b) =>
          ((a['sortOrder'] as num?) ?? 0).compareTo((b['sortOrder'] as num?) ?? 0));

    var reviews = 0;
    final reviewRows = json['reviews'];
    if (reviewRows is List && reviewRows.isNotEmpty && reviewRows.first is Map) {
      reviews = (reviewRows.first['count'] as num?)?.toInt() ?? 0;
    }

    final thumbnail = imageUrl(json['thumbnail']);
    final images = imageRows.map((r) => imageUrl(r['url'] as String?)).toList();

    return ProductModel(
      id: json['id'] ?? '',
      sku: json['sku'] ?? '',
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      price: (json['price'] as num?)?.toDouble() ?? 0,
      salePrice: (json['salePrice'] as num?)?.toDouble(),
      stock: (json['stock'] as num?)?.toInt() ?? 0,
      thumbnail: thumbnail,
      images: images.isEmpty && thumbnail.isNotEmpty ? [thumbnail] : images,
      brand: json['brand'] is Map<String, dynamic>
          ? BrandModel.fromJson(json['brand'])
          : null,
      categoryId: json['categoryId'] ?? '',
      isFeatured: json['isFeatured'] ?? false,
      rating: (json['rating'] as num?)?.toDouble() ?? 0,
      reviewsCount: reviews,
      productType: json['productType'] ?? 'single',
      warranty: json['warranty'] ?? '',
      shipping: json['shipping'] ?? '',
      returnPolicy: json['returnPolicy'] ?? '',
      variations: (json['variations'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(ProductVariationModel.fromJson)
          .toList(),
    );
  }
}

/// A customer review from the 'product_reviews' table.
class ProductReviewModel {
  final String reviewerName;
  final int rating;
  final String comment;
  final DateTime? date;

  const ProductReviewModel({
    required this.reviewerName,
    required this.rating,
    required this.comment,
    this.date,
  });

  factory ProductReviewModel.fromJson(Map<String, dynamic> json) =>
      ProductReviewModel(
        reviewerName: json['reviewerName'] ?? '',
        rating: (json['rating'] as num?)?.toInt() ?? 0,
        comment: json['comment'] ?? '',
        date: DateTime.tryParse(json['created_at'] ?? ''),
      );
}
