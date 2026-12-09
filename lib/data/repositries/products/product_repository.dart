import 'package:e_commerce/features/shop/models/product_model.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Reads products from Supabase (read-only for the app).
class ProductRepository extends GetxController {
  static ProductRepository get instance => Get.find();

  final supaBase = Supabase.instance.client;

  List<ProductModel> _toProducts(List<dynamic> rows) => rows
      .whereType<Map<String, dynamic>>()
      .map(ProductModel.fromJson)
      .toList();

  ///Products marked as featured (Home "Popular Products")
  Future<List<ProductModel>> getFeaturedProducts({int limit = 6}) async {
    try {
      final rows = await supaBase
          .from('products')
          .select(ProductModel.selectQuery)
          .eq('isFeatured', true)
          .order('rating', ascending: false)
          .limit(limit);
      return _toProducts(rows);
    } catch (e) {
      throw Exception('Could not load products. Please try again.');
    }
  }

  ///All products, best rated first
  Future<List<ProductModel>> getAllProducts({int limit = 200}) async {
    try {
      final rows = await supaBase
          .from('products')
          .select(ProductModel.selectQuery)
          .order('rating', ascending: false)
          .limit(limit);
      return _toProducts(rows);
    } catch (e) {
      throw Exception('Could not load products. Please try again.');
    }
  }

  ///Products in any of the given categories (a category and its sub-categories)
  Future<List<ProductModel>> getProductsForCategories(List<String> categoryIds,
      {int limit = 200}) async {
    if (categoryIds.isEmpty) return [];
    try {
      final rows = await supaBase
          .from('products')
          .select(ProductModel.selectQuery)
          .inFilter('categoryId', categoryIds)
          .order('rating', ascending: false)
          .limit(limit);
      return _toProducts(rows);
    } catch (e) {
      throw Exception('Could not load products. Please try again.');
    }
  }

  ///Products of one brand
  Future<List<ProductModel>> getProductsForBrand(String brandId,
      {int limit = 200}) async {
    try {
      final rows = await supaBase
          .from('products')
          .select(ProductModel.selectQuery)
          .eq('brandId', brandId)
          .order('rating', ascending: false)
          .limit(limit);
      return _toProducts(rows);
    } catch (e) {
      throw Exception('Could not load products. Please try again.');
    }
  }

  ///Reviews of one product, newest first
  Future<List<ProductReviewModel>> getReviews(String productId) async {
    try {
      final rows = await supaBase
          .from('product_reviews')
          .select('reviewerName, rating, comment, created_at')
          .eq('productId', productId)
          .order('created_at', ascending: false);
      return rows
          .whereType<Map<String, dynamic>>()
          .map(ProductReviewModel.fromJson)
          .toList();
    } catch (e) {
      throw Exception('Could not load reviews. Please try again.');
    }
  }
}
