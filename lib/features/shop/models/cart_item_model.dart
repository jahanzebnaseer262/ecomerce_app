import 'product_model.dart';

/// One line in the cart: a product, the chosen size (if any) and how many.
class CartItemModel {
  final String id;
  final ProductModel product;
  final ProductVariationModel? variation;
  final int quantity;

  const CartItemModel({
    required this.id,
    required this.product,
    this.variation,
    required this.quantity,
  });

  /// Columns to request from Supabase for a cart row.
  static const String selectQuery =
      'id, quantity, "variantId", product:products(*, brand:brands(*)), '
      'variation:product_variants(*)';

  /// Price of one item, using the size's own price when it has one.
  double get unitPrice {
    final v = variation;
    if (v == null) return product.finalPrice;
    return (v.salePrice != null && v.salePrice! < v.price) ? v.salePrice! : v.price;
  }

  double get lineTotal => unitPrice * quantity;

  /// How many are available to buy.
  int get stock => variation?.stock ?? product.stock;

  /// Chosen options, e.g. {'Size': '42'}.
  Map<String, String> get attributes => variation?.attributes ?? const {};

  CartItemModel copyWith({int? quantity}) => CartItemModel(
        id: id,
        product: product,
        variation: variation,
        quantity: quantity ?? this.quantity,
      );

  factory CartItemModel.fromJson(Map<String, dynamic> json) => CartItemModel(
        id: json['id'] ?? '',
        product: json['product'] is Map<String, dynamic>
            ? ProductModel.fromJson(json['product'])
            : ProductModel.empty(),
        variation: json['variation'] is Map<String, dynamic>
            ? ProductVariationModel.fromJson(json['variation'])
            : null,
        quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      );
}
