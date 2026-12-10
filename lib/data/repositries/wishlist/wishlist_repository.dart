import 'package:e_commerce/features/shop/models/product_model.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Saves and reads the signed-in user's wishlist (the heart button).
class WishlistRepository extends GetxController {
  static WishlistRepository get instance => Get.find();

  final supaBase = Supabase.instance.client;

  ///Ids of all saved products
  Future<Set<String>> getWishlistIds() async {
    try {
      final rows = await supaBase.from('wishlist').select('productId');
      return rows.map((r) => r['productId'] as String).toSet();
    } catch (e) {
      throw Exception('Could not load your wishlist. Please try again.');
    }
  }

  ///Saved products, newest first
  Future<List<ProductModel>> getWishlistProducts() async {
    try {
      final rows = await supaBase
          .from('wishlist')
          .select('product:products(${ProductModel.selectQuery})')
          .order('created_at', ascending: false);
      return rows
          .map((r) => r['product'])
          .whereType<Map<String, dynamic>>()
          .map(ProductModel.fromJson)
          .toList();
    } catch (e) {
      throw Exception('Could not load your wishlist. Please try again.');
    }
  }

  Future<void> add(String productId) async {
    try {
      await supaBase.from('wishlist').insert({'productId': productId});
    } on PostgrestException catch (e) {
      // Already saved (e.g. tapped on another phone): nothing to do
      if (e.code == '23505') return;
      throw Exception('Could not save to your wishlist. Please try again.');
    } catch (e) {
      throw Exception('Could not save to your wishlist. Please try again.');
    }
  }

  Future<void> remove(String productId) async {
    try {
      await supaBase.from('wishlist').delete().eq('productId', productId);
    } catch (e) {
      throw Exception('Could not remove from your wishlist. Please try again.');
    }
  }
}
