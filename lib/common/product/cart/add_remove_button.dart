import 'package:e_commerce/utils/helpers/helper_functions.dart';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';

import '../../../utils/constants/colors.dart';
import '../../../utils/constants/size.dart';

/// - quantity + buttons for a cart item.
class TProductAddRemoveButton extends StatelessWidget {
  const TProductAddRemoveButton({
    super.key,
    required this.quantity,
    this.onAdd,
    this.onRemove,
  });

  final int quantity;
  final VoidCallback? onAdd, onRemove;

  @override
  Widget build(BuildContext context) {
    final darkMode = THelperFunctions.isDarkMode(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
            onPressed: onRemove,
            icon: Icon(
              quantity <= 1 ? Iconsax.trash : Iconsax.minus,
              size: TSizes.md,
              color: darkMode? TColors.white :TColors.black,
            )),
        const    SizedBox(width: TSizes.spaceBtwItems / 2,),
        Text('$quantity', style: Theme.of(context).textTheme.titleSmall,),
        const    SizedBox(width: TSizes.spaceBtwItems / 2,),
        IconButton(
            onPressed: onAdd,
            icon: Icon(
              Iconsax.add,
              size: TSizes.md,
              color: darkMode? TColors.white :TColors.black,
            )),
      ],
    );
  }
}
