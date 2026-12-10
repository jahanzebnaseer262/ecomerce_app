import 'package:e_commerce/common/custom_shapes/containers/circular_container.dart';
import 'package:e_commerce/features/shop/controllers/cart_controller.dart';
import 'package:e_commerce/features/shop/controllers/order_controller.dart';
import 'package:e_commerce/features/shop/controllers/product_controller.dart';
import 'package:e_commerce/features/shop/screens/cart/cart_items.dart';
import 'package:e_commerce/features/shop/screens/check_out/widgets/biling_address_section.dart';
import 'package:e_commerce/features/shop/screens/check_out/widgets/billing_payment_section.dart';
import 'package:e_commerce/utils/helpers/helper_functions.dart';
import 'package:flutter/material.dart';
import '../../../../../common/product/cart/product_cart/coupon_widget.dart';
import '../../../../../common/widgets/appbar.dart';
import '../../../../../utils/constants/colors.dart';
import '../../../../../utils/constants/size.dart';
import 'billing_amount_section.dart';
import 'package:get/get.dart';

class CheckOutScreen extends StatelessWidget {
  const CheckOutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final darkMode = THelperFunctions.isDarkMode(context);
    final cart = CartController.instance;
    final orders = OrderController.instance;
    return Scaffold(
      appBar: TAppBar(
        showBackArrow: true,
        title: Text('Order Review', style: Theme.of(context).textTheme.headlineSmall),
      ),
      body:  SingleChildScrollView(
        child: Padding(
          padding:  const EdgeInsets.all(TSizes.defaultSpace),
          child: Column(
            children: [
             const  CartItems(
                addShowRemoveButton: false,
              ),
          const     SizedBox(
                height: TSizes.spaceBtwSections,
              ),
              //Coupon TextFiled
       const       TCouponCode(),
     const          SizedBox(
                height: TSizes.spaceBtwSections,
              ),
              //Billing section
              TCircularContainer(
                radius: 30,
                showBorder: true,
                backGroundColor: darkMode? TColors.black : TColors.white,
                padding: const EdgeInsets.all(TSizes.md),
                child: const Column(
                  children: [
                    ///Pricing
                    TBillingAmountSection(),
                    SizedBox(height: TSizes.spaceBtwItems,),
                    ///Divider
                    Divider(),
                    SizedBox(height: TSizes.spaceBtwItems,),
                    ///Payment method
                    TBillingPaymentSection(),
                    SizedBox(height: TSizes.spaceBtwItems,),
                    ///Address
                    TBillingAddressSection()
                  ],
                ),
              )
            ],
          ),
        ),
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(TSizes.defaultSpace),
        child: Obx(
          () => ElevatedButton(
              onPressed: orders.isPlacing.value || cart.items.isEmpty ? null : orders.placeOrder,
              child: Text('${orders.paymentMethod.value == 'card' ? 'Continue to Payment' : 'Place Order'} '
                  '\$${ProductController.formatPrice(cart.total)}')),
        ),
      ),
    );
  }
}
