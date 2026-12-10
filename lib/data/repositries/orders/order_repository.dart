import 'package:e_commerce/features/shop/models/order_model.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Places and reads the signed-in user's orders.
/// Prices are worked out on the server by place_order(), never in the app.
class OrderRepository extends GetxController {
  static OrderRepository get instance => Get.find();

  final supaBase = Supabase.instance.client;

  ///All orders, newest first
  Future<List<OrderModel>> getOrders() async {
    try {
      final rows = await supaBase
          .from('orders')
          .select(OrderModel.selectQuery)
          .order('created_at', ascending: false);
      return rows.map(OrderModel.fromJson).toList();
    } catch (e) {
      throw Exception('Could not load your orders. Please try again.');
    }
  }

  ///Turn the cart into an order delivered to the given address.
  ///Returns the new order.
  Future<OrderModel> placeOrder(String addressId) async {
    try {
      final orderId = await supaBase.rpc('place_order', params: {'p_address_id': addressId});
      final row = await supaBase
          .from('orders')
          .select(OrderModel.selectQuery)
          .eq('id', orderId as String)
          .single();
      return OrderModel.fromJson(row);
    } on PostgrestException catch (e) {
      // Messages from place_order are written for customers
      // (e.g. "Only 2 left of ..."), so they can be shown as they are.
      throw Exception(_customerMessage(e, 'Could not place your order. Please try again.'));
    } catch (e) {
      throw Exception('Could not place your order. Please try again.');
    }
  }

  Future<void> cancelOrder(String orderId) async {
    try {
      await supaBase.rpc('cancel_order', params: {'p_order_id': orderId});
    } on PostgrestException catch (e) {
      throw Exception(_customerMessage(e, 'Could not cancel the order. Please try again.'));
    } catch (e) {
      throw Exception('Could not cancel the order. Please try again.');
    }
  }

  /// Our own database messages use code P0001 (raise exception);
  /// anything else gets a general message so no internal details leak.
  String _customerMessage(PostgrestException e, String fallback) =>
      e.code == 'P0001' && e.message.isNotEmpty ? e.message : fallback;
}
