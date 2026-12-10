
import 'package:e_commerce/common/widgets/appbar.dart';
import 'package:e_commerce/features/personalization/controllers/address_controller.dart';
import 'package:e_commerce/features/personalization/screens/address/widgets/single_adress.dart';
import 'package:e_commerce/features/shop/models/address_model.dart';
import 'package:e_commerce/utils/constants/colors.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';

import '../../../../../utils/constants/size.dart';
import 'add_new_address.dart';
class UserAddressScreen extends StatelessWidget {
  const UserAddressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AddressController.instance;
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        backgroundColor: TColors.primary,
          onPressed: ()=>Get.to(()=> const AddNewAddress()),
      child: const Icon(Iconsax.add, color: TColors.white,),

      ),
      appBar: TAppBar(
        showBackArrow: true,
        title: Text('Address', style: Theme.of(context).textTheme.headlineMedium,),
      ),
      body: RefreshIndicator(
        onRefresh: controller.fetchAddresses,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.all(TSizes.defaultSpace),
            child: Obx(() {
              if (controller.isLoading.value && controller.addresses.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }
              if (controller.addresses.isEmpty) {
                return Column(
                  children: [
                    const SizedBox(height: TSizes.spaceBtwSections * 2),
                    const Icon(Iconsax.location, size: 64),
                    const SizedBox(height: TSizes.spaceBtwItems),
                    Text('No addresses yet', style: Theme.of(context).textTheme.headlineSmall),
                    const SizedBox(height: TSizes.spaceBtwItems / 2),
                    Text('Tap + to add your delivery address.', style: Theme.of(context).textTheme.bodyMedium),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Tap an address to deliver there.', style: Theme.of(context).textTheme.labelMedium),
                  const SizedBox(height: TSizes.spaceBtwItems),
                  for (final address in controller.addresses)
                    TSingleAddress(
                      address: address,
                      onTap: () => controller.selectAddress(address),
                      onDelete: () => _confirmDelete(controller, address),
                    ),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }

  void _confirmDelete(AddressController controller, AddressModel address) {
    Get.defaultDialog(
      title: 'Delete address',
      middleText: 'Delete the address for ${address.name}?',
      textConfirm: 'Delete',
      textCancel: 'Cancel',
      confirmTextColor: TColors.white,
      buttonColor: Colors.red,
      onConfirm: () {
        Get.back();
        controller.deleteAddress(address);
      },
    );
  }
}
