import 'package:e_commerce/common/product/cart/product_cart/product_card_vertical.dart';
import 'package:e_commerce/common/widgets/layouts/grid_layout.dart';
import 'package:e_commerce/common/widgets/texts/section_heading.dart';
import 'package:e_commerce/features/shop/controllers/category_controller.dart';
import 'package:e_commerce/features/shop/models/brand_model.dart';
import 'package:e_commerce/features/shop/models/category_model.dart';
import 'package:e_commerce/features/shop/models/product_model.dart';
import 'package:e_commerce/features/shop/screens/all_product/all_products.dart';
import 'package:e_commerce/features/shop/screens/brands/brand_product.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../common/widgets/brands/BrandShowCase.dart';
import '../../../utils/constants/size.dart';

/// One Store tab: the category's top brands and some of its products.
class TCategoryTab extends StatefulWidget {
  const TCategoryTab({super.key, required this.category});

  final CategoryModel category;

  @override
  State<TCategoryTab> createState() => _TCategoryTabState();
}

class _TCategoryTabState extends State<TCategoryTab>
    with AutomaticKeepAliveClientMixin {
  late final Future<List<ProductModel>> future =
      CategoryController.instance.getCategoryProducts(widget.category.id);

  // Keep the loaded tab when switching between tabs
  @override
  bool get wantKeepAlive => true;

  /// The two brands with the most products in this category.
  List<({BrandModel brand, List<ProductModel> products})> topBrands(List<ProductModel> products) {
    final byBrand = <String, List<ProductModel>>{};
    for (final p in products) {
      if (p.brand == null || p.brand!.id.isEmpty) continue;
      byBrand.putIfAbsent(p.brand!.id, () => []).add(p);
    }
    final groups = byBrand.values.toList()..sort((a, b) => b.length.compareTo(a.length));
    return groups.take(2).map((items) {
      final b = items.first.brand!;
      return (
        brand: BrandModel(id: b.id, name: b.name, logo: b.logo, isFeatured: b.isFeatured, productsCount: items.length),
        products: items,
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return   ListView(
      padding: EdgeInsets.zero,
      children: [
        Padding(
        padding: const EdgeInsets.all(TSizes.defaultSpace),
        child: TProductsFutureBuilder(
          future: future,
          builder: (products) {
            if (products.isEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: TSizes.spaceBtwSections),
                child: Text('${widget.category.name} products are coming soon.',
                    style: Theme.of(context).textTheme.bodyMedium),
              );
            }
            return Column(
              children: [
                //Brands
                for (final b in topBrands(products))
                  TBrandShowCase(
                    brand: b.brand,
                    imagesUrl: b.products.map((p) => p.thumbnail).toList(),
                    onTap: () => Get.to(() => BrandProduct(brand: b.brand)),
                  ),
                const   SizedBox(height: TSizes.spaceBtwItems,),
                //Product
                TSectionHeading(text: 'You might Like',
                  onPressed: () => Get.to(() => AllProducts(
                      title: widget.category.name,
                      futureProducts: Future<List<ProductModel>>.value(products))),
                ),
             const   SizedBox(height: TSizes.spaceBtwItems,),
                TGridView(itemCount: products.length > 4 ? 4 : products.length, itemBuilder: (_,index){
                  return TProductCartVertical(product: products[index]);
                }),
                const   SizedBox(height: TSizes.spaceBtwSections,),
              ],
            );
          },
        ),
      ),
    ]
    );
  }
}
