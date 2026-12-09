import 'package:e_commerce/features/shop/models/product_model.dart';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';

import '../../../utils/constants/size.dart';
import '../../product/cart/product_cart/product_card_vertical.dart';
import '../layouts/grid_layout.dart';

/// A sort menu with a grid of products under it.
class TSortableProducts extends StatefulWidget {
  const TSortableProducts({
    super.key,
    required this.products,
  });

  final List<ProductModel> products;

  @override
  State<TSortableProducts> createState() => _TSortableProductsState();
}

class _TSortableProductsState extends State<TSortableProducts> {
  static const options = [
    'Name',
    'Higher Prices',
    'Lower Prices',
    'Sale',
    'Newest',
    'popularity'
  ];
  String selected = 'popularity';

  List<ProductModel> get sorted {
    final list = [...widget.products];
    switch (selected) {
      case 'Name':
        list.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
      case 'Higher Prices':
        list.sort((a, b) => b.finalPrice.compareTo(a.finalPrice));
      case 'Lower Prices':
        list.sort((a, b) => a.finalPrice.compareTo(b.finalPrice));
      case 'Sale':
        list.sort((a, b) => b.discountPercent.compareTo(a.discountPercent));
      case 'Newest':
        // Products are loaded best rated first; keep the database order reversed
        list.setAll(0, list.reversed.toList());
      default:
        list.sort((a, b) => b.rating.compareTo(a.rating));
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final products = sorted;
    return Column(
      children: [
        DropdownButtonFormField<String>(
            value: selected,
            decoration: const InputDecoration(prefixIcon: Icon(Iconsax.sort)),
            items: options
                .map((option) => DropdownMenuItem(
                value: option,
                child: Text(option)))
                .toList(),
            onChanged: (value) => setState(() => selected = value ?? selected)),
      const  SizedBox(height: TSizes.spaceBtwSections,),
        if (products.isEmpty)
          Padding(
            padding: const EdgeInsets.all(TSizes.defaultSpace),
            child: Text('No products found.', style: Theme.of(context).textTheme.bodyMedium),
          )
        else
        TGridView(
            itemCount: products.length,
            itemBuilder: (context,index){
              return TProductCartVertical(product: products[index]);
            })
      ],
    );
  }
}
