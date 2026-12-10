import 'package:e_commerce/data/repositries/wishlist/wishlist_repository.dart';
import 'package:e_commerce/features/shop/models/product_model.dart';
import 'package:e_commerce/utils/popups/loaders.dart';
import 'package:get/get.dart';

/// The signed-in user's saved products (heart button and Wishlist tab).
class WishlistController extends GetxController {
  /// Created on first use and kept until logout.
  static WishlistController get instance => Get.isRegistered<WishlistController>()
      ? Get.find()
      : Get.put(WishlistController(), permanent: true);

  final repository = WishlistRepository();
  final isLoading = false.obs;

  /// Ids of saved products, for the hearts on product cards.
  final savedIds = <String>{}.obs;

  /// Saved products, for the Wishlist tab.
  final products = <ProductModel>[].obs;

  @override
  void onInit() {
    super.onInit();
    fetchWishlist();
  }

  bool isSaved(String productId) => savedIds.contains(productId);

  Future<void> fetchWishlist() async {
    try {
      isLoading.value = true;
      final saved = await repository.getWishlistProducts();
      products.assignAll(saved);
      savedIds
        ..clear()
        ..addAll(saved.map((p) => p.id));
    } catch (e) {
      TLoaders.errorSnackBar(title: 'oh snap!', message: e.toString().replaceFirst('Exception: ', ''));
    } finally {
      isLoading.value = false;
    }
  }

  /// Save or unsave a product. The heart changes straight away and
  /// changes back if saving fails.
  Future<void> toggle(ProductModel product) async {
    final wasSaved = isSaved(product.id);
    if (wasSaved) {
      savedIds.remove(product.id);
      products.removeWhere((p) => p.id == product.id);
    } else {
      savedIds.add(product.id);
      products.insert(0, product);
    }
    try {
      if (wasSaved) {
        await repository.remove(product.id);
      } else {
        await repository.add(product.id);
        TLoaders.hideSnackBar();
        TLoaders.customToast(message: 'Saved to your wishlist', duration: const Duration(milliseconds: 1200));
      }
    } catch (e) {
      if (wasSaved) {
        savedIds.add(product.id);
        products.insert(0, product);
      } else {
        savedIds.remove(product.id);
        products.removeWhere((p) => p.id == product.id);
      }
      TLoaders.errorSnackBar(title: 'oh snap!', message: e.toString().replaceFirst('Exception: ', ''));
    }
  }
}
