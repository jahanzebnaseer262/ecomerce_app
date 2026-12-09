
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

  /// Store tabs, one page each (see TCategoryTab).
  static const List<String> categories = [
    'Sports',
    'Furniture',
    'Electronics',
    'Clothes',
    'Cosmetics',
  ];

  @override
  Widget build(BuildContext context) {
    final darkMode = THelperFunctions.isDarkMode(context);
    final featuredBrands = tDemoBrands.take(4).toList();

    return DefaultTabController(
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

                      TGridView(
                        mainAxisExtent: 80,
                        itemCount: featuredBrands.length,
                        itemBuilder: (context , index ) {
                          final brand = featuredBrands[index];
                          return ProductDetailsContainer(
                            brandName: brand.name,
                            brandLogo: brand.logo,
                            productCount: brand.products,
                            onTap: () => Get.to(() => BrandProduct(
                                brandName: brand.name,
                                brandLogo: brand.logo,
                                productCount: brand.products)),
                          );
                        },
                      ),
                    ],
                  ),
                ),

                bottom: TTabBar(
                    tabs: categories.map((name) => Tab(child: Text(name))).toList()),
              ),
            ];
          },
          body: TabBarView(
              children: categories
                  .map((name) => TCategoryTab(category: name))
                  .toList()),
        ),
      ),
    );
  }
}
