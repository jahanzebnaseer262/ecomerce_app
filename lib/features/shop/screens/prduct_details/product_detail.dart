import 'package:e_commerce/common/widgets/texts/section_heading.dart';
import 'package:e_commerce/features/shop/controllers/cart_controller.dart';
import 'package:e_commerce/features/shop/controllers/reservation_controller.dart';
import 'package:e_commerce/features/shop/screens/cart/cart.dart';
import 'package:e_commerce/features/shop/models/product_model.dart';
import 'package:e_commerce/features/shop/screens/prduct_details/widgets/product_add_to_cart.dart';
import 'package:e_commerce/features/shop/screens/prduct_details/widgets/product_attributes.dart';
import 'package:e_commerce/features/shop/screens/prduct_details/widgets/product_image_slider.dart';
import 'package:e_commerce/features/shop/screens/prduct_details/widgets/product_meta_dat.dart';
import 'package:e_commerce/features/shop/screens/prduct_details/widgets/product_reviews.dart';
import 'package:e_commerce/features/shop/screens/prduct_details/widgets/rattingshare.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:readmore/readmore.dart';

import '../../../../utils/constants/size.dart';
class ProductDetail extends StatefulWidget {
  const ProductDetail({super.key, required this.product});

  final ProductModel product;

  @override
  State<ProductDetail> createState() => _ProductDetailState();
}

class _ProductDetailState extends State<ProductDetail> {
  /// The size chosen with the chips (null until one is chosen).
  ProductVariationModel? variation;

  @override
  void initState() {
    super.initState();
    // Find out whether sold-out items are only held by another shopper.
    ReservationController.instance.refreshReservations(force: true);
  }

  /// Checkout button: put the item in the cart (if it is not there yet)
  /// and open the cart.
  Future<void> _checkout() async {
    final cart = CartController.instance;
    final product = widget.product;
    if (product.hasVariations && variation == null) {
      await cart.addToCart(product); // shows "Choose a size"
      return;
    }
    final alreadyInCart = cart.quantityInCart(product.id, variation?.id) > 0;
    if (alreadyInCart || await cart.addToCart(product, variation: variation)) {
      Get.to(() => const CartScreen());
    }
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    // Warranty, shipping and returns, when the product has them
    final extras = [
      if (product.warranty.isNotEmpty) (Iconsax.shield_tick, product.warranty),
      if (product.shipping.isNotEmpty) (Iconsax.truck_fast, product.shipping),
      if (product.returnPolicy.isNotEmpty) (Iconsax.rotate_left, product.returnPolicy),
    ];
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
         // mainAxisSize: MainAxisSize.min,
          children: [
            //Product slider
            TProductImageSlider(product: product),
            // Product Details
            Padding(
                padding: const EdgeInsets.only(
                  right: TSizes.defaultSpace,
                  bottom: TSizes.defaultSpace,
                  left: TSizes.defaultSpace
                ),
            child: SizedBox(
              width: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
              //Rating and share
                 TRattingShare(rating: product.rating, reviewsCount: product.reviewsCount),
                  //Price, title, stock and brand
                 ProductMetaData(product: product),
                  const SizedBox(height: TSizes.spaceBtwSections,),

                  //Attributes (sizes)
                  if (product.hasVariations) ...[
                    TProductAttributes(
                      product: product,
                      onChanged: (v) => setState(() => variation = v),
                    ),
                    const SizedBox(height: TSizes.spaceBtwSections,),
                  ],

                  //Checkout Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                        onPressed: _checkout,
                        child: const Text('CheckOut')),
                  ),
                  const   SizedBox(height: TSizes.spaceBtwSections,),
                  //Description
               const   TSectionHeading(text: 'Description', showActionButton: false,),
                  const   SizedBox(height: TSizes.spaceBtwItems,),
                  ReadMoreText(
                    product.description,
                    trimLines: 2,
                    trimMode: TrimMode.Line,
                    trimCollapsedText: ' Show more',
                    trimExpandedText: ' Less',
                    moreStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                    lessStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),

          ),
                  if (extras.isNotEmpty) ...[
                    const SizedBox(height: TSizes.spaceBtwItems,),
                    for (final e in extras)
                      Padding(
                        padding: const EdgeInsets.only(bottom: TSizes.xs),
                        child: Row(
                          children: [
                            Icon(e.$1, size: 18),
                            const SizedBox(width: TSizes.sm),
                            Expanded(child: Text(e.$2, style: Theme.of(context).textTheme.bodySmall)),
                          ],
                        ),
                      ),
                  ],
                const  Divider(),
               const   SizedBox(height: TSizes.spaceBtwItems,),
Row(
  mainAxisAlignment: MainAxisAlignment.spaceBetween,
  children: [
    TSectionHeading(text: 'Reviews (${product.reviewsCount})', showActionButton: false,),
    IconButton(onPressed: ()=>Get.to(()=> ProductReviews(product: product)), icon: const Icon(Iconsax.arrow_right_3, size: 18,))
  ],
),

               const   SizedBox(height: TSizes.spaceBtwSections,),
                  TBottomAddToCart(product: product, variation: variation)

                ],
              ),
            ),
            )
          ],
        ),
      ),
    );
  }
}
