import 'package:e_commerce/common/product/cart/product_cart/product_card_vertical.dart';
import 'package:e_commerce/common/widgets/layouts/grid_layout.dart';
import 'package:e_commerce/features/authentication/screens/bottom_navigation.dart';
import 'package:e_commerce/features/shop/controllers/wishlist_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';

import '../../../../utils/constants/size.dart';
class WishList extends StatelessWidget {
  const WishList({super.key});

  @override
  Widget build(BuildContext context) {
    final wishlist = WishlistController.instance;
    return Scaffold(
      appBar: AppBar(
        title: Text('WishList',style: Theme.of(context).textTheme.headlineMedium,),
      actions: [
        // Switch to the Home tab instead of opening a second Home screen
        IconButton(onPressed: ()=> Get.find<NavigationController>().selectedIndex.value = 0, icon: const Icon(Iconsax.add))
      ],
      ),
      body: RefreshIndicator(
        onRefresh: wishlist.fetchWishlist,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Padding(
              padding: const EdgeInsets.all(TSizes.defaultSpace),
          child: Obx(() {
            if (wishlist.isLoading.value && wishlist.products.isEmpty) {
              return const Padding(
                padding: EdgeInsets.only(top: TSizes.spaceBtwSections * 2),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (wishlist.products.isEmpty) {
              return Center(
                child: Column(
                  children: [
                    const SizedBox(height: TSizes.spaceBtwSections * 2),
                    const Icon(Iconsax.heart, size: 64, color: Colors.red),
                    const SizedBox(height: TSizes.spaceBtwItems),
                    Text('Your wishlist is empty', style: Theme.of(context).textTheme.headlineSmall),
                    const SizedBox(height: TSizes.spaceBtwItems / 2),
                    Text('Tap the heart on a product to save it here.',
                        style: Theme.of(context).textTheme.bodyMedium, textAlign: TextAlign.center),
                  ],
                ),
              );
            }
            return TGridView(
              itemCount: wishlist.products.length,
              itemBuilder: (_, index) => TProductCartVertical(product: wishlist.products[index]),
            );
          }),
          ),
        ),
      ),
    );
  }
}
