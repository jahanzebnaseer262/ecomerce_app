import 'package:e_commerce/features/shop/controllers/cart_controller.dart';
import 'package:e_commerce/features/shop/models/product_model.dart';
import 'package:e_commerce/utils/constants/colors.dart';
import 'package:e_commerce/utils/helpers/helper_functions.dart';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';

import '../../../../../utils/constants/size.dart';

/// Quantity (- 1 +) and "Add to Cart" for the product page.
class TBottomAddToCart extends StatefulWidget {
  const TBottomAddToCart({super.key, required this.product, this.variation});

  final ProductModel product;

  /// The chosen size, for products that have sizes.
  final ProductVariationModel? variation;

  @override
  State<TBottomAddToCart> createState() => _TBottomAddToCartState();
}

class _TBottomAddToCartState extends State<TBottomAddToCart> {
  int quantity = 1;
  bool adding = false;

  Future<void> _addToCart() async {
    if (adding) return;
    setState(() => adding = true);
    final added = await CartController.instance
        .addToCart(widget.product, variation: widget.variation, quantity: quantity);
    if (mounted) {
      setState(() {
        adding = false;
        if (added) quantity = 1;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final darkMode= THelperFunctions.isDarkMode(context);
    final iconColor = darkMode ? TColors.white : TColors.black;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: TSizes.defaultSpace, vertical: TSizes.defaultSpace/2),
          decoration: BoxDecoration(
        color: darkMode? TColors.darkerGrey :TColors.light,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(TSizes.cardRadiusLg),
              topRight: Radius.circular(TSizes.cardRadiusLg),
            )
    ),
   child:   Row(
     mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
Row(
  children: [
    IconButton(
      onPressed: quantity > 1 ? () => setState(() => quantity--) : null,
      icon: Icon(Iconsax.minus, color: iconColor),
    ),
    Text('$quantity',style: Theme.of(context).textTheme.titleSmall,),
    IconButton(
      onPressed: quantity < CartController.maxPerItem ? () => setState(() => quantity++) : null,
      icon: Icon(Iconsax.add, color: iconColor),
    ),
  ],
),
          ElevatedButton(
              onPressed: adding ? null : _addToCart,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.all(TSizes.md),
backgroundColor: TColors.black,
                side: const BorderSide(color: TColors.black)
              ),
              child: const Text('Add to Cart'))
        ],
      )
    );
  }
}
