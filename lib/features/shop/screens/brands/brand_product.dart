import 'package:e_commerce/common/widgets/appbar.dart';
import 'package:e_commerce/common/widgets/brands/Brand_Cart.dart';
import 'package:e_commerce/features/shop/controllers/brand_controller.dart';
import 'package:e_commerce/features/shop/models/brand_model.dart';
import 'package:e_commerce/features/shop/screens/all_product/all_products.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../common/widgets/sort/sort.dart';
import '../../../../utils/constants/size.dart';
class BrandProduct extends StatelessWidget {
  const BrandProduct({super.key, required this.brand});

  final BrandModel brand;

  @override
  Widget build(BuildContext context) {
    final future = Get.put(BrandController()).getBrandProducts(brand.id);
    return Scaffold(
      appBar: TAppBar(title: Text(brand.name), showBackArrow: true,),
      body: SingleChildScrollView(
        child: Padding(
            padding: const EdgeInsets.all(TSizes.defaultSpace),
        child: Column(
          children: [
            //Brand Cart
             ProductDetailsContainer(brand: brand),
             const SizedBox(height: TSizes.spaceBtwSections,),
            TProductsFutureBuilder(
              future: future,
              builder: (products) => TSortableProducts(products: products),
            ),
          ],
        ),
        ),
      ),
    );
  }
}
