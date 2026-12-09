import 'package:flutter/material.dart';

import '../../../utils/constants/colors.dart';
import '../../../utils/constants/enums.dart';
import '../../../utils/constants/image_strings.dart';
import '../../../utils/constants/size.dart';
import '../../custom_shapes/containers/circular_container.dart';
import '../../images/circular_image.dart';
import '../texts/t_brand_title_text_with_verified_icon.dart';

/// Brands shown in the Store until brands come from the database (Phase 3).
const List<({String name, String logo, int products})> tDemoBrands = [
  (name: 'Nike', logo: TImages.nikeLogo, products: 265),
  (name: 'Adidas', logo: TImages.adidasLogo, products: 95),
  (name: 'Apple', logo: TImages.appleLogo, products: 36),
  (name: 'Zara', logo: TImages.zaraLogo, products: 120),
  (name: 'Puma', logo: TImages.pumaLogo, products: 74),
  (name: 'Jordan', logo: TImages.jordanLogo, products: 42),
  (name: 'IKEA', logo: TImages.ikeaLogo, products: 58),
  (name: 'Acer', logo: TImages.acerlogo, products: 24),
  (name: 'Herman Miller', logo: TImages.hermanMillerLogo, products: 18),
  (name: 'Kenwood', logo: TImages.kenwoodLogo, products: 31),
];

/// Brand card: logo, brand name with verified icon, and product count.
class ProductDetailsContainer extends StatelessWidget {
  const ProductDetailsContainer({
    super.key,
    this.onTap,
    this.brandName = 'Nike',
    this.brandLogo = TImages.nikeLogo,
    this.productCount = 0,
    this.showBorder = true,
  });

  final void Function()? onTap;
  final String brandName;
  final String brandLogo;
  final int productCount;
  final bool showBorder;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: TCircularContainer(
        padding: const EdgeInsets.all(TSizes.sm),
        showBorder: showBorder,
        backGroundColor: Colors.transparent,
        radius: 20,
        child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Logos are in their own colours, so they sit on a white
              // circle to stay visible in both light and dark mode.
              TCircularImage(
                imageUrl: brandLogo,
                width: 40,
                height: 40,
                padding: TSizes.xs,
                fit: BoxFit.contain,
                backgroundColor: TColors.white,
              ),
              const SizedBox(
                  width: TSizes.spaceBtwItems / 2),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    BrandTitleWithVerifiedIcon(
                      title: brandName,
                      brandTextSize: TextSizes.large,
                    ),
                    // Shrinks slightly on narrow cards instead of cutting off
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '$productCount Products',
                        maxLines: 1,
                        style: Theme.of(context)
                            .textTheme
                            .labelMedium,
                      ),
                    ),
                  ],
                ),
              )
            ]
        ),
      ),
    );
  }
}
