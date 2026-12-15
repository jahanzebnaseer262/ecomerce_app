import 'package:e_commerce/features/shop/controllers/coupon_controller.dart';
import 'package:e_commerce/features/shop/controllers/cart_controller.dart';
import 'package:e_commerce/features/shop/controllers/product_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../../utils/constants/size.dart';

/// Subtotal, shipping, tax and total of the cart. The server works out
/// the same amounts again when the order is placed.
class TBillingAmountSection extends StatelessWidget {
  const TBillingAmountSection({super.key});

  @override
  Widget build(BuildContext context) {
    final cart = CartController.instance;
    String money(double v) => '\$${ProductController.formatPrice(v)}';
    return Obx(
      () => Column(
        children: [
          ///Subtotal
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('SubTotal', style: Theme.of(context).textTheme.bodyMedium,),
              Text(money(cart.subtotal), style: Theme.of(context).textTheme.bodyMedium,)
            ],
          ),
          //Coupon discount
          if (cart.discount > 0) ...[
            const SizedBox(height: TSizes.spaceBtwItems/2,),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Discount (${CouponController.instance.applied.value?.code ?? ''})',
                    style: Theme.of(context).textTheme.bodyMedium),
                Text('-${money(cart.discount)}',
                    style: Theme.of(context).textTheme.labelLarge!.apply(color: Colors.green)),
              ],
            ),
          ],
          const SizedBox(height: TSizes.spaceBtwItems/2,),
          //Shipping fee
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Shipping fee', style: Theme.of(context).textTheme.bodyMedium,),
              Text(cart.shippingFee == 0 ? 'Free' : money(cart.shippingFee),
                style: Theme.of(context).textTheme.labelLarge,)
            ],
          ),
          const SizedBox(height: TSizes.spaceBtwItems/2,),
          //Tax fee
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Tax fee', style: Theme.of(context).textTheme.bodyMedium,),
              Text(money(cart.taxAmount), style: Theme.of(context).textTheme.labelLarge,)
            ],
          ),
          const SizedBox(height: TSizes.spaceBtwItems/2,),
          //Order Total
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Order Total', style: Theme.of(context).textTheme.bodyMedium,),
              Text(money(cart.total), style: Theme.of(context).textTheme.titleMedium,)
            ],
          ),
          if (!cart.isDomesticDelivery) ...[
            const SizedBox(height: TSizes.spaceBtwItems/2,),
            Align(
              alignment: Alignment.centerLeft,
              child: Text('International shipping',
                  style: Theme.of(context).textTheme.labelMedium),
            ),
          ] else if (cart.shippingFee > 0) ...[
            const SizedBox(height: TSizes.spaceBtwItems/2,),
            Align(
              alignment: Alignment.centerLeft,
              child: Text('Free shipping on orders from \$100',
                  style: Theme.of(context).textTheme.labelMedium),
            ),
          ],
        ],
      ),
    );
  }
}
