import 'package:e_commerce/common/widgets/appbar.dart';
import 'package:e_commerce/features/authentication/screens/bottom_navigation.dart';
import 'package:e_commerce/features/shop/controllers/cart_controller.dart';
import 'package:e_commerce/features/shop/controllers/product_controller.dart';
import 'package:e_commerce/utils/constants/image_strings.dart';
import 'package:e_commerce/utils/loaders/animation_loader.dart';
import 'package:flutter/material.dart';
import '../../../../utils/constants/size.dart';
import '../check_out/widgets/check_outs.dart';
import 'cart_items.dart';
import 'package:get/get.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cart = CartController.instance;
    return Scaffold(
      appBar: TAppBar(showBackArrow: true, title: Text('Cart', style: Theme.of(context).textTheme.headlineSmall),),
      body: Obx(() {
        if (cart.isLoading.value && cart.items.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        if (cart.items.isEmpty) {
          return TAnimationLoaderWidget(
            text: 'Your cart is empty.',
            animation: TImages.emptyAnimation,
            showAction: true,
            actionText: "Let's fill it",
            onActionPressed: () {
              // Back to the Home tab to browse products
              if (Get.isRegistered<NavigationController>()) {
                Get.find<NavigationController>().selectedIndex.value = 0;
              }
              Get.offAll(() => const NavigationMenu());
            },
          );
        }
        return RefreshIndicator(
          onRefresh: cart.fetchCart,
          child: const SingleChildScrollView(
            physics: AlwaysScrollableScrollPhysics(),
            child: Padding(
                padding: EdgeInsets.all(TSizes.defaultSpace),
            child: CartItems()
            ),
          ),
        );
      }),
      bottomNavigationBar: Obx(
        () => cart.items.isEmpty
            ? const SizedBox.shrink()
            : Padding(
                padding: const EdgeInsets.all(TSizes.defaultSpace),
                child: ElevatedButton(
                    onPressed: () => Get.to(() => const CheckOutScreen()),
                    child: Text('CheckOut \$${ProductController.formatPrice(cart.subtotal)}')),
              ),
      ),
    );
  }
}
