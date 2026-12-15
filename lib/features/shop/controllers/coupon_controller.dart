import 'package:e_commerce/data/repositries/orders/order_repository.dart';
import 'package:e_commerce/features/personalization/controllers/address_controller.dart';
import 'package:e_commerce/features/shop/controllers/cart_controller.dart';
import 'package:e_commerce/features/shop/models/coupon_model.dart';
import 'package:e_commerce/utils/popups/loaders.dart';
import 'package:e_commerce/utils/validators/validation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Coupons: My Coupons list and the coupon applied at checkout.
/// The server (check_coupon / place_order) always decides the discount.
class CouponController extends GetxController {
  /// Created on first use and kept until logout.
  static CouponController get instance => Get.isRegistered<CouponController>()
      ? Get.find()
      : Get.put(CouponController(), permanent: true);

  final _repository = OrderRepository();

  final codeText = TextEditingController();
  final applied = Rxn<AppliedCoupon>();
  final isChecking = false.obs;

  final coupons = <CouponModel>[].obs;
  final isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    // The discount and shipping depend on the cart and the delivery address:
    // when either changes, ask the server again (a short pause first).
    debounce(CartController.instance.items, (_) => refreshApplied(), time: const Duration(milliseconds: 700));
    debounce(AddressController.instance.addresses, (_) => refreshApplied(), time: const Duration(milliseconds: 700));
  }

  double get discount => applied.value?.discount ?? 0;
  bool get freeShipping => applied.value?.freeShipping ?? false;

  Future<void> fetchCoupons() async {
    try {
      isLoading.value = true;
      coupons.assignAll(await _repository.getMyCoupons());
    } catch (e) {
      TLoaders.errorSnackBar(title: 'oh snap!', message: e.toString().replaceFirst('Exception: ', ''));
    } finally {
      isLoading.value = false;
    }
  }

  /// "Apply" at checkout.
  Future<void> apply([String? code]) async {
    final text = (code ?? codeText.text).trim().toUpperCase();
    if (code != null) codeText.text = text;
    if (isChecking.value) return;
    if (!TValidator.isCouponFormat(text)) {
      TLoaders.warningSnackBar(title: 'Invalid code', message: 'Coupon codes have 3-20 letters and numbers.');
      return;
    }
    await _check(text, quiet: false);
  }

  /// The cart or address changed: ask the server again for the right discount.
  Future<void> refreshApplied() async {
    final code = applied.value?.code;
    if (code != null) await _check(code, quiet: true);
  }

  Future<void> _check(String code, {required bool quiet}) async {
    try {
      isChecking.value = true;
      final result = await _repository.checkCoupon(code, AddressController.instance.selectedAddress?.id);
      if (result['ok'] == true) {
        applied.value = AppliedCoupon.fromJson(result);
        if (!quiet) {
          TLoaders.hideSnackBar();
          TLoaders.successSnackBar(title: 'Coupon applied', message: applied.value!.description);
        }
      } else {
        applied.value = null;
        TLoaders.hideSnackBar();
        TLoaders.warningSnackBar(
            title: quiet ? 'Coupon removed' : 'Coupon not applied',
            message: (result['error'] ?? 'This coupon cannot be used.').toString());
      }
    } catch (e) {
      if (!quiet) {
        TLoaders.errorSnackBar(title: 'oh snap!', message: e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      isChecking.value = false;
    }
  }

  void remove() {
    applied.value = null;
    codeText.clear();
  }

  @override
  void onClose() {
    codeText.dispose();
    super.onClose();
  }
}
