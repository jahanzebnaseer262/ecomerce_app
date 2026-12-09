import 'package:e_commerce/features/shop/models/product_model.dart';
import 'package:e_commerce/features/shop/screens/prduct_details/widgets/progress_indicator.dart';
import 'package:flutter/material.dart';

/// Big average rating with a bar for each star level (5 to 1).
class OverAllProductRating extends StatelessWidget {
  const OverAllProductRating({
    super.key,
    required this.rating,
    this.reviews = const [],
  });

  final double rating;
  final List<ProductReviewModel> reviews;

  /// Share of reviews with the given number of stars (0 to 1).
  double share(int stars) => reviews.isEmpty
      ? 0
      : reviews.where((r) => r.rating == stars).length / reviews.length;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
            flex: 3,
            child: Text(rating.toStringAsFixed(1),
                style: Theme.of(context).textTheme.displayLarge)),
        Expanded(
          flex: 7,
          child: Column(
            children: [
              for (var stars = 5; stars >= 1; stars--)
                TRattingProgressIndicator(text: '$stars', value: share(stars)),
            ],
          ),
        )
      ],
    );
  }
}
