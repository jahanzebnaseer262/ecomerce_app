import 'package:cached_network_image/cached_network_image.dart';
import 'package:e_commerce/features/shop/models/product_model.dart';
import 'package:e_commerce/utils/helpers/helper_functions.dart';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';

import '../../../../../common/custom_shapes/curved_edges/curved_edges_widget.dart';
import '../../../../../common/images/round_image.dart';
import '../../../../../common/widgets/appbar.dart';
import '../../../../../utils/constants/colors.dart';
import '../../../../../utils/constants/size.dart';

/// Large product picture with the other pictures as thumbnails below it.
class TProductImageSlider extends StatefulWidget {
  const TProductImageSlider({
    super.key,
    required this.product,
  });

  final ProductModel product;

  @override
  State<TProductImageSlider> createState() => _TProductImageSliderState();
}

class _TProductImageSliderState extends State<TProductImageSlider> {
  int selected = 0;

  @override
  Widget build(BuildContext context) {
    final darkMode= THelperFunctions.isDarkMode(context);
    final images = widget.product.images;
    final current = images.isEmpty ? '' : images[selected.clamp(0, images.length - 1)];
    return TCurvedEdgesWidget(
        child: Container(
          color: darkMode? TColors.darkGrey : TColors.white,
          child: Stack(
            children: [
              //Main picture
              SizedBox(
                  height: 400,
                  child: Padding(
                    padding: const EdgeInsets.all(TSizes.productImageRadius*2),
                    child: Center(
                      child: current.isEmpty
                          ? const Icon(Icons.image_not_supported_outlined, size: 64)
                          : CachedNetworkImage(
                              imageUrl: current,
                              fit: BoxFit.contain,
                              placeholder: (_, __) => const CircularProgressIndicator(),
                              errorWidget: (_, __, ___) => const Icon(Icons.image_not_supported_outlined, size: 64),
                            ),
                    ),
                  )),
              //Thumbnails (only when there is more than one picture)
              if (images.length > 1)
              Positioned(
                right: 0,
                left: TSizes.defaultSpace,
                bottom: 30,
                child: SizedBox(
                  height: 80,
                  child: ListView.separated(
                      shrinkWrap: true,
                      scrollDirection: Axis.horizontal,
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemBuilder: (_,index){
                        return  TRoundedImage(
                            width: 80,
                            isNetworkImage: true,
                            backgroundColor: darkMode? TColors.dark : TColors.white,
                            border: Border.all(color: index == selected ? TColors.primary : Colors.transparent),
                            padding: const EdgeInsets.all(TSizes.sm),
                            onPressed: () => setState(() => selected = index),
                            imageUrl: images[index]);
                      },
                      separatorBuilder: (_,__){
                        return const SizedBox(width: TSizes.spaceBtwItems,);
                      },
                      itemCount: images.length),
                ),
              ),
              TAppBar(
                showBackArrow: true,
                actions: [
                  IconButton(
                      onPressed: (){},
                      icon: const Icon(Iconsax.heart,color: Colors.red,))
                ],
              )
            ],
          ),
        )
    );
  }
}
