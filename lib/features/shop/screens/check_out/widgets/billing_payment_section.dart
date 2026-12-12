import 'package:e_commerce/common/custom_shapes/containers/circular_container.dart';
import 'package:e_commerce/common/widgets/texts/section_heading.dart';
import 'package:e_commerce/features/shop/controllers/cart_controller.dart';
import 'package:e_commerce/features/shop/controllers/order_controller.dart';
import 'package:e_commerce/utils/constants/size.dart';
import 'package:e_commerce/utils/helpers/helper_functions.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../../utils/constants/colors.dart';
import 'package:iconsax/iconsax.dart';
class TBillingPaymentSection extends StatelessWidget {
  const TBillingPaymentSection({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = OrderController.instance;
    return Column(
      children: [
        // Cash on delivery, or a card paid on Safepay's secure page
        const TSectionHeading(
          text: 'Payment Method',
          showActionButton: false,
        ),
        const SizedBox(height: TSizes.spaceBtwItems/2,),
        Obx(() {
          // Couriers collect cash only in Pakistan: other countries pay by card
          final domestic = CartController.instance.isDomesticDelivery;
          if (!domestic && controller.paymentMethod.value == 'cod') {
            WidgetsBinding.instance.addPostFrameCallback((_) => controller.paymentMethod.value = 'card');
          }
          return Column(
          children: [
            _PaymentOption(
              icon: Iconsax.money,
              title: 'Cash on Delivery',
              subtitle: domestic ? 'Pay when your order arrives' : 'Only for addresses in Pakistan',
              selected: domestic && controller.paymentMethod.value == 'cod',
              enabled: domestic,
              onTap: () => controller.paymentMethod.value = 'cod',
            ),
            _PaymentOption(
              icon: Iconsax.card,
              title: 'Credit / Debit Card',
              subtitle: "Pay now on Safepay's secure page",
              selected: controller.paymentMethod.value == 'card',
              onTap: () => controller.paymentMethod.value = 'card',
            ),
          ],
        );
        }),
      ],
    );
  }
}

class _PaymentOption extends StatelessWidget {
  const _PaymentOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.enabled = true,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final darkMode = THelperFunctions.isDarkMode(context);
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(TSizes.cardRadiusMd),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: TSizes.sm),
        child: Row(
          children: [
            TCircularContainer(
              width: 60,
              height: 35,
              backGroundColor: darkMode ? TColors.light : TColors.dark,
              padding: const EdgeInsets.all(TSizes.sm),
              child: Icon(icon, color: darkMode ? TColors.dark : TColors.light),
            ),
            const SizedBox(width: TSizes.spaceBtwItems,),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.bodyLarge),
                  Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            Icon(selected ? Iconsax.tick_circle5 : Iconsax.record,
                color: selected ? TColors.primary : Colors.grey),
          ],
        ),
      ),
    ),
    );
  }
}
