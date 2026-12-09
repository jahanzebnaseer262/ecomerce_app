import 'package:e_commerce/features/shop/models/brand_model.dart';
import 'package:flutter/material.dart';

import '../../../utils/constants/colors.dart';
import '../../../utils/constants/size.dart';
import '../../../utils/helpers/helper_functions.dart';
import '../../custom_shapes/containers/circular_container.dart';
import '../../images/round_image.dart';
import 'Brand_Cart.dart';

/// A brand card with up to three of the brand's product pictures under it.
class TBrandShowCase extends StatelessWidget {
  const TBrandShowCase({
    super.key,
    required this.brand,
    required this.imagesUrl,
    this.onTap,
  });

  final BrandModel brand;
  final List<String> imagesUrl;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: TCircularContainer(
        showBorder: true,
        radius: 20,
        backGroundColor: Colors.transparent,
        margin:  const EdgeInsets.only(bottom: TSizes.spaceBtwItems),
        padding: const  EdgeInsets.all(TSizes.md),
        child: Column(
          children: [
            ProductDetailsContainer(brand: brand, showBorder: false),
            const SizedBox(height: TSizes.spaceBtwItems),

            //Brand top 3 product images
            Row(
                children: imagesUrl.take(3).map((images)=> brandTopProductImageWidget(images, context)).toList()
            )
          ],
        ),
      ),
    );
  }
}
Widget brandTopProductImageWidget(String image, context){
  return Expanded(
      child: TCircularContainer(
        height: 100,
        radius: 16,
        backGroundColor: THelperFunctions.isDarkMode(context) ?TColors.darkGrey :TColors.light,
        margin: const EdgeInsets.only(right: TSizes.sm),
        padding: const EdgeInsets.all(TSizes.sm),
        child: TRoundedImage(
          imageUrl: image,
          isNetworkImage: true,
          backgroundColor: Colors.transparent,
          fit: BoxFit.contain,
        ),
      ));
}
