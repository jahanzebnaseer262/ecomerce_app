import 'package:e_commerce/common/widgets/appbar.dart';
import 'package:e_commerce/data/repositries/products/product_repository.dart';
import 'package:e_commerce/features/shop/models/product_model.dart';
import 'package:e_commerce/features/shop/screens/prduct_details/widgets/user_review_card.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../../utils/constants/size.dart';
import '../products/product_indicator.dart';
import 'overall_product_ratting.dart';

class ProductReviews extends StatelessWidget {
  const ProductReviews({super.key, required this.product});

  final ProductModel product;

  @override
  Widget build(BuildContext context) {
    final future = Get.put(ProductRepository()).getReviews(product.id);
    return Scaffold(
      appBar: const TAppBar(
        title: Text('Reviews and Ratings'),
        showBackArrow: true,
      ),
      //Body
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(TSizes.defaultSpace),
          child: FutureBuilder<List<ProductReviewModel>>(
            future: future,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Text(snapshot.error.toString().replaceFirst('Exception: ', ''));
              }
              final reviews = snapshot.data ?? [];
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                      'Ratings and reviews are from customers who bought this product.'),
                  const SizedBox(
                    height: TSizes.spaceBtwItems,
                  ),

                  //overall product ratings
                  OverAllProductRating(rating: product.rating, reviews: reviews),
                  TRatingBarIndicator(
                    rating: product.rating,
                  ),
                  Text('${reviews.length} reviews', style: Theme.of(context).textTheme.bodySmall,),
                  const  SizedBox(height: TSizes.spaceBtwSections,),
                  //UserReview List
                  if (reviews.isEmpty)
                    const Text('No reviews yet.')
                  else
                    for (final review in reviews) ...[
                      UserReviewCard(review: review),
                      const SizedBox(height: TSizes.spaceBtwSections),
                    ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
