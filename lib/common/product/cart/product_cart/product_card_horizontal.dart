import 'package:e_commerce/common/custom_shapes/containers/circular_container.dart';
import 'package:e_commerce/common/images/round_image.dart';
import 'package:e_commerce/common/widgets/texts/product_price.dart';
import 'package:e_commerce/common/widgets/texts/product_title_texts.dart';
import 'package:e_commerce/common/widgets/texts/t_brand_title_text_with_verified_icon.dart';
import 'package:e_commerce/features/shop/controllers/product_controller.dart';
import 'package:e_commerce/features/shop/models/product_model.dart';
import 'package:e_commerce/features/shop/screens/prduct_details/product_detail.dart';
import 'package:e_commerce/utils/helpers/helper_functions.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';

import '../../../../utils/constants/colors.dart';
import '../../../../utils/constants/size.dart';
import '../../../icons/t_circular_icon.dart';
import '../../../styles/shadows.dart';

class ProductCardHorizontal extends StatelessWidget {
  const ProductCardHorizontal({super.key, required this.product});

  final ProductModel product;

  @override
  Widget build(BuildContext context) {
    final darkMode = THelperFunctions.isDarkMode(context);
    return GestureDetector(
      onTap: () => Get.to(() => ProductDetail(product: product)),
      child: Container(
        width: 310,
        padding: const EdgeInsets.all(1),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(TSizes.productImageRadius),
            color: darkMode ? TColors.darkGrey : TColors.lightContainer,
            boxShadow: [TShadowStyles.verticalProductShadow]),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
//ThumbNail
            TCircularContainer(
              height: 120,
              width: 120,
              radius: TSizes.productImageRadius,
              backGroundColor: darkMode ? TColors.dark : TColors.light,
              padding: const EdgeInsets.all(TSizes.sm),
              child: Stack(
                children: [
                  //ThumbNail image
                  SizedBox(
                      height: 120,
                      width: 120,
                      child: TRoundedImage(
                        imageUrl: product.thumbnail,
                        isNetworkImage: true,
                        backgroundColor: Colors.transparent,
                        applyRadius: true,
                      )),
                  if (product.isOnSale)
                  Positioned(
                    top: 10,
                    child: TCircularContainer(
                        radius: TSizes.sm,
                        backGroundColor: TColors.secondary.withOpacity(0.8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: TSizes.sm, vertical: TSizes.xs),
                        child: Text(
                          "${product.discountPercent}%",
                          style: Theme.of(context)
                              .textTheme
                              .labelLarge!
                              .apply(color: TColors.black),
                        )),
                  ),
                  const Positioned(
                    top: 0,
                    right: 0,
                    child: TFavouriteIcon(
                      icon: Iconsax.heart5,
                      color: Colors.red,
                    ),
                  )
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: TSizes.sm, left: TSizes.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ProductTitle(
                      title: product.title,
                      smallSize: true,
                    ),
                    const SizedBox(
                      height: TSizes.spaceBtwItems / 2,
                    ),
                    if (product.brand != null)
                      BrandTitleWithVerifiedIcon(title: product.brand!.name),
                    const Spacer(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                            child: TProductPriceText(
                                price: ProductController.formatPrice(product.finalPrice))),

                        ///Add to cart
                        Container(
                          decoration: const BoxDecoration(
                            color: TColors.dark,
                            borderRadius: BorderRadius.only(
                                topLeft: Radius.circular(TSizes.borderRadiusMd),
                                bottomRight:
                                    Radius.circular(TSizes.productItemWidth)),
                          ),
                          child: const SizedBox(
                              width: TSizes.iconLg * 1.2,
                              height: TSizes.iconLg * 1.2,
                              child: Center(
                                  child: Icon(
                                Iconsax.add,
                                color: Colors.white,
                              ))),
                        )
                      ],
                    )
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
