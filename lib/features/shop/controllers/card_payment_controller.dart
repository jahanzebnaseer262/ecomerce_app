import 'dart:async';
import 'dart:math';

import 'package:e_commerce/common/widgets/widgets_login_signup/Success/success_screen.dart';
import 'package:e_commerce/data/repositries/orders/order_repository.dart';
import 'package:e_commerce/features/authentication/screens/bottom_navigation.dart';
import 'package:e_commerce/features/shop/controllers/order_controller.dart';
import 'package:e_commerce/features/shop/controllers/product_controller.dart';
import 'package:e_commerce/features/shop/models/order_model.dart';
import 'package:e_commerce/utils/constants/enums.dart';
import 'package:e_commerce/utils/constants/image_strings.dart';
import 'package:e_commerce/utils/constants/supabase_config.dart';
import 'package:e_commerce/utils/popups/loaders.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

/// Paying one card order on Safepay's secure page.
/// The app only opens the page and then asks the server whether the order
/// is paid; it never sees card details and can never mark an order paid.
class CardPaymentController extends GetxController {
  CardPaymentController(this.order);

  OrderModel order;
  final _repository = OrderRepository();

  final isStarting = true.obs;
  final isChecking = false.obs;
  final checkoutUrl = RxnString();
  final error = RxnString();
  final paymentStatus = 'unpaid'.obs;
  final orderStatus = 'pending'.obs;
  final expiresAt = Rxn<DateTime>();
  final secondsLeft = 0.obs;
  final pageOpened = false.obs;

  Timer? _clock;
  Timer? _poll;
  bool _finished = false;
  bool _checkedAfterExpiry = false;

  String get amount => '\$${ProductController.formatPrice(order.total)}';

  bool get isCancelled => orderStatus.value == 'cancelled';

  /// The 30 minutes to pay are over (the order may still be confirmed if a
  /// payment was made at the last moment).
  bool get timeIsUp => expiresAt.value != null && secondsLeft.value == 0;

  @override
  void onInit() {
    super.onInit();
    paymentStatus.value = order.paymentStatus;
    orderStatus.value = order.status.name;
    expiresAt.value = order.paymentExpiresAt;
    _tick();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    start();
  }

  @override
  void onClose() {
    _clock?.cancel();
    _poll?.cancel();
    super.onClose();
  }

  /// Ask the server for Safepay's payment page.
  Future<void> start() async {
    isStarting.value = true;
    error.value = null;
    try {
      // Afterwards Safepay sends the customer to our small "payment
      // finished" page. On phones it offers a button back into the app.
      final returnUrl = kIsWeb
          ? '${Uri.base.origin}/payment_complete.html'
          : SupabaseConfig.webAppUrl.isEmpty
              ? null
              : '${SupabaseConfig.webAppUrl}/payment_complete.html?app=1';
      final state = await _repository.startCardPayment(order.id, returnUrl: returnUrl);
      _apply(state);
      checkoutUrl.value = state.checkoutUrl;
      error.value = state.error;
    } catch (e) {
      error.value = e.toString().replaceFirst('Exception: ', '');
    } finally {
      isStarting.value = false;
    }
  }

  /// "Pay" button: open Safepay's page and start watching for the payment.
  Future<void> openPaymentPage() async {
    final url = checkoutUrl.value;
    if (url == null) return;
    final opened = await launchUrl(
      Uri.parse(url),
      mode: kIsWeb ? LaunchMode.platformDefault : LaunchMode.inAppBrowserView,
      webOnlyWindowName: '_blank',
    );
    if (!opened) {
      TLoaders.errorSnackBar(title: 'Could not open the payment page', message: 'Please try again.');
      return;
    }
    pageOpened.value = true;
    _poll ??= Timer.periodic(const Duration(seconds: 5), (_) => checkStatus());
  }

  /// Ask the server whether the order has been paid.
  Future<void> checkStatus({bool manual = false}) async {
    if (isChecking.value || _finished) return;
    isChecking.value = true;
    try {
      final state = await _repository.checkCardPayment(order.id);
      _apply(state);
      if (manual && state.paymentStatus == 'unpaid' && state.status == 'pending') {
        TLoaders.hideSnackBar();
        TLoaders.customToast(message: 'No payment received yet.', duration: const Duration(milliseconds: 1500));
      }
    } catch (e) {
      if (manual) {
        TLoaders.errorSnackBar(title: 'oh snap!', message: e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      isChecking.value = false;
    }
  }

  void _apply(CardPaymentState state) {
    paymentStatus.value = state.paymentStatus;
    orderStatus.value = state.status;
    if (state.expiresAt != null) expiresAt.value = state.expiresAt;

    order = order.copyWith(
      paymentStatus: state.paymentStatus,
      status: OrderStatus.values.firstWhere((s) => s.name == state.status, orElse: () => order.status),
    );
    OrderController.instance.replaceOrder(order);

    if (state.paymentStatus == 'paid') {
      _finish();
    } else if (state.status == 'cancelled') {
      _poll?.cancel();
      _poll = null;
    }
  }

  void _finish() {
    if (_finished) return;
    _finished = true;
    _clock?.cancel();
    _poll?.cancel();
    Get.offAll(() => SuccessScreen(
          title: 'Payment successful!',
          image: TImages.successfulPaymentIcon,
          subTitle: 'Order #${order.orderNumber} is paid ($amount). '
              'We will start preparing it right away.',
          onPressed: () => Get.offAll(() => const NavigationMenu()),
        ));
  }

  void _tick() {
    final at = expiresAt.value;
    secondsLeft.value = at == null ? 0 : max(0, at.difference(DateTime.now()).inSeconds);
    // Time is up: let the server cancel the order (or find a last-second payment).
    if (at != null && secondsLeft.value == 0 && !_checkedAfterExpiry &&
        paymentStatus.value == 'unpaid' && !isCancelled) {
      _checkedAfterExpiry = true;
      checkStatus();
      // A payment made at the last moment can still arrive: keep checking.
      _poll ??= Timer.periodic(const Duration(seconds: 5), (_) => checkStatus());
    }
  }
}
