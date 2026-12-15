import 'package:e_commerce/features/shop/controllers/coupon_controller.dart';
import 'package:e_commerce/data/repositries/cart/cart_repository.dart';
import 'package:e_commerce/features/shop/models/cart_item_model.dart';
import 'package:e_commerce/features/shop/models/product_model.dart';
import 'package:e_commerce/utils/helpers/pricing_calculator.dart';
import 'package:e_commerce/utils/popups/loaders.dart';
import 'package:e_commerce/features/shop/controllers/reservation_controller.dart';
import 'package:e_commerce/features/personalization/controllers/address_controller.dart';
import 'package:get/get.dart';

/// The signed-in user's cart, saved in Supabase so it is the same on
/// every device. Totals here are for display; the server recalculates
/// them when the order is placed.
class CartController extends GetxController {
  /// Created on first use and kept until logout.
  static CartController get instance => Get.isRegistered<CartController>()
      ? Get.find()
      : Get.put(CartController(), permanent: true);

  /// Most of one item a customer can order at once.
  static const int maxPerItem = 10;

  final repository = CartRepository();
  final isLoading = false.obs;
  final items = <CartItemModel>[].obs;

  @override
  void onInit() {
    super.onInit();
    fetchCart();
  }

  /// Number of items (for the badge on the cart icon).
  int get itemCount => items.fold(0, (sum, i) => sum + i.quantity);
  double get subtotal => items.fold(0.0, (sum, i) => sum + i.lineTotal);
  /// Coupon discount at checkout (calculated by the server).
  double get discount {
    if (!Get.isRegistered<CouponController>()) return 0;
    final d = CouponController.instance.discount;
    return d > subtotal ? subtotal : d;
  }

  bool get _freeShipping => Get.isRegistered<CouponController>() && CouponController.instance.freeShipping;

  double get shippingFee => TPricingCalculator.shippingCost(subtotal - discount,
      domestic: isDomesticDelivery, freeShipping: _freeShipping);
  double get taxAmount => TPricingCalculator.tax(subtotal);
  double get total => TPricingCalculator.total(subtotal,
      domestic: isDomesticDelivery, discount: discount, freeShipping: _freeShipping);

  /// Delivery to Pakistan (domestic shipping, Cash on Delivery possible),
  /// decided by the selected address.
  bool get isDomesticDelivery {
    if (!Get.isRegistered<AddressController>()) return true;
    return AddressController.instance.selectedAddress?.isDomestic ?? true;
  }

  Future<void> fetchCart() async {
    try {
      isLoading.value = true;
      items.assignAll(await repository.getCartItems());
    } catch (e) {
      _showError(e);
    } finally {
      isLoading.value = false;
    }
  }

  CartItemModel? _find(String productId, String? variantId) =>
      items.firstWhereOrNull((i) => i.product.id == productId && i.variation?.id == variantId);

  /// How many of this product (and size) are already in the cart.
  int quantityInCart(String productId, [String? variantId]) =>
      _find(productId, variantId)?.quantity ?? 0;

  /// Add [quantity] of a product (in the chosen size) to the cart.
  /// Returns true when it was added.
  Future<bool> addToCart(ProductModel product,
      {ProductVariationModel? variation, int quantity = 1}) async {
    if (product.hasVariations && variation == null) {
      TLoaders.warningSnackBar(title: 'Choose a size', message: 'Please select a size first.');
      return false;
    }
    final stock = variation?.stock ?? product.stock;
    final existing = _find(product.id, variation?.id);
    final wanted = (existing?.quantity ?? 0) + quantity;
    final limit = stock < maxPerItem ? stock : maxPerItem;

    if (stock <= 0) {
      // Sold out, or held by another shopper who is paying right now?
      final reservations = ReservationController.instance;
      await reservations.refreshReservations();
      final availableAt = reservations.availableAt(product.id, variation?.id);
      if (availableAt != null) {
        ReservationController.showReservedDialog(itemName: product.title, availableAt: availableAt);
      } else {
        TLoaders.warningSnackBar(title: 'Out of stock', message: 'This item is not available right now.');
      }
      return false;
    }
    if (wanted > limit) {
      TLoaders.warningSnackBar(
          title: 'Limit reached',
          message: existing == null
              ? 'You can add up to $limit of this item.'
              : 'You already have ${existing.quantity} in your cart (maximum $limit).');
      return false;
    }

    try {
      if (existing != null) {
        await repository.updateQuantity(existing.id, wanted);
        items[items.indexOf(existing)] = existing.copyWith(quantity: wanted);
      } else {
        final id = await repository.addItem(
            productId: product.id, variantId: variation?.id, quantity: quantity);
        items.add(CartItemModel(id: id, product: product, variation: variation, quantity: quantity));
      }
      TLoaders.hideSnackBar();
      TLoaders.customToast(message: 'Added to your cart', duration: const Duration(milliseconds: 1200));
      return true;
    } catch (e) {
      _showError(e);
      return false;
    }
  }

  /// + button in the cart
  Future<void> increase(CartItemModel item) async {
    final limit = item.stock < maxPerItem ? item.stock : maxPerItem;
    if (item.quantity >= limit) {
      TLoaders.warningSnackBar(title: 'Limit reached', message: 'You can order up to $limit of this item.');
      return;
    }
    await _setQuantity(item, item.quantity + 1);
  }

  /// - button in the cart (removes the item at 1)
  Future<void> decrease(CartItemModel item) async {
    if (item.quantity <= 1) {
      await remove(item);
    } else {
      await _setQuantity(item, item.quantity - 1);
    }
  }

  Future<void> _setQuantity(CartItemModel item, int quantity) async {
    final index = items.indexWhere((i) => i.id == item.id);
    if (index < 0) return;
    items[index] = item.copyWith(quantity: quantity);
    try {
      await repository.updateQuantity(item.id, quantity);
    } catch (e) {
      _showError(e);
      await fetchCart();
    }
  }

  Future<void> remove(CartItemModel item) async {
    items.removeWhere((i) => i.id == item.id);
    try {
      await repository.removeItem(item.id);
      TLoaders.customToast(message: 'Removed from your cart', duration: const Duration(milliseconds: 1200));
    } catch (e) {
      _showError(e);
      await fetchCart();
    }
  }

  /// Empty the cart on this device after an order (the server has
  /// already emptied it).
  void clearAfterOrder() => items.clear();

  void _showError(Object e) => TLoaders.errorSnackBar(
      title: 'oh snap!', message: e.toString().replaceFirst('Exception: ', ''));
}
