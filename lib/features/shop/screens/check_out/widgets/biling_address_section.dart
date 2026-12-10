import 'package:e_commerce/features/personalization/controllers/address_controller.dart';
import 'package:e_commerce/features/personalization/screens/address/widgets/add_new_address.dart';
import 'package:e_commerce/features/personalization/screens/address/widgets/single_adress.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';

import '../../../../../common/widgets/texts/section_heading.dart';
import '../../../../../utils/constants/size.dart';

/// Delivery address at checkout, with "Change" to pick another one.
class TBillingAddressSection extends StatelessWidget {
  const TBillingAddressSection({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AddressController.instance;
    return Obx(() {
      final address = controller.selectedAddress;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TSectionHeading(
            text: 'Shipping Address',
            buttonTitle: address == null ? 'Add' : 'Change',
            onPressed: () => address == null
                ? Get.to(() => const AddNewAddress())
                : _chooseAddress(context, controller),
          ),
          if (address == null)
            Text('Please add a delivery address.', style: Theme.of(context).textTheme.bodyMedium)
          else ...[
            Text(address.name, style: Theme.of(context).textTheme.bodyLarge,),
            const  SizedBox(height: TSizes.spaceBtwItems/2,),
            Row(
              children: [
              const  Icon(Icons.phone, color: Colors.grey, size: 16,),
             const   SizedBox(width: TSizes.spaceBtwItems,),
                Text(address.phoneNumber,style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          const  SizedBox(height: TSizes.spaceBtwItems/2,),
            Row(
              children: [
                const  Icon(Icons.location_history, color: Colors.grey, size: 16,),
                const   SizedBox(width: TSizes.spaceBtwItems,),
                Expanded(child: Text(address.fullAddress, style: Theme.of(context).textTheme.bodyMedium, softWrap: true)),
              ],
            ),
          ],
          const  SizedBox(height: TSizes.spaceBtwItems/2,),
        ],
      );
    });
  }

  /// Bottom sheet listing saved addresses; tapping one selects it.
  void _chooseAddress(BuildContext context, AddressController controller) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(TSizes.lg),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const TSectionHeading(text: 'Select Address', showActionButton: false),
                const SizedBox(height: TSizes.spaceBtwItems),
                for (final a in controller.addresses)
                  TSingleAddress(
                    address: a,
                    onTap: () async {
                      Get.back();
                      await controller.selectAddress(a);
                    },
                  ),
                const SizedBox(height: TSizes.spaceBtwItems),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Get.back();
                      Get.to(() => const AddNewAddress());
                    },
                    icon: const Icon(Iconsax.add),
                    label: const Text('Add new address'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
