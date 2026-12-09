import 'package:e_commerce/data/repositries/categories/category_repository.dart';
import 'package:e_commerce/data/repositries/products/product_repository.dart';
import 'package:e_commerce/features/shop/models/category_model.dart';
import 'package:e_commerce/features/shop/models/product_model.dart';
import 'package:e_commerce/utils/popups/loaders.dart';
import 'package:get/get.dart';

class CategoryController extends GetxController {
  static CategoryController get instance => Get.find();
  RxBool isLoading = false.obs;
  final _categoryRepository = Get.put(CategoryRepository());
  RxList<CategoryModel> allCategories = <CategoryModel>[].obs;
  RxList<CategoryModel> featuredCategories = <CategoryModel>[].obs;

  @override
  void onInit() {
    super.onInit();
    fetchCategories();
  }


  Future<void> fetchCategories() async {
    try {
//show loader while loading categories
      isLoading.value = true;

      //fetch categories form data source
      final categories = await _categoryRepository.getAllCategories();

      //update the categories list
      allCategories.assignAll(categories);

      //filter featured main categories (Home row and Store tabs)
      featuredCategories.assignAll(
          allCategories.where((category) => category.isFeatured &&
              category.parentId.isEmpty).toList()
            ..sort((a, b) => a.name.compareTo(b.name)));

    } catch (e) {
      TLoaders.errorSnackBar(title: 'oh snap!', message: e.toString());
    } finally {
      //hide the loader
      isLoading.value = false;
    }
  }

  ///Sub-categories of a main category, e.g. Electronics -> Smartphones, Laptops
  List<CategoryModel> getSubCategories(String categoryId) => allCategories
      .where((c) => c.parentId == categoryId)
      .toList()
    ..sort((a, b) => a.name.compareTo(b.name));

  ///A category plus all its sub-categories (products can be in either)
  List<String> categoryIdsWithChildren(String categoryId) =>
      [categoryId, ...getSubCategories(categoryId).map((c) => c.id)];

  ///Products of a category and its sub-categories
  Future<List<ProductModel>> getCategoryProducts(String categoryId,
          {int limit = 200}) =>
      Get.put(ProductRepository())
          .getProductsForCategories(categoryIdsWithChildren(categoryId), limit: limit);
}