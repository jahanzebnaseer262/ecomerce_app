import 'package:e_commerce/common/icons/t_circular_icon.dart';
import 'package:e_commerce/features/shop/controllers/cart_controller.dart';
import 'package:e_commerce/features/shop/controllers/wishlist_controller.dart';
import 'package:e_commerce/features/shop/models/product_model.dart';
import 'package:e_commerce/features/shop/screens/prduct_details/product_detail.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';

import '../../../utils/constants/colors.dart';
import '../../../utils/constants/size.dart';

/// Heart on a product card: red when saved in the wishlist.
class TProductFavouriteButton extends StatelessWidget {
  const TProductFavouriteButton({super.key, required this.product});

  final ProductModel product;

  @override
  Widget build(BuildContext context) {
    final wishlist = WishlistController.instance;
    return Obx(() {
      final saved = wishlist.isSaved(product.id);
      return TFavouriteIcon(
        icon: saved ? Iconsax.heart5 : Iconsax.heart,
        color: saved ? Colors.red : null,
        onPressed: () => wishlist.toggle(product),
      );
    });
  }
}

/// Dark "+" corner of a product card. Adds one item to the cart, or opens
/// the product when a size has to be chosen first. Shows how many are
/// already in the cart.
class TProductAddToCartButton extends StatelessWidget {
  const TProductAddToCartButton({super.key, required this.product});

  final ProductModel product;

  @override
  Widget build(BuildContext context) {
    final cart = CartController.instance;
    return GestureDetector(
      onTap: () => product.hasVariations
          ? Get.to(() => ProductDetail(product: product))
          : cart.addToCart(product),
      child: Container(
        decoration: const BoxDecoration(
          color: TColors.dark,
          borderRadius: BorderRadius.only(
              topLeft: Radius.circular(TSizes.borderRadiusMd),
              bottomRight: Radius.circular(TSizes.productItemWidth)),
        ),
        child: SizedBox(
          width: TSizes.iconLg * 1.2,
          height: TSizes.iconLg * 1.2,
          child: Center(
            child: Obx(() {
              final inCart = product.hasVariations
                  ? cart.items.where((i) => i.product.id == product.id).fold(0, (s, i) => s + i.quantity)
                  : cart.quantityInCart(product.id);
              return inCart > 0
                  ? Text('$inCart',
                      style: Theme.of(context).textTheme.bodyLarge!.apply(color: TColors.white))
                  : const Icon(Iconsax.add, color: Colors.white);
            }),
          ),
        ),
      ),
    );
  }
}
