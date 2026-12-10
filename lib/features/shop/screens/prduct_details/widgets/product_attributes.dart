import 'package:get/get.dart';
import 'package:e_commerce/features/shop/controllers/reservation_controller.dart';
import 'package:e_commerce/common/custom_shapes/containers/circular_container.dart';
import 'package:e_commerce/common/widgets/texts/product_price.dart';
import 'package:e_commerce/common/widgets/texts/product_title_texts.dart';
import 'package:e_commerce/common/widgets/texts/section_heading.dart';
import 'package:e_commerce/features/shop/controllers/product_controller.dart';
import 'package:e_commerce/features/shop/models/product_model.dart';
import 'package:e_commerce/utils/helpers/helper_functions.dart';
import 'package:flutter/material.dart';

import '../../../../../common/chips/TChoiceChips.dart';
import '../../../../../utils/constants/colors.dart';
import '../../../../../utils/constants/size.dart';

/// Product options (e.g. sizes). Picking one shows its price and stock.
class TProductAttributes extends StatefulWidget {
  const TProductAttributes({super.key, required this.product, this.onChanged});

  final ProductModel product;

  /// Called with the chosen size (or null when none is fully chosen).
  final ValueChanged<ProductVariationModel?>? onChanged;

  @override
  State<TProductAttributes> createState() => _TProductAttributesState();
}

class _TProductAttributesState extends State<TProductAttributes> {
  /// Chosen value per option, e.g. {'Size': '42'}
  final Map<String, String> selected = {};

  ProductVariationModel? get selectedVariation {
    if (selected.length != widget.product.attributeNames.length) return null;
    for (final v in widget.product.variations) {
      if (selected.entries.every((e) => v.attributes[e.key] == e.value)) return v;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final darkMode= THelperFunctions.isDarkMode(context);
    final product = widget.product;
    final variation = selectedVariation;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        //Selected option: price and stock
        if (variation != null) ...[
        TCircularContainer(
backGroundColor: darkMode ? TColors.darkerGrey :TColors.grey,
          radius: TSizes.md,
          padding:const EdgeInsets.all(TSizes.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              //Title, price and stock status
              Row(
                children: [
           const      TSectionHeading(
                   text: 'Variation', showActionButton: false,),
            const      SizedBox(width: TSizes.spaceBtwItems,),
             const     ProductTitle(title: 'Price:', smallSize: true,),
             const     SizedBox(width: TSizes.spaceBtwItems / 2,),
                  if (variation.salePrice != null) ...[
                      Text('\$${ProductController.formatPrice(variation.price)}',
                      style: Theme.of(context).textTheme.titleSmall!.apply(decoration:TextDecoration.lineThrough ),
                      ),
                const      SizedBox(width: TSizes.spaceBtwItems,),
                  ],
                  TProductPriceText(price: ProductController.formatPrice(variation.salePrice ?? variation.price))
                ],
              ),
              Row(
                children: [
                const  ProductTitle(title: 'Stock:', smallSize: true,),
                const  SizedBox(width: TSizes.spaceBtwItems / 2,),
                  Obx(() {
                    final heldUntil = ReservationController.instance.availableAt(product.id, variation.id);
                    final reserved = variation.stock <= 0 && heldUntil != null;
                    return Text(
                      variation.stock > 0 ? 'In Stock (${variation.stock})' : reserved ? 'Reserved' : 'Out of Stock',
                      style: Theme.of(context).textTheme.titleMedium!.apply(color: reserved ? Colors.orange : null),
                    );
                  })
                ],
              ),
            ],
          ),
        ),
     const   SizedBox(height: TSizes.spaceBtwItems,),
        ],
        //One row of chips per option (e.g. Size)
        for (final name in product.attributeNames)
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TSectionHeading(text: name, showActionButton: false),
            const SizedBox(height: TSizes.spaceBtwItems/2,),
            Wrap(
              spacing: 8,
              children: [
                for (final value in product.attributeValues(name))
                  TChoiceChip(
                    text: value,
                    selected: selected[name] == value,
                    onSelected: (on) {
                      setState(() {
                        if (on) {
                          selected[name] = value;
                        } else {
                          selected.remove(name);
                        }
                      });
                      widget.onChanged?.call(selectedVariation);
                    },
                  ),
              ],
            )
          ],
        )
      ],
    );
  }
}
