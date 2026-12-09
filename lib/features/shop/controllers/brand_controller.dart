import 'package:e_commerce/data/repositries/brands/brand_repository.dart';
import 'package:e_commerce/data/repositries/products/product_repository.dart';
import 'package:e_commerce/features/shop/models/brand_model.dart';
import 'package:e_commerce/features/shop/models/product_model.dart';
import 'package:e_commerce/utils/popups/loaders.dart';
import 'package:get/get.dart';

/// Brands for the Store, All Brands and brand pages.
class BrandController extends GetxController {
  static BrandController get instance => Get.find();

  final isLoading = false.obs;
  final allBrands = <BrandModel>[].obs;
  final featuredBrands = <BrandModel>[].obs;
  final brandRepository = Get.put(BrandRepository());
  final productRepository = Get.put(ProductRepository());

  @override
  void onInit() {
    super.onInit();
    fetchBrands();
  }

  Future<void> fetchBrands() async {
    try {
      isLoading.value = true;
      final brands = await brandRepository.getAllBrands();
      allBrands.assignAll(brands);

      // Featured brands first; fill up to 4 with the biggest brands
      final featured = brands.where((b) => b.isFeatured).toList();
      for (final b in brands) {
        if (featured.length >= 4) break;
        if (!featured.contains(b)) featured.add(b);
      }
      featuredBrands.assignAll(featured.take(4));
    } catch (e) {
      TLoaders.errorSnackBar(title: 'oh snap!', message: e.toString().replaceFirst('Exception: ', ''));
    } finally {
      isLoading.value = false;
    }
  }

  ///Products of one brand (brand page)
  Future<List<ProductModel>> getBrandProducts(String brandId) =>
      productRepository.getProductsForBrand(brandId);
}
