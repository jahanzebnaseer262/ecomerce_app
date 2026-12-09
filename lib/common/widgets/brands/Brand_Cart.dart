import 'package:e_commerce/features/shop/models/brand_model.dart';
import 'package:flutter/material.dart';

import '../../../utils/constants/colors.dart';
import '../../../utils/constants/enums.dart';
import '../../../utils/constants/size.dart';
import '../../custom_shapes/containers/circular_container.dart';
import '../../images/circular_image.dart';
import '../texts/t_brand_title_text_with_verified_icon.dart';

/// Brand card: logo, brand name with verified icon, and product count.
class ProductDetailsContainer extends StatelessWidget {
  const ProductDetailsContainer({
    super.key,
    required this.brand,
    this.onTap,
    this.showBorder = true,
  });

  final BrandModel brand;
  final void Function()? onTap;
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
              // Brands without a logo show their initials on their own colour.
              brand.logo.isNotEmpty
                  ? TCircularImage(
                      imageUrl: brand.logo,
                      isNetworkImage: true,
                      width: 40,
                      height: 40,
                      padding: TSizes.xs,
                      fit: BoxFit.contain,
                      backgroundColor: TColors.white,
                    )
                  : CircleAvatar(
                      radius: 20,
                      backgroundColor: _colorFor(brand.name),
                      child: Text(
                        _initials(brand.name),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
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
                      title: brand.name,
                      brandTextSize: TextSizes.large,
                    ),
                    // Shrinks slightly on narrow cards instead of cutting off
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '${brand.productsCount} ${brand.productsCount == 1 ? 'Product' : 'Products'}',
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

  // Dark enough for white text in light and dark mode.
  static const List<Color> _palette = [
    TColors.primary,
    Color(0xFF00796B), // teal
    Color(0xFF6A1B9A), // purple
    Color(0xFFC2185B), // pink
    Color(0xFFE65100), // orange
    Color(0xFF2E7D32), // green
    Color(0xFFC62828), // red
    Color(0xFF455A64), // blue grey
    Color(0xFF5D4037), // brown
    Color(0xFF00838F), // cyan
    Color(0xFF283593), // indigo
    Color(0xFFAD1457), // magenta
  ];

  /// Same brand name always gets the same colour, on every device.
  static Color _colorFor(String name) {
    var hash = 0;
    for (final unit in name.toLowerCase().codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return _palette[hash % _palette.length];
  }

  /// "Calvin Klein" -> "CK", "Dolce & Gabbana" -> "DG", "Rolex" -> "R".
  static String _initials(String name) {
    final words = name
        .split(RegExp(r'[\s\-]+'))
        .where((w) => w.isNotEmpty && RegExp(r'[A-Za-z0-9]').hasMatch(w[0]))
        .toList();
    if (words.isEmpty) return '?';
    final letters = words.take(2).map((w) => w[0].toUpperCase()).join();
    return letters;
  }
}
