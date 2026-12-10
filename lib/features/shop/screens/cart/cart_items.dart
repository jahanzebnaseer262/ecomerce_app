import 'package:e_commerce/features/shop/controllers/cart_controller.dart';
import 'package:e_commerce/features/shop/controllers/product_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../common/product/cart/add_remove_button.dart';
import '../../../../common/product/cart/product_cart/cart_item.dart';
import '../../../../common/widgets/texts/product_price.dart';
import '../../../../utils/constants/size.dart';

/// The items in the cart. On the cart screen they get - / + buttons;
/// at checkout ([addShowRemoveButton] false) they show "2 x $10.00".
class CartItems extends StatelessWidget {
  const CartItems({super.key,
    this.addShowRemoveButton=true
  });
  final bool addShowRemoveButton;

  @override
  Widget build(BuildContext context) {
    final cart = CartController.instance;
    return Obx(
      () => ListView.separated(
          physics: const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          itemBuilder: (_,index){
            final item = cart.items[index];
            return Column(
              children: [
                 TCartItem(
                   title: item.product.title,
                   image: item.product.thumbnail,
                   brandName: item.product.brand?.name,
                   attributes: item.attributes,
                 ),
           const SizedBox(height: TSizes.spaceBtwItems / 2,),
                 Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const SizedBox(width: 70,),
                        //Add Remove Button
                        if (addShowRemoveButton)
                          TProductAddRemoveButton(
                            quantity: item.quantity,
                            onAdd: () => cart.increase(item),
                            onRemove: () => cart.decrease(item),
                          )
                        else
                          Text('${item.quantity} x \$${ProductController.formatPrice(item.unitPrice)}',
                              style: Theme.of(context).textTheme.bodyMedium),
                      ],
                    ),
                    TProductPriceText(price: ProductController.formatPrice(item.lineTotal)),
                  ],
                )
              ],
            );
          },
          separatorBuilder: (_,__){
            return  const SizedBox(height: TSizes.spaceBtwSections,);
          },
          itemCount: cart.items.length),
    );
  }
}
