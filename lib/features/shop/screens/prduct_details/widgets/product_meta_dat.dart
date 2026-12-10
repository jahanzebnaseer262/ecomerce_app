import 'package:get/get.dart';
import 'package:e_commerce/features/shop/controllers/reservation_controller.dart';
import 'package:e_commerce/common/images/circular_image.dart';
import 'package:e_commerce/common/widgets/texts/product_price.dart';
import 'package:e_commerce/common/widgets/texts/product_title_texts.dart';
import 'package:e_commerce/common/widgets/texts/t_brand_title_text_with_verified_icon.dart';
import 'package:e_commerce/features/shop/controllers/product_controller.dart';
import 'package:e_commerce/features/shop/models/product_model.dart';
import 'package:e_commerce/utils/helpers/helper_functions.dart';
import 'package:flutter/material.dart';

import '../../../../../common/custom_shapes/containers/circular_container.dart';
import '../../../../../utils/constants/colors.dart';
import '../../../../../utils/constants/enums.dart';
import '../../../../../utils/constants/size.dart';

/// Price, sale badge, title, stock status and brand of a product.
class ProductMetaData extends StatelessWidget {
  const ProductMetaData({super.key, required this.product});

  final ProductModel product;

  @override
  Widget build(BuildContext context) {
    final darkMode= THelperFunctions.isDarkMode(context);
    final brand = product.brand;
    return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
      //Price and sale price
          Row(
           children: [
             //Sale tag
             if (product.isOnSale) ...[
             TCircularContainer(
                 radius: TSizes.sm,
                 backGroundColor: TColors.secondary.withOpacity(0.8),
                 padding: const EdgeInsets.symmetric(horizontal: TSizes.sm, vertical: TSizes.xs),
                 child: Text(
                   "${product.discountPercent}%",
                   style:  Theme.of(context).textTheme.labelLarge!.apply(color: TColors.black ),
                 )

             ),
                 const    SizedBox(width: TSizes.spaceBtwItems,),
             //Price
             Text('\$${ProductController.formatPrice(product.price)}', style: Theme.of(context).textTheme.titleSmall!.apply(
               decoration: TextDecoration.lineThrough
             ),),
          const   SizedBox(width: TSizes.spaceBtwItems,),
             ],
             TProductPriceText(price: ProductController.formatPrice(product.finalPrice),isLarge: true,),
           ],
          ),
          const   SizedBox(height: TSizes.spaceBtwItems/1.5,),
          //Title
          ProductTitle(title: product.title),
          const   SizedBox(height: TSizes.spaceBtwItems/1.5,),

          //Stock Status
          Row(
            children: [
              const ProductTitle(title: 'Status'),
              const   SizedBox(width: TSizes.spaceBtwItems/1.5,),
              Expanded(
                child: Obx(() {
                  // Out of stock only because another shopper is paying for the last ones?
                  final heldUntil = ReservationController.instance.availableAt(product.id);
                  if (product.inStock) {
                    return Text('In Stock (${product.stock})', style: Theme.of(context).textTheme.titleMedium);
                  }
                  if (heldUntil != null) {
                    return Text.rich(TextSpan(children: [
                      TextSpan(text: 'Reserved', style: Theme.of(context).textTheme.titleMedium!.apply(color: Colors.orange)),
                      TextSpan(text: '  may be available again in ${ReservationController.minutesUntil(heldUntil)}',
                          style: Theme.of(context).textTheme.bodySmall),
                    ]));
                  }
                  return Text('Out of Stock',
                      style: Theme.of(context).textTheme.titleMedium!.apply(color: Colors.red));
                }),
              ),
            ],
          ),
          const   SizedBox(height: TSizes.spaceBtwItems/1.5,),

          //Brand
          if (brand != null)
          Row(
            children: [
              if (brand.logo.isNotEmpty) ...[
                TCircularImage(
                  imageUrl: brand.logo,
                  isNetworkImage: true,
                  height: 32,
                  width: 32,
                  padding: TSizes.xs,
                  fit: BoxFit.contain,
                  backgroundColor: darkMode ? TColors.white : TColors.light,
                ),
                const SizedBox(width: TSizes.spaceBtwItems / 1.5),
              ],
              Flexible(
                child:  BrandTitleWithVerifiedIcon(
                  title: brand.name,
                  brandTextSize: TextSizes.medium,
                ),
              ),
            ],
          ),
        ],
    );
  }
}
