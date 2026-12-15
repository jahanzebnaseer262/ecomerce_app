import 'package:e_commerce/common/custom_shapes/containers/circular_container.dart';
import 'package:e_commerce/common/widgets/appbar.dart';
import 'package:e_commerce/features/personalization/controllers/notification_controller.dart';
import 'package:e_commerce/utils/constants/colors.dart';
import 'package:e_commerce/utils/constants/size.dart';
import 'package:e_commerce/utils/helpers/helper_functions.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';

/// Order updates (newest first) and the "email me" setting.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  static IconData _icon(String kind) => switch (kind) {
        'order_placed' => Iconsax.bag_tick,
        'payment_received' => Iconsax.card_tick,
        'order_shipped' => Iconsax.truck_fast,
        'order_delivered' => Iconsax.box_tick,
        'order_cancelled' => Iconsax.close_circle,
        'payment_refunded' => Iconsax.money_recive,
        _ => Iconsax.notification,
      };

  @override
  Widget build(BuildContext context) {
    final controller = NotificationController.instance;
    final dark = THelperFunctions.isDarkMode(context);
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: TAppBar(
        showBackArrow: true,
        title: Text('Notifications', style: textTheme.headlineSmall),
        actions: [
          Obx(() => TextButton(
                onPressed: controller.unreadCount == 0 ? null : controller.markAllRead,
                child: const Text('Mark all read'),
              )),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: controller.refreshAll,
        child: Obx(() => ListView(
              padding: const EdgeInsets.all(TSizes.defaultSpace),
              children: [
                //Email setting
                TCircularContainer(
                  radius: TSizes.cardRadiusLg,
                  showBorder: true,
                  backGroundColor: dark ? TColors.dark : TColors.white,
                  padding: const EdgeInsets.symmetric(horizontal: TSizes.md, vertical: TSizes.sm),
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: const Icon(Iconsax.sms),
                    title: Text('Email me about order updates', style: textTheme.titleSmall),
                    subtitle: Text('Order placed, paid, shipped, delivered, cancelled or refunded',
                        style: textTheme.bodySmall),
                    value: controller.emailEnabled.value,
                    onChanged: controller.isSavingSetting.value ? null : controller.setEmailEnabled,
                  ),
                ),
                const SizedBox(height: TSizes.spaceBtwSections),

                if (controller.isLoading.value && controller.items.isEmpty)
                  const Center(child: CircularProgressIndicator())
                else if (controller.items.isEmpty) ...[
                  const SizedBox(height: TSizes.spaceBtwSections),
                  const Icon(Iconsax.notification, size: 64),
                  const SizedBox(height: TSizes.spaceBtwItems),
                  Text('No notifications yet', textAlign: TextAlign.center, style: textTheme.headlineSmall),
                  const SizedBox(height: TSizes.spaceBtwItems / 2),
                  Text('Updates about your orders will appear here.',
                      textAlign: TextAlign.center, style: textTheme.bodyMedium),
                ] else
                  for (final n in controller.items)
                    Padding(
                      padding: const EdgeInsets.only(bottom: TSizes.spaceBtwItems),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(TSizes.cardRadiusLg),
                        onTap: () => controller.markRead(n),
                        child: TCircularContainer(
                          radius: TSizes.cardRadiusLg,
                          showBorder: true,
                          backGroundColor: n.isRead
                              ? (dark ? TColors.dark : TColors.white)
                              : TColors.primary.withValues(alpha: dark ? 0.25 : 0.08),
                          padding: const EdgeInsets.all(TSizes.md),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(_icon(n.kind), color: TColors.primary),
                              const SizedBox(width: TSizes.spaceBtwItems),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(n.title, style: textTheme.titleSmall),
                                    const SizedBox(height: TSizes.xs),
                                    Text(n.body, style: textTheme.bodySmall),
                                    const SizedBox(height: TSizes.xs),
                                    Text(THelperFunctions.getFormattedData(n.date, format: 'dd MMM yyyy, HH:mm'),
                                        style: textTheme.labelSmall),
                                  ],
                                ),
                              ),
                              if (!n.isRead)
                                Container(
                                  width: 8,
                                  height: 8,
                                  margin: const EdgeInsets.only(top: 6),
                                  decoration: const BoxDecoration(color: TColors.primary, shape: BoxShape.circle),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
              ],
            )),
      ),
    );
  }
}
