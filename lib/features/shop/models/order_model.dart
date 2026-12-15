import 'package:e_commerce/utils/constants/enums.dart';

import 'address_model.dart';
import 'product_model.dart';

/// One product line inside an order, as it was when the order was placed.
class OrderItemModel {
  final String productId;
  final String title;
  final String image;
  final Map<String, String> attributes;
  final double unitPrice;
  final int quantity;

  const OrderItemModel({
    required this.productId,
    required this.title,
    required this.image,
    required this.attributes,
    required this.unitPrice,
    required this.quantity,
  });

  double get lineTotal => unitPrice * quantity;

  factory OrderItemModel.fromJson(Map<String, dynamic> json) {
    final raw = json['attributes'];
    return OrderItemModel(
      productId: json['productId'] ?? '',
      title: json['title'] ?? '',
      image: ProductModel.imageUrl(json['image']),
      attributes: raw is Map
          ? raw.map((k, v) => MapEntry(k.toString(), v.toString()))
          : const {},
      unitPrice: (json['unitPrice'] as num?)?.toDouble() ?? 0,
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
    );
  }
}

/// An order from the 'orders' table, with its items.
class OrderModel {
  final String id;
  final int orderNumber;
  final OrderStatus status;
  final String paymentMethod;
  /// 'unpaid', 'paid' or 'refunded'
  final String paymentStatus;
  /// Card orders: must be paid before this time, or they are cancelled.
  final DateTime? paymentExpiresAt;
  final double subtotal;
  final String? couponCode;
  final double discount;
  final double shippingFee;
  final double taxAmount;
  final double total;
  final AddressModel address;
  final DateTime date;
  final List<OrderItemModel> items;

  const OrderModel({
    required this.id,
    required this.orderNumber,
    required this.status,
    required this.paymentMethod,
    required this.paymentStatus,
    this.paymentExpiresAt,
    required this.subtotal,
    this.couponCode,
    this.discount = 0,
    required this.shippingFee,
    required this.taxAmount,
    required this.total,
    required this.address,
    required this.date,
    required this.items,
  });

  static const String selectQuery = '*, items:order_items(*)';

  /// Expected delivery: 5 days after the order was placed.
  DateTime get expectedDelivery => date.add(const Duration(days: 5));

  bool get canCancel => status == OrderStatus.pending && paymentStatus == 'unpaid';

  bool get isCard => paymentMethod == 'card';

  /// A card order that is still waiting for its payment.
  bool get awaitingPayment =>
      isCard &&
      paymentStatus == 'unpaid' &&
      status == OrderStatus.pending &&
      (paymentExpiresAt == null || paymentExpiresAt!.isAfter(DateTime.now()));

  int get itemCount => items.fold(0, (sum, i) => sum + i.quantity);

  String get paymentMethodName => switch (paymentMethod) {
        'cod' => 'Cash on Delivery',
        'card' => 'Credit / Debit Card',
        _ => paymentMethod,
      };

  /// e.g. "Paid", "Awaiting payment", "Refunded", "Pay on delivery"
  String get paymentStatusName {
    if (paymentStatus == 'paid') return 'Paid';
    if (paymentStatus == 'refunded') return 'Refunded';
    if (!isCard) return 'Pay on delivery';
    return awaitingPayment ? 'Awaiting payment' : 'Not paid';
  }

  OrderModel copyWith({
    OrderStatus? status,
    String? paymentStatus,
    DateTime? paymentExpiresAt,
  }) =>
      OrderModel(
        id: id,
        orderNumber: orderNumber,
        status: status ?? this.status,
        paymentMethod: paymentMethod,
        paymentStatus: paymentStatus ?? this.paymentStatus,
        paymentExpiresAt: paymentExpiresAt ?? this.paymentExpiresAt,
        subtotal: subtotal,
        couponCode: couponCode,
        discount: discount,
        shippingFee: shippingFee,
        taxAmount: taxAmount,
        total: total,
        address: address,
        date: date,
        items: items,
      );

  factory OrderModel.fromJson(Map<String, dynamic> json) => OrderModel(
        id: json['id'] ?? '',
        orderNumber: (json['orderNumber'] as num?)?.toInt() ?? 0,
        status: OrderStatus.values.firstWhere(
          (s) => s.name == json['status'],
          orElse: () => OrderStatus.pending,
        ),
        paymentMethod: json['paymentMethod'] ?? 'cod',
        paymentStatus: json['paymentStatus'] ?? 'unpaid',
        paymentExpiresAt: DateTime.tryParse(json['paymentExpiresAt'] ?? '')?.toLocal(),
        subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0,
        couponCode: json['couponCode'],
        discount: (json['discount'] as num?)?.toDouble() ?? 0,
        shippingFee: (json['shippingFee'] as num?)?.toDouble() ?? 0,
        taxAmount: (json['taxAmount'] as num?)?.toDouble() ?? 0,
        total: (json['total'] as num?)?.toDouble() ?? 0,
        address: json['shippingAddress'] is Map<String, dynamic>
            ? AddressModel.fromJson(json['shippingAddress'])
            : const AddressModel(name: '', phoneNumber: '', street: '', city: '', country: ''),
        date: DateTime.tryParse(json['created_at'] ?? '')?.toLocal() ?? DateTime.now(),
        items: (json['items'] as List? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(OrderItemModel.fromJson)
            .toList(),
      );
}
