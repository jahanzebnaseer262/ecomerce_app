import 'package:e_commerce/features/shop/models/brand_model.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Reads brands from Supabase (read-only for the app).
class BrandRepository extends GetxController {
  static BrandRepository get instance => Get.find();

  final supaBase = Supabase.instance.client;

  ///All brands with their number of products, biggest first
  Future<List<BrandModel>> getAllBrands() async {
    try {
      final rows = await supaBase
          .from('brands')
          .select('*, products(count)')
          .order('name');
      final brands = rows
          .whereType<Map<String, dynamic>>()
          .map(BrandModel.fromJson)
          .where((b) => b.productsCount > 0)
          .toList()
        ..sort((a, b) => b.productsCount.compareTo(a.productsCount));
      return brands;
    } catch (e) {
      throw Exception('Could not load brands. Please try again.');
    }
  }
}
