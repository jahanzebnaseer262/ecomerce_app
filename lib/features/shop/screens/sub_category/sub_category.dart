import 'package:e_commerce/common/images/round_image.dart';
import 'package:e_commerce/common/widgets/appbar.dart';
import 'package:e_commerce/common/widgets/texts/section_heading.dart';
import 'package:e_commerce/features/shop/controllers/category_controller.dart';
import 'package:e_commerce/features/shop/models/category_model.dart';
import 'package:e_commerce/features/shop/models/product_model.dart';
import 'package:e_commerce/features/shop/screens/all_product/all_products.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../common/product/cart/product_cart/product_card_horizontal.dart';
import '../../../../utils/constants/image_strings.dart';
import '../../../../utils/constants/size.dart';
class SubCategoriesScreen extends StatelessWidget {
  const SubCategoriesScreen({super.key, required this.category});

  final CategoryModel category;

  @override
  Widget build(BuildContext context) {
    final controller = CategoryController.instance;
    final subCategories = controller.getSubCategories(category.id);
    // Sections: each sub-category, or the category itself when it has none
    final sections = subCategories.isEmpty ? [category] : subCategories;
    final future = controller.getCategoryProducts(category.id);

    return  Scaffold(
      appBar: TAppBar(title: Text(category.name),
      showBackArrow: true,
      ),
      body: SingleChildScrollView(
        child: Padding(
            padding: const EdgeInsets.all(TSizes.defaultSpace),
        child: Column(
          children: [
            //Banner
            const TRoundedImage(
                width:double.infinity,
                imageUrl: TImages.banner2,
            applyRadius: true,
            ),
            const SizedBox(height: TSizes.spaceBtwSections,),

            //SubCategories with their products
            TProductsFutureBuilder(
              future: future,
              builder: (products) {
                final visible = sections
                    .map((s) => (section: s, items: products.where((p) => p.categoryId == s.id).toList()))
                    .where((s) => s.items.isNotEmpty)
                    .toList();
                if (visible.isEmpty) {
                  return Text('Products are coming soon.',
                      style: Theme.of(context).textTheme.bodyMedium);
                }
                return Column(
                  children: [
                    for (final s in visible) ...[
                      TSectionHeading(
                        text: s.section.name,
                        onPressed: () => Get.to(() => AllProducts(
                            title: s.section.name,
                            futureProducts: Future<List<ProductModel>>.value(s.items))),
                      ),
                      const SizedBox(height: TSizes.spaceBtwSections / 2,),
                      SizedBox(
                        height: 120,
                        child: ListView.separated(
                            itemCount: s.items.length > 6 ? 6 : s.items.length,
                            scrollDirection: Axis.horizontal,
                            separatorBuilder: (context, index) => const SizedBox(width: TSizes.spaceBtwItems,),
                            itemBuilder: (context, index) => ProductCardHorizontal(product: s.items[index])),
                      ),
                      const SizedBox(height: TSizes.spaceBtwSections,),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
        ),
      ),
    );
  }
}
