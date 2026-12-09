import 'package:e_commerce/common/widgets/appbar.dart';
import 'package:e_commerce/common/widgets/brands/Brand_Cart.dart';
import 'package:e_commerce/utils/constants/image_strings.dart';
import 'package:flutter/material.dart';

import '../../../../common/widgets/sort/sort.dart';
import '../../../../utils/constants/size.dart';
class BrandProduct extends StatelessWidget {
  const BrandProduct({
    super.key,
    this.brandName = 'Nike',
    this.brandLogo = TImages.nikeLogo,
    this.productCount = 0,
  });

  final String brandName;
  final String brandLogo;
  final int productCount;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TAppBar(title: Text(brandName), showBackArrow: true,),
      body: SingleChildScrollView(
        child: Padding(
            padding: const EdgeInsets.all(TSizes.defaultSpace),
        child: Column(
          children: [
            //Brand Cart
             ProductDetailsContainer(
               brandName: brandName,
               brandLogo: brandLogo,
               productCount: productCount,
             ),
             const SizedBox(height: TSizes.spaceBtwSections,),
            const TSortableProducts()
          ],
        ),
        ),
      ),
    );
  }
}
