/// Shipping and tax shown in the cart and at checkout.
/// The server (place_order in supabase/setup.sql) uses the same rules and
/// always has the final say, so change both together.
class TPricingCalculator {
  /// Flat shipping fee for orders below [freeShippingFrom].
  static const double shippingFee = 6;

  /// Orders from this amount ship for free.
  static const double freeShippingFrom = 100;

  /// No tax in the demo shop.
  static const double taxRate = 0;

  static double shippingCost(double subtotal) =>
      subtotal <= 0 || subtotal >= freeShippingFrom ? 0 : shippingFee;

  static double tax(double subtotal) =>
      double.parse((subtotal * taxRate).toStringAsFixed(2));

  static double total(double subtotal) =>
      subtotal + shippingCost(subtotal) + tax(subtotal);
}
