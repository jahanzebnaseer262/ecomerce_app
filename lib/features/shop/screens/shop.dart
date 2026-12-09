
import 'package:e_commerce/features/shop/controllers/brand_controller.dart';
import 'package:e_commerce/features/shop/controllers/category_controller.dart';
import 'package:e_commerce/preferred_size_widgets/tabbar.dart';
import 'package:flutter/material.dart';


import '../../../common/custom_shapes/containers/search_container.dart';
import '../../../common/widgets/appbar.dart';
import '../../../common/widgets/brands/Brand_Cart.dart';
import '../../../common/widgets/layouts/grid_layout.dart';
import '../../../common/widgets/menu_icon/cart_menu_icon.dart';
import '../../../common/widgets/texts/section_heading.dart';
import '../../../utils/constants/colors.dart';
import '../../../utils/constants/size.dart';
import '../../../utils/helpers/helper_functions.dart';
import '../widgets/categorytab.dart';
import 'brands/all_brands.dart';
import 'brands/brand_product.dart';
import 'cart/cart.dart';
import 'package:get/get.dart';

class ShopScreen extends StatelessWidget {
  const ShopScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final darkMode = THelperFunctions.isDarkMode(context);
    final categoryController = Get.put(CategoryController());
    final brandController = Get.put(BrandController());

    // Tabs = the main categories from the database
    return Obx(() {
      final categories = categoryController.featuredCategories.toList();
      if (categoryController.isLoading.value && categories.isEmpty) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      return DefaultTabController(
      key: ValueKey(categories.length),
      length: categories.length,
      child: Scaffold(
        appBar: TAppBar(
          showBackArrow: false,
          title: Text('Store', style: Theme.of(context).textTheme.headlineMedium),
          actions: [
            TCartCounterIcon(
              onPressed: () => Get.to(() => const CartScreen()),
              iconColor: darkMode ? TColors.white : TColors.black,
            ),
          ],
        ),
        body: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) {

            return [
              SliverAppBar(

                automaticallyImplyLeading: false,
                pinned: true,
                floating: true,
                backgroundColor: darkMode ? Colors.black : Colors.white,
                // Search + "Featured Brands" heading + 2 rows of brand cards
                expandedHeight: 440,
                flexibleSpace: Padding(
                  padding: const EdgeInsets.all(TSizes.defaultSpace),
                  child: ListView(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      const SizedBox(height: TSizes.spaceBtwItems),
                      const TSearchContainer(
                        text: 'Search in Store',
                        showBorder: true,
                        showBackground: false,
                        padding: EdgeInsets.zero,
                      ),
                      const SizedBox(height: TSizes.spaceBtwSections),
                      TSectionHeading(
                        text: "Featured Brands",
                        onPressed: ()=>Get.to(()=>const AllBrands()),
                      ),
                      const SizedBox(height: TSizes.spaceBtwItems / 1.5),

                      Obx(() {
                        if (brandController.isLoading.value) {
                          return const Center(child: CircularProgressIndicator());
                        }
                        final featuredBrands = brandController.featuredBrands;
                        return TGridView(
                          mainAxisExtent: 80,
                          itemCount: featuredBrands.length,
                          itemBuilder: (context , index ) {
                            final brand = featuredBrands[index];
                            return ProductDetailsContainer(
                              brand: brand,
                              onTap: () => Get.to(() => BrandProduct(brand: brand)),
                            );
                          },
                        );
                      }),
                    ],
                  ),
                ),

                bottom: TTabBar(
                    tabs: categories.map((c) => Tab(child: Text(c.name))).toList()),
              ),
            ];
          },
          body: TabBarView(
              children: categories
                  .map((c) => TCategoryTab(category: c))
                  .toList()),
        ),
      ),
    );
    });
  }
}
