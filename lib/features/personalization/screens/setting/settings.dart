import 'package:e_commerce/utils/constants/text_strings.dart';
import 'package:e_commerce/features/personalization/screens/setting/notifications.dart';
import 'package:e_commerce/features/personalization/screens/setting/my_coupons.dart';
import 'package:e_commerce/features/personalization/screens/setting/help_support.dart';
import 'package:e_commerce/common/custom_shapes/containers/primary_header_container.dart';
import 'package:e_commerce/data/repositries/authentication/authentication_repositry.dart';
import 'package:e_commerce/common/widgets/appbar.dart';
import 'package:e_commerce/common/widgets/list_tiles/setting_menu_tiles.dart';
import 'package:e_commerce/common/widgets/texts/section_heading.dart';
import 'package:e_commerce/features/personalization/screens/address/widgets/address.dart';
import 'package:e_commerce/features/shop/screens/cart/cart.dart';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:get/get.dart';
import '../../../../common/widgets/list_tiles/tuser_tiles.dart';
import '../../../../utils/constants/colors.dart';
import '../../../../utils/constants/size.dart';
import '../../../../utils/helpers/helper_functions.dart';
import '../../../shop/screens/order/widgets/order.dart';
class Settings extends StatelessWidget {
  const Settings({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            //Header
            TPrimaryHeaderContainer(
                child: Column(
                  children: [
                    TAppBar(
                      showBackArrow: false,
                      title: Text('Account',
                        style: Theme.of(context).textTheme.headlineMedium!.apply(color: TColors.white),),
                    ),
                  const  SizedBox(height: TSizes.spaceBtwSections,),
                    //user Profile card
                   const TUserTiles(),
                    const  SizedBox(height: TSizes.spaceBtwSections,),
                  ],
                )),
            //Body
        Padding(
                padding: const EdgeInsets.all(TSizes.defaultSpace),
            child: Column(
              children: [
                const TSectionHeading(text: 'Account Setting', showActionButton: false,),
                const SizedBox(height: TSizes.spaceBtwItems,),
                TSettingMenuTiles(
                    icon: Iconsax.safe_home,
                    title: 'My Addresses',
                    subTitle: 'set shopping delivery address',
                onTap: ()=> Get.to(()=> const UserAddressScreen()),
                ),
                TSettingMenuTiles(
                  icon: Iconsax.shopping_cart,
                  title: 'My Cart',
                  subTitle: 'Add ,remove products and move to checkout',
                  onTap: ()=>Get.to(()=>const CartScreen()),
                ),
                TSettingMenuTiles(
                  icon: Iconsax.bag_tick,
                  title: 'My orders',
                  subTitle: 'In progress and Completed Orders',
                  onTap: ()=>Get.to(()=>const OrderScreen()),
                ),
                TSettingMenuTiles(
                  icon: Iconsax.ticket_discount,
                  title: 'My Coupons',
                  subTitle: 'Discount codes you can use at checkout',
                  onTap: () => Get.to(() => const MyCouponsScreen()),
                ),
                TSettingMenuTiles(
                  icon: Iconsax.notification,
                  title: 'Notifications',
                  subTitle: 'Order updates and email settings',
                  onTap: () => Get.to(() => const NotificationsScreen()),
                ),
                TSettingMenuTiles(
                  icon: Iconsax.security,
                  title: 'Privacy',
                  subTitle: 'How we use and protect your data',
                  onTap: () => THelperFunctions.openWebPage('privacy.html'),
                ),
                TSettingMenuTiles(
                  icon: Iconsax.document_text,
                  title: 'Terms of Use',
                  subTitle: 'The rules for using T-Store',
                  onTap: () => THelperFunctions.openWebPage('terms.html'),
                ),
                TSettingMenuTiles(
                  icon: Iconsax.message_question,
                  title: 'Help & Support',
                  subTitle: 'Questions and answers, contact us',
                  onTap: () => Get.to(() => const HelpSupportScreen()),
                ),
                const  SizedBox(height: TSizes.spaceBtwSections,),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                      onPressed: () => AuthenticationRepository.instance.logOut(),
                      child: const Text('LogOut')),
                ),
                const SizedBox(height: TSizes.spaceBtwItems),
                Text('T-Store v${TTexts.appVersion}', style: Theme.of(context).textTheme.labelSmall),
                const  SizedBox(height: TSizes.spaceBtwSections * 2.5,),
              ],
            ),
            )
          ],
        ),
      ),
    );
  }
}


