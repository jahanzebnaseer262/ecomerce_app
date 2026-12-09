import 'product_model.dart';

/// A brand from the 'brands' table.
class BrandModel {
  final String id;
  final String name;

  /// Web address of the logo ('' when the brand has no logo).
  final String logo;
  final bool isFeatured;

  /// Number of products of this brand (from products(count)).
  final int productsCount;

  const BrandModel({
    required this.id,
    required this.name,
    this.logo = '',
    this.isFeatured = false,
    this.productsCount = 0,
  });

  static BrandModel empty() => const BrandModel(id: '', name: '');

  factory BrandModel.fromJson(Map<String, dynamic>? json) {
    if (json == null || json.isEmpty) return BrandModel.empty();

    // products(count) comes back as [{"count": 12}]
    var count = 0;
    final products = json['products'];
    if (products is List && products.isNotEmpty && products.first is Map) {
      count = (products.first['count'] as num?)?.toInt() ?? 0;
    }

    return BrandModel(
      id: json['id'] ?? '',
      name: json['name'] ?? '',
      logo: ProductModel.imageUrl(json['logo']),
      isFeatured: json['isFeatured'] ?? false,
      productsCount: count,
    );
  }
}
