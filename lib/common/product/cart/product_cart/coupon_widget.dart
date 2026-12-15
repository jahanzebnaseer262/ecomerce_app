import 'package:e_commerce/features/shop/controllers/coupon_controller.dart';
import 'package:e_commerce/utils/formatters/input_formatters.dart';
import 'package:e_commerce/utils/helpers/helper_functions.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';

import '../../../../utils/constants/colors.dart';
import '../../../../utils/constants/size.dart';
import '../../../custom_shapes/containers/circular_container.dart';

/// Coupon box at checkout: enter a code and Apply, or remove the applied one.
/// The discount always comes from the server.
class TCouponCode extends StatelessWidget {
  const TCouponCode({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final darkMode = THelperFunctions.isDarkMode(context);
    final controller = CouponController.instance;
    return TCircularContainer(
      showBorder: true,
      backGroundColor: darkMode ? TColors.dark : TColors.white,
      padding: const EdgeInsets.only(
          top: TSizes.sm,
          left: TSizes.sm,
          right: TSizes.sm,
          bottom: TSizes.sm),
      child: Obx(() {
        final applied = controller.applied.value;
        if (applied != null) {
          // Applied coupon
          return Row(
            children: [
              const SizedBox(width: TSizes.sm),
              const Icon(Iconsax.ticket_discount, color: Colors.green),
              const SizedBox(width: TSizes.spaceBtwItems),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(applied.code, style: Theme.of(context).textTheme.titleSmall),
                    Text(applied.description, style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Remove coupon',
                onPressed: controller.remove,
                icon: const Icon(Iconsax.close_circle, color: Colors.red),
              ),
            ],
          );
        }
        return Row(
          children: [
            //TextField
            Flexible(
              child: TextFormField(
                controller: controller.codeText,
                inputFormatters: TInputFormatters.coupon,
                textCapitalization: TextCapitalization.characters,
                onFieldSubmitted: (_) => controller.apply(),
                decoration: const InputDecoration(
                    hintText: 'Have a promo code? Enter here',
                    border: InputBorder.none,
                    focusedErrorBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    enabledBorder: InputBorder.none),
              ),
            ),
            //Button
            SizedBox(
                width: 90,
                child: ElevatedButton(
                    onPressed: controller.isChecking.value ? null : () => controller.apply(),
                    style: ElevatedButton.styleFrom(
                        foregroundColor: darkMode
                            ? TColors.white.withOpacity(0.8)
                            : TColors.black.withOpacity(0.8),
                        backgroundColor: Colors.grey.withOpacity(0.1),
                        side: BorderSide(color: Colors.grey.withOpacity(0.1))
                    ),
                    child: controller.isChecking.value
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('Apply')))
          ],
        );
      }),
    );
  }
}
