import 'package:e_commerce/features/shop/models/product_model.dart';
import 'package:e_commerce/features/shop/screens/prduct_details/products/product_indicator.dart';
import 'package:e_commerce/utils/constants/colors.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:readmore/readmore.dart';

import '../../../../../utils/constants/size.dart';

/// One customer review: name, stars, date and comment.
class UserReviewCard extends StatelessWidget {
  const UserReviewCard({super.key, required this.review});

  final ProductReviewModel review;

  @override
  Widget build(BuildContext context) {
    final name = review.reviewerName.isEmpty ? 'Customer' : review.reviewerName;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            // First letter of the reviewer's name
            CircleAvatar(
              backgroundColor: TColors.primary,
              child: Text(name[0].toUpperCase(),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
            const   SizedBox(width: TSizes.spaceBtwItems,),
            Expanded(child: Text(name, style: Theme.of(context).textTheme.titleLarge,)),
          ],
        ),
        const   SizedBox(height: TSizes.spaceBtwItems / 2,),
        Row(
          children: [
            TRatingBarIndicator(rating: review.rating.toDouble()),
          const  SizedBox(width: TSizes.spaceBtwItems,),
            if (review.date != null)
              Text(DateFormat('dd MMM, yyyy').format(review.date!.toLocal()), style: Theme.of(context).textTheme.bodyMedium,)
          ],
        ),
      const  SizedBox(height: TSizes.spaceBtwItems,),
      ReadMoreText(
          review.comment,
          trimLines: 2,
          trimMode: TrimMode.Line,
          trimExpandedText: ' show less',
          trimCollapsedText: ' show more',
        moreStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: TColors.primary),
      lessStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: TColors.primary),
        ),
      ],
    );
  }
}
