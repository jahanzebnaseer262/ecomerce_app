/// Shipping and tax shown in the cart and at checkout.
/// The server (place_order in supabase/setup.sql) uses the same rules and
/// always has the final say, so change both together.
class TPricingCalculator {
  /// Pakistan: flat shipping fee for orders below [freeShippingFrom].
  static const double shippingFee = 6;

  /// Pakistan: orders from this amount ship for free.
  static const double freeShippingFrom = 100;

  /// Shipping to all other countries.
  static const double internationalShippingFee = 25;

  /// No tax in the demo shop.
  static const double taxRate = 0;

  static double shippingCost(double subtotal, {bool domestic = true}) {
    if (subtotal <= 0) return 0;
    if (!domestic) return internationalShippingFee;
    return subtotal >= freeShippingFrom ? 0 : shippingFee;
  }

  static double tax(double subtotal) =>
      double.parse((subtotal * taxRate).toStringAsFixed(2));

  static double total(double subtotal, {bool domestic = true}) =>
      subtotal + shippingCost(subtotal, domestic: domestic) + tax(subtotal);
}
