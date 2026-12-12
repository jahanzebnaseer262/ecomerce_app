import 'package:e_commerce/features/shop/models/address_model.dart';
import 'package:e_commerce/utils/constants/colors.dart';
import 'package:e_commerce/utils/constants/size.dart';
import 'package:e_commerce/utils/helpers/helper_functions.dart';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';

import '../../../../../common/custom_shapes/containers/circular_container.dart';

/// One address card. The selected address is highlighted with a tick.
class TSingleAddress extends StatelessWidget {
  const TSingleAddress({super.key, required this.address, this.onTap, this.onDelete});

  final AddressModel address;
  final VoidCallback? onTap;

  /// Shows a delete button when given.
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final dark = THelperFunctions.isDarkMode(context);
    final selectedAddress = address.isSelected;
    return GestureDetector(
      onTap: onTap,
      child: TCircularContainer(
        width: double.infinity,
        showBorder: true,
        radius: TSizes.cardRadiusLg,
        padding: const EdgeInsets.all(TSizes.md),
        backGroundColor: selectedAddress ? TColors.primary.withOpacity(0.5) : Colors.transparent,
        margin: const EdgeInsets.only(bottom: TSizes.spaceBtwItems),
        child: Stack(
          children: [
            Positioned(
              right: 0,
              top: 0,
              child: Icon(
                selectedAddress ? Iconsax.tick_circle5 : null,
                color: selectedAddress
                    ? dark
                    ? TColors.light
                    : TColors.dark
                    : null,
              ),
            ),
            if (onDelete != null)
              Positioned(
                right: 0,
                bottom: 0,
                child: IconButton(
                  tooltip: 'Delete address',
                  onPressed: onDelete,
                  icon: const Icon(Iconsax.trash, size: 20),
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(right: 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(address.name,
                  maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
               const   SizedBox(height: TSizes.sm/2,),
                  Text(address.phoneNumber, maxLines: 1, overflow: TextOverflow.ellipsis,),
                  const SizedBox(height: TSizes.sm/2,),
                  Text(address.fullAddress, softWrap: true,),
                  // Saved before addresses were checked on the map: can't be used for orders
                  if (!address.verified) ...[
                    const SizedBox(height: TSizes.sm/2,),
                    Text('Not verified: delete it and add it again to use it for orders',
                        style: Theme.of(context).textTheme.labelMedium!.apply(color: Colors.orange)),
                  ],
                ],
              ),
            )
          ],
        ),
      ),
    );
  }
}
