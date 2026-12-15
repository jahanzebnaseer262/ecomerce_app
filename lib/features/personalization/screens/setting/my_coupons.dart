import 'package:e_commerce/common/custom_shapes/containers/circular_container.dart';
import 'package:e_commerce/common/widgets/appbar.dart';
import 'package:e_commerce/features/shop/controllers/coupon_controller.dart';
import 'package:e_commerce/features/shop/models/coupon_model.dart';
import 'package:e_commerce/utils/constants/colors.dart';
import 'package:e_commerce/utils/constants/size.dart';
import 'package:e_commerce/utils/helpers/helper_functions.dart';
import 'package:e_commerce/utils/popups/loaders.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';

/// The shop's coupons and whether this customer can still use them.
class MyCouponsScreen extends StatefulWidget {
  const MyCouponsScreen({super.key});

  @override
  State<MyCouponsScreen> createState() => _MyCouponsScreenState();
}

class _MyCouponsScreenState extends State<MyCouponsScreen> {
  final controller = CouponController.instance;

  @override
  void initState() {
    super.initState();
    controller.fetchCoupons();
  }

  Future<void> _copy(CouponModel c) async {
    await Clipboard.setData(ClipboardData(text: c.code));
    TLoaders.customToast(message: '${c.code} copied: enter it at checkout',
        duration: const Duration(milliseconds: 1800));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final dark = THelperFunctions.isDarkMode(context);
    return Scaffold(
      appBar: TAppBar(showBackArrow: true, title: Text('My Coupons', style: textTheme.headlineSmall)),
      body: RefreshIndicator(
        onRefresh: controller.fetchCoupons,
        child: Obx(() => ListView(
              padding: const EdgeInsets.all(TSizes.defaultSpace),
              children: [
                if (controller.isLoading.value && controller.coupons.isEmpty)
                  const Center(child: CircularProgressIndicator())
                else if (controller.coupons.isEmpty) ...[
                  const SizedBox(height: TSizes.spaceBtwSections * 2),
                  const Icon(Iconsax.ticket_discount, size: 64),
                  const SizedBox(height: TSizes.spaceBtwItems),
                  Text('No coupons right now', textAlign: TextAlign.center, style: textTheme.headlineSmall),
                  const SizedBox(height: TSizes.spaceBtwItems / 2),
                  Text('New offers will appear here.', textAlign: TextAlign.center, style: textTheme.bodyMedium),
                ] else ...[
                  Text('Copy a code and enter it at checkout.', style: textTheme.labelMedium),
                  const SizedBox(height: TSizes.spaceBtwItems),
                  for (final c in controller.coupons)
                    Padding(
                      padding: const EdgeInsets.only(bottom: TSizes.spaceBtwItems),
                      child: Opacity(
                        opacity: c.isAvailable ? 1 : 0.55,
                        child: TCircularContainer(
                          radius: TSizes.cardRadiusLg,
                          showBorder: true,
                          backGroundColor: dark ? TColors.dark : TColors.white,
                          padding: const EdgeInsets.all(TSizes.md),
                          child: Row(
                            children: [
                              //Discount badge
                              Container(
                                width: 84,
                                padding: const EdgeInsets.symmetric(vertical: TSizes.md, horizontal: TSizes.xs),
                                decoration: BoxDecoration(
                                  color: TColors.primary.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(TSizes.cardRadiusMd),
                                ),
                                child: Text(c.badge,
                                    textAlign: TextAlign.center,
                                    style: textTheme.labelLarge!.apply(color: TColors.primary)),
                              ),
                              const SizedBox(width: TSizes.spaceBtwItems),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(c.code, style: textTheme.titleMedium),
                                    Text(c.description, style: textTheme.bodySmall),
                                    const SizedBox(height: TSizes.xs),
                                    Text(
                                      [
                                        c.statusText,
                                        if (c.expiresAt != null)
                                          'until ${THelperFunctions.getFormattedData(c.expiresAt!)}',
                                      ].join(' · '),
                                      style: textTheme.labelSmall!.apply(
                                          color: c.isAvailable ? Colors.green : Colors.orange),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Copy code',
                                onPressed: c.isAvailable ? () => _copy(c) : null,
                                icon: const Icon(Iconsax.copy, size: 20),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ],
            )),
      ),
    );
  }
}
