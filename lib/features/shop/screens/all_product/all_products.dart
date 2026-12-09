import 'package:e_commerce/common/widgets/appbar.dart';
import 'package:e_commerce/features/shop/controllers/product_controller.dart';
import 'package:e_commerce/features/shop/models/product_model.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../common/widgets/sort/sort.dart';
import '../../../../utils/constants/size.dart';

class AllProducts extends StatelessWidget {
  const AllProducts({super.key, this.title = 'Popular Products', this.futureProducts});

  final String title;

  /// Products to show; all products when not given.
  final Future<List<ProductModel>>? futureProducts;

  @override
  Widget build(BuildContext context) {
    final future = futureProducts ?? Get.put(ProductController()).fetchAllProducts();
    return Scaffold(
      appBar: TAppBar(
        title: Text(title),
        showBackArrow: true,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(TSizes.defaultSpace),
          child: TProductsFutureBuilder(
            future: future,
            builder: (products) => TSortableProducts(products: products),
          ),
        ),
      ),
    );
  }
}

/// Shows a spinner while products load, an error message if loading
/// fails, and otherwise builds [builder] with the products.
class TProductsFutureBuilder extends StatelessWidget {
  const TProductsFutureBuilder({super.key, required this.future, required this.builder});

  final Future<List<ProductModel>> future;
  final Widget Function(List<ProductModel> products) builder;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ProductModel>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(TSizes.defaultSpace),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return Padding(
            padding: const EdgeInsets.all(TSizes.defaultSpace),
            child: Center(
              child: Text(
                snapshot.error.toString().replaceFirst('Exception: ', ''),
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        return builder(snapshot.data ?? []);
      },
    );
  }
}
