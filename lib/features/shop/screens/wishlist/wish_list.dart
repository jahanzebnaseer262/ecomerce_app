import 'package:e_commerce/features/authentication/screens/bottom_navigation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';

import '../../../../utils/constants/size.dart';
class WishList extends StatelessWidget {
  const WishList({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('WishList',style: Theme.of(context).textTheme.headlineMedium,),
      actions: [
        // Switch to the Home tab instead of opening a second Home screen
        IconButton(onPressed: ()=> Get.find<NavigationController>().selectedIndex.value = 0, icon: const Icon(Iconsax.add))
      ],
      ),
      body: SingleChildScrollView(
        child: Padding(
            padding: const EdgeInsets.all(TSizes.defaultSpace),
        // Saving favourites comes with the shopping features (Phase 4)
        child: Column(
          children: [
            const SizedBox(height: TSizes.spaceBtwSections * 2),
            const Icon(Iconsax.heart, size: 64, color: Colors.red),
            const SizedBox(height: TSizes.spaceBtwItems),
            Text('Your wishlist is empty', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: TSizes.spaceBtwItems / 2),
            Text('Tap + to browse products.', style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),

        ),
      ),
    );
  }
}
