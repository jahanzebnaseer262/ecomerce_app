import 'package:e_commerce/common/custom_shapes/containers/circular_container.dart';
import 'package:e_commerce/common/product/cart/product_cart/cart_item.dart';
import 'package:e_commerce/common/widgets/appbar.dart';
import 'package:e_commerce/common/widgets/texts/section_heading.dart';
import 'package:e_commerce/features/shop/controllers/order_controller.dart';
import 'package:e_commerce/features/shop/controllers/product_controller.dart';
import 'package:e_commerce/features/shop/models/order_model.dart';
import 'package:e_commerce/utils/constants/colors.dart';
import 'package:e_commerce/utils/constants/size.dart';
import 'package:e_commerce/utils/helpers/helper_functions.dart';
import 'package:e_commerce/features/shop/screens/check_out/widgets/card_payment.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:get/get.dart';

import 'order_list.dart';

/// One order: status, items, amounts, payment and delivery address.
/// A pending order can be cancelled here.
class OrderDetailScreen extends StatelessWidget {
  const OrderDetailScreen({super.key, required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    final darkMode = THelperFunctions.isDarkMode(context);
    final controller = OrderController.instance;
    String money(double v) => '\$${ProductController.formatPrice(v)}';

    Widget amountRow(String label, String value, {bool bold = false}) => Padding(
          padding: const EdgeInsets.only(bottom: TSizes.spaceBtwItems / 2),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: Theme.of(context).textTheme.bodyMedium),
              Text(value,
                  style: bold
                      ? Theme.of(context).textTheme.titleMedium
                      : Theme.of(context).textTheme.labelLarge),
            ],
          ),
        );

    Widget box(Widget child) => TCircularContainer(
          radius: 20,
          showBorder: true,
          width: double.infinity,
          backGroundColor: darkMode ? TColors.dark : TColors.white,
          padding: const EdgeInsets.all(TSizes.md),
          margin: const EdgeInsets.only(bottom: TSizes.spaceBtwItems),
          child: child,
        );

    return Scaffold(
      appBar: TAppBar(
        showBackArrow: true,
        title: Text('Order #${order.orderNumber}', style: Theme.of(context).textTheme.headlineSmall),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(TSizes.defaultSpace),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            //Status and dates
            box(Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(orderStatusLabel(order),
                    style: Theme.of(context).textTheme.titleLarge!.apply(color: orderStatusColorFor(order))),
                const SizedBox(height: TSizes.xs),
                Text('Placed on ${THelperFunctions.getFormattedData(order.date)}',
                    style: Theme.of(context).textTheme.bodyMedium),
                if (order.status.index < 3) // not delivered or cancelled yet
                  Text('Expected delivery: ${THelperFunctions.getFormattedData(order.expectedDelivery)}',
                      style: Theme.of(context).textTheme.bodyMedium),
              ],
            )),

            //Items
            TSectionHeading(text: 'Items (${order.itemCount})', showActionButton: false),
            const SizedBox(height: TSizes.spaceBtwItems),
            for (final item in order.items) ...[
              TCartItem(title: item.title, image: item.image, attributes: item.attributes),
              Padding(
                padding: const EdgeInsets.only(left: 70, top: TSizes.xs),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${item.quantity} x ${money(item.unitPrice)}', style: Theme.of(context).textTheme.bodyMedium),
                    Text(money(item.lineTotal), style: Theme.of(context).textTheme.titleSmall),
                  ],
                ),
              ),
              const SizedBox(height: TSizes.spaceBtwItems),
            ],

            //Amounts and payment
            box(Column(
              children: [
                amountRow('SubTotal', money(order.subtotal)),
                if (order.discount > 0)
                  amountRow('Coupon ${order.couponCode ?? ''}', '-${money(order.discount)}'),
                amountRow('Shipping fee', order.shippingFee == 0 ? 'Free' : money(order.shippingFee)),
                amountRow('Tax fee', money(order.taxAmount)),
                amountRow('Order Total', money(order.total), bold: true),
                const Divider(),
                amountRow('Payment', order.paymentMethodName),
                amountRow('Payment status', order.paymentStatusName),
                if (order.awaitingPayment && order.paymentExpiresAt != null)
                  amountRow('Pay before', DateFormat('h:mm a').format(order.paymentExpiresAt!)),
              ],
            )),

            //Pay now (card orders still waiting for payment)
            if (order.awaitingPayment) ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Get.off(() => CardPaymentScreen(order: order)),
                  child: Text('Pay Now ${money(order.total)}'),
                ),
              ),
              const SizedBox(height: TSizes.spaceBtwItems),
            ],

            //Address
            box(Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const TSectionHeading(text: 'Shipping Address', showActionButton: false),
                const SizedBox(height: TSizes.xs),
                Text(order.address.name, style: Theme.of(context).textTheme.bodyLarge),
                Text(order.address.phoneNumber, style: Theme.of(context).textTheme.bodyMedium),
                Text(order.address.fullAddress, style: Theme.of(context).textTheme.bodyMedium),
              ],
            )),

            //Cancel (only while pending)
            if (order.canCancel)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                  ),
                  onPressed: () => Get.defaultDialog(
                    title: 'Cancel order',
                    middleText: 'Cancel order #${order.orderNumber}?',
                    textConfirm: 'Yes, cancel',
                    textCancel: 'No',
                    confirmTextColor: TColors.white,
                    buttonColor: Colors.red,
                    onConfirm: () async {
                      Get.back(); // close the dialog
                      // back to the list (Navigator keeps the message open)
                      if (await controller.cancelOrder(order) && context.mounted) {
                        Navigator.of(context).pop();
                      }
                    },
                  ),
                  child: const Text('Cancel Order'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
