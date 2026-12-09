import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';

import '../../../../../utils/constants/size.dart';
class TRattingShare extends StatelessWidget {
  const TRattingShare({
    super.key,
    this.rating = 0,
    this.reviewsCount = 0,
  });

  final double rating;
  final int reviewsCount;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        //Ratting
        Row(
          children: [
           const Icon(Iconsax.star5, color: Colors.amber, size: 24,),
       const     SizedBox(width: TSizes.spaceBtwItems/2,),
            Text.rich(
                TextSpan(
                    children: [
                      TextSpan(text: rating.toStringAsFixed(1),style: Theme.of(context).textTheme.bodyLarge ),
                      TextSpan(text: ' ($reviewsCount)')
                    ]
                )
            ),

          ],
        ),
        //sHARE Button
        IconButton(onPressed: (){},
            icon: const Icon(Iconsax.share, size: TSizes.iconMd,)
        )
      ],
    );
  }
}
