/// A coupon shown in My Coupons (from the my_coupons() database function).
class CouponModel {
  final String code;
  final String description;
  final String discountType; // 'percent', 'fixed' or 'shipping'
  final double value;
  final double? maxDiscount;
  final double minSubtotal;
  final DateTime? expiresAt;

  /// 'available', 'used', 'fully_used' or 'first_order_only'
  final String status;

  const CouponModel({
    required this.code,
    required this.description,
    required this.discountType,
    required this.value,
    this.maxDiscount,
    required this.minSubtotal,
    this.expiresAt,
    required this.status,
  });

  bool get isAvailable => status == 'available';

  /// Short label for the coupon card, e.g. "10% OFF", "$5 OFF", "FREE SHIPPING".
  String get badge => switch (discountType) {
        'percent' => '${value.toStringAsFixed(value % 1 == 0 ? 0 : 1)}% OFF',
        'fixed' => '\$${value.toStringAsFixed(value % 1 == 0 ? 0 : 2)} OFF',
        _ => 'FREE SHIPPING',
      };

  String get statusText => switch (status) {
        'available' => 'Available',
        'used' => 'Already used',
        'fully_used' => 'Fully used',
        'first_order_only' => 'First order only',
        _ => status,
      };

  factory CouponModel.fromJson(Map<String, dynamic> json) => CouponModel(
        code: json['code'] ?? '',
        description: json['description'] ?? '',
        discountType: json['discountType'] ?? 'fixed',
        value: (json['value'] as num?)?.toDouble() ?? 0,
        maxDiscount: (json['maxDiscount'] as num?)?.toDouble(),
        minSubtotal: (json['minSubtotal'] as num?)?.toDouble() ?? 0,
        expiresAt: DateTime.tryParse(json['expiresAt'] ?? '')?.toLocal(),
        status: json['status'] ?? 'available',
      );
}

/// A coupon applied at checkout, as calculated by the server (check_coupon).
class AppliedCoupon {
  final String code;
  final String description;
  final double discount;
  final bool freeShipping;

  const AppliedCoupon({
    required this.code,
    required this.description,
    required this.discount,
    required this.freeShipping,
  });

  factory AppliedCoupon.fromJson(Map<String, dynamic> json) => AppliedCoupon(
        code: json['code'] ?? '',
        description: json['description'] ?? '',
        discount: (json['discount'] as num?)?.toDouble() ?? 0,
        freeShipping: json['freeShipping'] == true,
      );
}
