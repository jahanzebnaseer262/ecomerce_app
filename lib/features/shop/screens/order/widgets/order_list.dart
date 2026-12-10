import 'package:e_commerce/common/custom_shapes/containers/circular_container.dart';
import 'package:e_commerce/features/shop/controllers/order_controller.dart';
import 'package:e_commerce/features/shop/controllers/product_controller.dart';
import 'package:e_commerce/features/shop/models/order_model.dart';
import 'package:e_commerce/utils/constants/enums.dart';
import 'package:e_commerce/utils/constants/size.dart';
import 'package:e_commerce/utils/helpers/helper_functions.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';

import '../../../../../utils/constants/colors.dart';
import 'order_detail.dart';

/// Status as shown to customers, e.g. "Processing".
String orderStatusText(OrderStatus status) =>
    status.name[0].toUpperCase() + status.name.substring(1);

/// Colour for each order status.
Color orderStatusColor(OrderStatus status) => switch (status) {
      OrderStatus.pending => Colors.orange,
      OrderStatus.processing => TColors.primary,
      OrderStatus.shipped => Colors.blue,
      OrderStatus.delivered => Colors.green,
      OrderStatus.cancelled => Colors.red,
    };

/// Like [orderStatusText], but a card order waiting for its payment shows
/// "Awaiting payment".
String orderStatusLabel(OrderModel order) =>
    order.awaitingPayment ? 'Awaiting payment' : orderStatusText(order.status);

Color orderStatusColorFor(OrderModel order) =>
    order.awaitingPayment ? Colors.orange : orderStatusColor(order.status);

class TOrderList extends StatelessWidget {
  const TOrderList({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = OrderController.instance;
    return Obx(() {
      if (controller.isLoading.value && controller.orders.isEmpty) {
        return const Center(child: CircularProgressIndicator());
      }
      if (controller.orders.isEmpty) {
        return ListView(
          children: [
            const SizedBox(height: TSizes.spaceBtwSections * 2),
            const Icon(Iconsax.box, size: 64),
            const SizedBox(height: TSizes.spaceBtwItems),
            Text('No orders yet', textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: TSizes.spaceBtwItems / 2),
            Text('Your orders will appear here.', textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
          ],
        );
      }
      return ListView.separated(
        itemCount: controller.orders.length,
        itemBuilder: (context, index) => _OrderCard(order: controller.orders[index]),
        separatorBuilder: (BuildContext context, int index) {
          return  const SizedBox(height: TSizes.spaceBtwItems,);
        },
      );
    });
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    final darkMode= THelperFunctions.isDarkMode(context);
    final date = THelperFunctions.getFormattedData(order.date);
    return GestureDetector(
      onTap: () => Get.to(() => OrderDetailScreen(order: order)),
      child: TCircularContainer(
        radius: 30,
        showBorder: true,
        backGroundColor: darkMode? TColors.dark: TColors.white,
        padding: const EdgeInsets.all(TSizes.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                //1. Icon
                const Icon(Iconsax.ship),
                const    SizedBox(width: TSizes.spaceBtwItems/2,),
                //2, status & date
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        orderStatusLabel(order),
                      style: Theme.of(context).textTheme.bodyLarge!.apply(
                          color: orderStatusColorFor(order), fontWeightDelta: 1),
                      ),
                      Text(date, style: Theme.of(context).textTheme.headlineSmall,)
                    ],
                  ),
                ),
                //3. Icon
                IconButton(onPressed: () => Get.to(() => OrderDetailScreen(order: order)),
                    icon: const Icon(Iconsax.arrow_right_34, size: TSizes.iconSm,))
              ],
            ),
            const     SizedBox(height: TSizes.spaceBtwItems),
            // Row2
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      //1. Icon
                      const Icon(Iconsax.tag),
                      const    SizedBox(width: TSizes.spaceBtwItems/2,),
                      //2, order number
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                'Order',
                                style: Theme.of(context).textTheme.labelMedium),
                            Text('#${order.orderNumber}', style: Theme.of(context).textTheme.titleMedium,)
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                //Row 3
                Expanded(
                  child: Row(
                    children: [
                      //1. Icon
                      const Icon(Iconsax.money),
                      const    SizedBox(width: TSizes.spaceBtwItems/2,),
                      //2, total
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                'Total',
                                style: Theme.of(context).textTheme.labelMedium),
                            Text('\$${ProductController.formatPrice(order.total)}', style: Theme.of(context).textTheme.titleMedium,)
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
