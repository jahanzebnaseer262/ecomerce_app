import 'package:e_commerce/data/repositries/products/product_repository.dart';
import 'package:e_commerce/features/shop/models/product_model.dart';
import 'package:e_commerce/utils/popups/loaders.dart';
import 'package:get/get.dart';

/// Products shown on Home, plus helpers used by product screens.
class ProductController extends GetxController {
  static ProductController get instance => Get.find();

  final isLoading = false.obs;
  final featuredProducts = <ProductModel>[].obs;
  final productRepository = Get.put(ProductRepository());

  @override
  void onInit() {
    super.onInit();
    fetchFeaturedProducts();
  }

  ///Load "Popular Products" for Home
  Future<void> fetchFeaturedProducts() async {
    try {
      isLoading.value = true;
      featuredProducts.assignAll(
          await productRepository.getFeaturedProducts(limit: 6));
    } catch (e) {
      TLoaders.errorSnackBar(title: 'oh snap!', message: e.toString().replaceFirst('Exception: ', ''));
    } finally {
      isLoading.value = false;
    }
  }

  ///All products (for "View all")
  Future<List<ProductModel>> fetchAllProducts() =>
      productRepository.getAllProducts();

  ///Price as text, e.g. "19.99"
  static String formatPrice(double price) => price.toStringAsFixed(2);
}
