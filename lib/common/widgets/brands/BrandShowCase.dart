import 'package:flutter/material.dart';

import '../../../utils/constants/colors.dart';
import '../../../utils/constants/size.dart';
import '../../../utils/helpers/helper_functions.dart';
import '../../custom_shapes/containers/circular_container.dart';
import 'Brand_Cart.dart';

/// A brand card with three of the brand's product pictures under it.
class TBrandShowCase extends StatelessWidget {
  const TBrandShowCase({
    super.key,
    required this.imagesUrl,
    required this.brandName,
    required this.brandLogo,
    this.productCount = 0,
    this.onTap,
  });

  final List<String> imagesUrl;
  final String brandName;
  final String brandLogo;
  final int productCount;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return TCircularContainer(
      showBorder: true,
      radius: 20,
      backGroundColor: Colors.transparent,
      margin:  const EdgeInsets.only(bottom: TSizes.spaceBtwItems),
      padding: const  EdgeInsets.all(TSizes.md),
      child: Column(
        children: [
          ProductDetailsContainer(
            brandName: brandName,
            brandLogo: brandLogo,
            productCount: productCount,
            showBorder: false,
            onTap: onTap,
          ),
          const SizedBox(height: TSizes.spaceBtwItems),

          //Brand top 3 product images
          Row(
              children: imagesUrl.map((images)=> brandTopProductImageWidget(images, context)).toList()
          )
        ],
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
        padding: const EdgeInsets.all(TSizes.md),
        child:  Image(
          image: AssetImage(image),
          fit: BoxFit.contain,),
      ));
}
