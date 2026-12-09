import 'package:e_commerce/common/product/cart/product_cart/product_card_vertical.dart';
import 'package:e_commerce/common/widgets/brands/Brand_Cart.dart';
import 'package:e_commerce/common/widgets/layouts/grid_layout.dart';
import 'package:e_commerce/common/widgets/texts/section_heading.dart';
import 'package:e_commerce/features/shop/screens/all_product/all_products.dart';
import 'package:e_commerce/features/shop/screens/brands/brand_product.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../common/widgets/brands/BrandShowCase.dart';
import '../../../utils/constants/image_strings.dart';
import '../../../utils/constants/size.dart';

/// Featured brands and their product pictures for each Store tab.
/// Temporary until products come from the database (Phase 3).
const Map<String, List<({String brand, List<String> images})>> _tabShowcases = {
  'Sports': [
    (brand: 'Adidas', images: [TImages.productImage28, TImages.productImage30, TImages.productImage31]),
    (brand: 'Nike', images: [TImages.productImage21, TImages.productImage23, TImages.productImage1]),
  ],
  'Furniture': [
    (brand: 'IKEA', images: [TImages.productImage32, TImages.productImage34, TImages.productImage33]),
    (brand: 'Herman Miller', images: [TImages.productImage39, TImages.productImage41, TImages.productImage40]),
  ],
  'Electronics': [
    (brand: 'Apple', images: [TImages.productImage52, TImages.productImage51, TImages.productImage71]),
    (brand: 'Acer', images: [TImages.productImage47, TImages.productImage48, TImages.productImage49]),
  ],
  'Clothes': [
    (brand: 'Zara', images: [TImages.productImage64, TImages.productImage63, TImages.productImage4]),
    (brand: 'Puma', images: [TImages.productImage24, TImages.productImage25, TImages.productImage26]),
  ],
  'Cosmetics': [],
};

class TCategoryTab extends StatelessWidget {
  const TCategoryTab({super.key, required this.category});

  /// The Store tab this content belongs to, e.g. 'Sports'.
  final String category;

  @override
  Widget build(BuildContext context) {
    final showcases = _tabShowcases[category] ?? [];
    return   ListView(
      padding: EdgeInsets.zero,
      children: [
        Padding(
        padding: const EdgeInsets.all(TSizes.defaultSpace),
        child: Column(
          children: [
            //Brands
            if (showcases.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: TSizes.spaceBtwSections),
                child: Text('$category products are coming soon.',
                    style: Theme.of(context).textTheme.bodyMedium),
              ),
            for (final showcase in showcases)
              Builder(builder: (context) {
                final brand = tDemoBrands.firstWhere((b) => b.name == showcase.brand);
                return TBrandShowCase(
                  brandName: brand.name,
                  brandLogo: brand.logo,
                  productCount: brand.products,
                  imagesUrl: showcase.images,
                  onTap: () => Get.to(() => BrandProduct(
                      brandName: brand.name,
                      brandLogo: brand.logo,
                      productCount: brand.products)),
                );
              }),
            const   SizedBox(height: TSizes.spaceBtwItems,),
            //Product
            TSectionHeading(text: 'You might Like',
              onPressed: () => Get.to(() => const AllProducts()),
            ),
         const   SizedBox(height: TSizes.spaceBtwItems,),
            TGridView(itemCount: 4, itemBuilder: (_,index){
              return const TProductCartVertical();
            }),
            const   SizedBox(height: TSizes.spaceBtwSections,),
          ],
        ),
      ),
    ]
    );
  }
}
