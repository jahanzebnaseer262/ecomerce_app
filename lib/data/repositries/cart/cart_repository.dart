import 'package:e_commerce/features/shop/models/cart_item_model.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Reads and changes the signed-in user's cart in Supabase.
class CartRepository extends GetxController {
  static CartRepository get instance => Get.find();

  final supaBase = Supabase.instance.client;

  ///All cart lines, oldest first
  Future<List<CartItemModel>> getCartItems() async {
    try {
      final rows = await supaBase
          .from('cart_items')
          .select(CartItemModel.selectQuery)
          .order('created_at');
      return rows.map(CartItemModel.fromJson).toList();
    } catch (e) {
      throw Exception('Could not load your cart. Please try again.');
    }
  }

  ///Add a new line and return its id
  Future<String> addItem({
    required String productId,
    String? variantId,
    required int quantity,
  }) async {
    try {
      final row = await supaBase
          .from('cart_items')
          .insert({'productId': productId, 'variantId': variantId, 'quantity': quantity})
          .select('id')
          .single();
      return row['id'] as String;
    } catch (e) {
      throw Exception('Could not add to your cart. Please try again.');
    }
  }

  Future<void> updateQuantity(String cartItemId, int quantity) async {
    try {
      await supaBase.from('cart_items').update({'quantity': quantity}).eq('id', cartItemId);
    } catch (e) {
      throw Exception('Could not update your cart. Please try again.');
    }
  }

  Future<void> removeItem(String cartItemId) async {
    try {
      await supaBase.from('cart_items').delete().eq('id', cartItemId);
    } catch (e) {
      throw Exception('Could not update your cart. Please try again.');
    }
  }
}
