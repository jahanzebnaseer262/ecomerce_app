import 'package:e_commerce/features/shop/models/coupon_model.dart';
import 'package:e_commerce/features/shop/models/order_model.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Where a card payment stands, as reported by the server.
class CardPaymentState {
  final String paymentStatus; // 'unpaid', 'paid' or 'refunded'
  final String status; // order status, e.g. 'pending', 'processing', 'cancelled'
  final DateTime? expiresAt;
  final String? checkoutUrl; // Safepay's payment page (only from startCardPayment)
  final String? error; // message for the customer, if the payment cannot go ahead

  const CardPaymentState({
    required this.paymentStatus,
    required this.status,
    this.expiresAt,
    this.checkoutUrl,
    this.error,
  });

  factory CardPaymentState.fromJson(Map<String, dynamic> json) => CardPaymentState(
        paymentStatus: json['paymentStatus'] ?? 'unpaid',
        status: json['status'] ?? 'pending',
        expiresAt: DateTime.tryParse(json['expiresAt'] ?? '')?.toLocal(),
        checkoutUrl: json['checkoutUrl'],
        error: json['error'],
      );
}

/// Places and reads the signed-in user's orders.
/// Prices are worked out on the server by place_order(), never in the app.
/// Card payments go through the 'payments' Edge Function, which talks to
/// Safepay; the app never sees card details or the Safepay secret key.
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

  Future<OrderModel> getOrder(String orderId) async {
    final row = await supaBase
        .from('orders')
        .select(OrderModel.selectQuery)
        .eq('id', orderId)
        .single();
    return OrderModel.fromJson(row);
  }

  ///Turn the cart into an order delivered to the given address,
  ///paid by 'cod' (cash on delivery) or 'card'. Returns the new order.
  Future<OrderModel> placeOrder(String addressId, {String paymentMethod = 'cod', String? couponCode}) async {
    try {
      final orderId = await supaBase.rpc('place_order', params: {
        'p_address_id': addressId,
        'p_payment_method': paymentMethod,
        if (couponCode != null) 'p_coupon_code': couponCode,
      });
      return await getOrder(orderId as String);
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

  /// Check a coupon for the signed-in customer's cart (server-side rules,
  /// at most 5 wrong codes per 10 minutes). Returns the server's answer.
  Future<Map<String, dynamic>> checkCoupon(String code, String? addressId) async {
    try {
      final result = await supaBase.rpc('check_coupon', params: {
        'p_code': code,
        'p_address_id': addressId,
      });
      return Map<String, dynamic>.from(result as Map);
    } catch (e) {
      throw Exception('Could not check the coupon. Please try again.');
    }
  }

  /// Public coupons with this customer's status (My Coupons).
  Future<List<CouponModel>> getMyCoupons() async {
    try {
      final rows = await supaBase.rpc('my_coupons');
      return (rows as List).whereType<Map<String, dynamic>>().map(CouponModel.fromJson).toList();
    } catch (e) {
      throw Exception('Could not load your coupons. Please try again.');
    }
  }

  /// Items held by other shoppers' unpaid card orders (counts and times only).
  Future<List<Map<String, dynamic>>> getReservations() async {
    final rows = await supaBase.rpc('get_reservations');
    return (rows as List).whereType<Map<String, dynamic>>().toList();
  }

  /// Get Safepay's payment page for a card order.
  /// [returnUrl]: where Safepay sends the customer afterwards (web only).
  Future<CardPaymentState> startCardPayment(String orderId, {String? returnUrl}) =>
      _payments({'action': 'start', 'orderId': orderId, if (returnUrl != null) 'returnUrl': returnUrl});

  /// Ask the server whether a card order has been paid.
  Future<CardPaymentState> checkCardPayment(String orderId) =>
      _payments({'action': 'check', 'orderId': orderId});

  Future<CardPaymentState> _payments(Map<String, dynamic> body) async {
    try {
      final response = await supaBase.functions.invoke('payments', body: body);
      return CardPaymentState.fromJson(Map<String, dynamic>.from(response.data as Map));
    } on FunctionException catch (e) {
      // The server's own messages are written for customers.
      final details = e.details;
      if (details is Map && details['error'] is String) {
        if (details['paymentStatus'] is String) {
          return CardPaymentState.fromJson(Map<String, dynamic>.from(details));
        }
        throw Exception(details['error']);
      }
      throw Exception('Card payments are not available right now. Please try again in a moment.');
    } catch (e) {
      throw Exception('Could not reach the payment service. Please check your connection.');
    }
  }

  /// Our own database messages use code P0001 (raise exception);
  /// anything else gets a general message so no internal details leak.
  String _customerMessage(PostgrestException e, String fallback) =>
      e.code == 'P0001' && e.message.isNotEmpty ? e.message : fallback;
}
