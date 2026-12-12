import 'package:e_commerce/common/custom_shapes/containers/circular_container.dart';
import 'package:e_commerce/common/widgets/appbar.dart';
import 'package:e_commerce/features/authentication/screens/bottom_navigation.dart';
import 'package:e_commerce/features/shop/controllers/card_payment_controller.dart';
import 'package:e_commerce/features/shop/models/order_model.dart';
import 'package:e_commerce/features/shop/screens/order/widgets/order.dart';
import 'package:e_commerce/utils/constants/colors.dart';
import 'package:e_commerce/utils/constants/size.dart';
import 'package:e_commerce/utils/helpers/helper_functions.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';

/// Pay a card order on Safepay's secure page, then wait for confirmation.
class CardPaymentScreen extends StatefulWidget {
  const CardPaymentScreen({super.key, required this.order});

  final OrderModel order;

  @override
  State<CardPaymentScreen> createState() => _CardPaymentScreenState();
}

class _CardPaymentScreenState extends State<CardPaymentScreen> with WidgetsBindingObserver {
  late final CardPaymentController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.put(CardPaymentController(widget.order), tag: widget.order.id);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    Get.delete<CardPaymentController>(tag: widget.order.id);
    super.dispose();
  }

  /// Back in the app (e.g. from Safepay's page): check the payment at once.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && controller.pageOpened.value) {
      controller.checkStatus();
    }
  }

  void _payLater() {
    Get.offAll(() => const NavigationMenu());
    Get.to(() => const OrderScreen());
  }

  @override
  Widget build(BuildContext context) {
    final darkMode = THelperFunctions.isDarkMode(context);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: TAppBar(
        showBackArrow: true,
        title: Text('Pay by Card', style: textTheme.headlineSmall),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(TSizes.defaultSpace),
        child: Obx(() {
          // The order was cancelled (time ran out or cancelled by the customer)
          if (controller.isCancelled) {
            final refunded = controller.paymentStatus.value == 'refunded';
            return Column(
              children: [
                const SizedBox(height: TSizes.spaceBtwSections),
                const Icon(Iconsax.timer_pause, size: 72, color: Colors.orange),
                const SizedBox(height: TSizes.spaceBtwItems),
                Text('Order cancelled', style: textTheme.headlineSmall, textAlign: TextAlign.center),
                const SizedBox(height: TSizes.spaceBtwItems),
                Text(
                  'Order #${controller.order.orderNumber} was not paid in time, so it was cancelled '
                  'and its items are back on sale.'
                  '${refunded ? '\n\nA payment arrived after the order was cancelled, so it was refunded '
                      'to your card automatically. Banks usually show it within 5-10 business days.' : ''}',
                  style: textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: TSizes.spaceBtwSections),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Get.offAll(() => const NavigationMenu()),
                    child: const Text('Back to Shop'),
                  ),
                ),
              ],
            );
          }

          final seconds = controller.secondsLeft.value;
          final timeLeft = '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              //Amount and time left
              TCircularContainer(
                radius: 20,
                showBorder: true,
                backGroundColor: darkMode ? TColors.dark : TColors.white,
                padding: const EdgeInsets.all(TSizes.md),
                child: Column(
                  children: [
                    Text('Order #${controller.order.orderNumber}', style: textTheme.labelLarge),
                    const SizedBox(height: TSizes.xs),
                    Text(controller.amount, style: textTheme.headlineMedium),
                    const SizedBox(height: TSizes.spaceBtwItems),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Iconsax.timer_1, size: TSizes.iconSm, color: Colors.orange),
                        const SizedBox(width: TSizes.xs),
                        Text('Time left to pay: $timeLeft', style: textTheme.titleSmall!.apply(color: Colors.orange)),
                      ],
                    ),
                    const SizedBox(height: TSizes.xs),
                    Text(
                      'Your items are reserved until then.',
                      style: textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: TSizes.spaceBtwSections),

              //Secure payment note
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Iconsax.shield_tick, color: Colors.green),
                  const SizedBox(width: TSizes.spaceBtwItems),
                  Expanded(
                    child: Text(
                      "You'll pay on Safepay's secure page. Your card details are never shared with this app.",
                      style: textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: TSizes.spaceBtwSections),

              //Pay button, or what went wrong
              if (controller.timeIsUp) ...[
                Text(
                  "Time to pay is up. If you've just paid, we're confirming it now; "
                  'otherwise this order will be cancelled automatically.',
                  style: textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: TSizes.spaceBtwItems),
                const Center(child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))),
              ] else if (controller.isStarting.value)
                const Center(child: CircularProgressIndicator())
              else if (controller.checkoutUrl.value == null) ...[
                Text(controller.error.value ?? 'Card payments are not available right now.',
                    style: textTheme.bodyMedium!.apply(color: Colors.red), textAlign: TextAlign.center),
                const SizedBox(height: TSizes.spaceBtwItems),
                OutlinedButton(onPressed: controller.start, child: const Text('Try Again')),
              ] else
                ElevatedButton(
                  onPressed: controller.openPaymentPage,
                  child: Text(controller.pageOpened.value
                      ? 'Open Payment Page Again'
                      : 'Pay ${controller.amount}'),
                ),

              //Waiting for Safepay's confirmation
              if (controller.pageOpened.value && !controller.timeIsUp) ...[
                const SizedBox(height: TSizes.spaceBtwSections),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                    const SizedBox(width: TSizes.spaceBtwItems),
                    Flexible(child: Text('Waiting for payment confirmation...', style: textTheme.bodyMedium)),
                  ],
                ),
                const SizedBox(height: TSizes.spaceBtwItems),
                OutlinedButton(
                  onPressed: controller.isChecking.value ? null : () => controller.checkStatus(manual: true),
                  child: const Text("I've Paid: Check Status"),
                ),
              ],

              const SizedBox(height: TSizes.spaceBtwItems),
              TextButton(
                onPressed: _payLater,
                child: const Text('Pay Later (My Orders)', style: TextStyle(color: TColors.primary)),
              ),
            ],
          );
        }),
      ),
    );
  }
}
