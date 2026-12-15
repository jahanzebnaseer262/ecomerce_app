import 'package:e_commerce/features/shop/controllers/coupon_controller.dart';
import 'package:e_commerce/common/widgets/widgets_login_signup/Success/success_screen.dart';
import 'package:e_commerce/data/repositries/orders/order_repository.dart';
import 'package:e_commerce/features/authentication/screens/bottom_navigation.dart';
import 'package:e_commerce/features/personalization/controllers/address_controller.dart';
import 'package:e_commerce/features/shop/controllers/cart_controller.dart';
import 'package:e_commerce/features/shop/controllers/reservation_controller.dart';
import 'package:e_commerce/features/shop/screens/check_out/widgets/card_payment.dart';
import 'package:e_commerce/features/shop/models/order_model.dart';
import 'package:e_commerce/utils/constants/image_strings.dart';
import 'package:e_commerce/utils/network_manager/network_manager.dart';
import 'package:e_commerce/utils/popups/full_screen_loader.dart';
import 'package:e_commerce/utils/popups/loaders.dart';
import 'package:get/get.dart';

/// Placing orders (checkout) and the "My Orders" list.
class OrderController extends GetxController {
  /// Created on first use and kept until logout.
  static OrderController get instance => Get.isRegistered<OrderController>()
      ? Get.find()
      : Get.put(OrderController(), permanent: true);

  final repository = OrderRepository();
  final isLoading = false.obs;
  final isPlacing = false.obs;
  final orders = <OrderModel>[].obs;

  /// Chosen at checkout: 'cod' (Cash on Delivery) or 'card'.
  final paymentMethod = 'cod'.obs;

  @override
  void onInit() {
    super.onInit();
    fetchOrders();
  }

  Future<void> fetchOrders() async {
    try {
      isLoading.value = true;
      orders.assignAll(await repository.getOrders());
    } catch (e) {
      _showError(e);
    } finally {
      isLoading.value = false;
    }
  }

  /// Put a newer copy of an order into the list (e.g. after it was paid).
  void replaceOrder(OrderModel order) {
    final index = orders.indexWhere((o) => o.id == order.id);
    if (index >= 0) orders[index] = order;
  }

  /// Checkout button: place the cart as an order, paid on delivery or by card.
  Future<void> placeOrder() async {
    if (isPlacing.value) return;
    final cart = CartController.instance;
    final address = AddressController.instance.selectedAddress;

    if (cart.items.isEmpty) {
      TLoaders.warningSnackBar(title: 'Your cart is empty', message: 'Add some products first.');
      return;
    }
    if (address == null) {
      TLoaders.warningSnackBar(
          title: 'No delivery address', message: 'Please add or choose a delivery address.');
      return;
    }
    if (!await NetworkManager.instance.isConnected()) return;

    try {
      isPlacing.value = true;
      TFullScreenLoader.openLoadingDialog('Placing your order...', TImages.dockerAnimation);
      final coupon = CouponController.instance;
      final order = await repository.placeOrder(address.id,
          paymentMethod: paymentMethod.value, couponCode: coupon.applied.value?.code);
      TFullScreenLoader.stopLoading();

      cart.clearAfterOrder();
      coupon.remove();
      orders.insert(0, order);

      if (order.isCard) {
        // Home screen, then the card payment screen on top
        Get.offUntil(GetPageRoute(page: () => CardPaymentScreen(order: order)), (route) => route.isFirst);
        return;
      }

      Get.offAll(() => SuccessScreen(
            title: 'Order placed!',
            image: TImages.successfulPaymentIcon,
            subTitle: 'Order #${order.orderNumber}: please pay '
                '\$${order.total.toStringAsFixed(2)} on delivery.',
            onPressed: () => Get.offAll(() => const NavigationMenu()),
          ));
    } catch (e) {
      TFullScreenLoader.stopLoading();
      if (!ReservationController.showIfReservedMessage(_message(e))) _showError(e);
      // A coupon that can no longer be used is removed (the message says why)
      if (CouponController.instance.applied.value != null && _message(e).toLowerCase().contains('coupon')) {
        CouponController.instance.remove();
      }
      // Prices or stock may have changed: show the cart as it is now
      await cart.fetchCart();
    } finally {
      isPlacing.value = false;
    }
  }

  /// Cancel an order that has not been processed yet.
  Future<bool> cancelOrder(OrderModel order) async {
    try {
      await repository.cancelOrder(order.id);
      await fetchOrders();
      TLoaders.successSnackBar(title: 'Order cancelled', message: 'Order #${order.orderNumber} was cancelled.');
      return true;
    } catch (e) {
      _showError(e);
      return false;
    }
  }

  String _message(Object e) => e.toString().replaceFirst('Exception: ', '');

  void _showError(Object e) => TLoaders.errorSnackBar(title: 'oh snap!', message: _message(e));
}
