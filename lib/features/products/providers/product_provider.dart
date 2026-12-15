import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_service.dart';
import '../models/product_model.dart';
import '../models/category_model.dart';
import '../repositories/product_repository.dart';
import '../repositories/category_repository.dart';

// ==============================================================================
// REPOSITORY PROVIDERS
// ==============================================================================

/// Product repository provider
final productRepositoryProvider = FutureProvider<ProductRepository>((ref) async {
  final db = await DatabaseService().database;
  return ProductRepository(db);
});

/// Category repository provider
final categoryRepositoryProvider = FutureProvider<CategoryRepository>((ref) async {
  final db = await DatabaseService().database;
  return CategoryRepository(db);
});

// ==============================================================================
// PRODUCT PROVIDERS
// ==============================================================================

/// Search query state for products
final productSearchQueryProvider = StateProvider<String>((ref) => '');

/// All active products provider
final allProductsProvider = FutureProvider<List<Product>>((ref) async {
  final repo = await ref.watch(productRepositoryProvider.future);
  return repo.getAllActiveProducts();
});

/// Search products provider (reactive based on search query)
final searchProductsProvider = FutureProvider<List<Product>>((ref) async {
  final query = ref.watch(productSearchQueryProvider);
  final repo = await ref.watch(productRepositoryProvider.future);
  
  if (query.isEmpty) {
    return repo.getAllActiveProducts();
  }
  return repo.searchProducts(query);
});

/// Products by category provider
final productsByCategoryProvider = FutureProvider.family<List<Product>, String>((ref, categoryId) async {
  final repo = await ref.watch(productRepositoryProvider.future);
  return repo.getProductsByCategory(categoryId);
});

/// Low stock products provider
final lowStockProductsProvider = FutureProvider<List<Product>>((ref) async {
  final repo = await ref.watch(productRepositoryProvider.future);
  return repo.getLowStockProducts();
});

/// Out of stock products provider
final outOfStockProductsProvider = FutureProvider<List<Product>>((ref) async {
  final repo = await ref.watch(productRepositoryProvider.future);
  return repo.getOutOfStockProducts();
});

/// Single product provider
final singleProductProvider = FutureProvider.family<Product?, String>((ref, productId) async {
  final repo = await ref.watch(productRepositoryProvider.future);
  return repo.getProduct(productId);
});

/// Product count provider
final productCountProvider = FutureProvider<int>((ref) async {
  final repo = await ref.watch(productRepositoryProvider.future);
  return repo.getProductCount();
});

/// Total inventory value provider
final totalInventoryValueProvider = FutureProvider<double>((ref) async {
  final repo = await ref.watch(productRepositoryProvider.future);
  return repo.getTotalInventoryValue();
});

/// Total inventory cost provider
final totalInventoryCostProvider = FutureProvider<double>((ref) async {
  final repo = await ref.watch(productRepositoryProvider.future);
  return repo.getTotalInventoryCost();
});

// ==============================================================================
// CATEGORY PROVIDERS
// ==============================================================================

/// Search query state for categories
final categorySearchQueryProvider = StateProvider<String>((ref) => '');

/// All categories provider
final allCategoriesProvider = FutureProvider<List<Category>>((ref) async {
  final repo = await ref.watch(categoryRepositoryProvider.future);
  return repo.getAllCategories();
});

/// Search categories provider (reactive based on search query)
final searchCategoriesProvider = FutureProvider<List<Category>>((ref) async {
  final query = ref.watch(categorySearchQueryProvider);
  final repo = await ref.watch(categoryRepositoryProvider.future);
  
  if (query.isEmpty) {
    return repo.getAllCategories();
  }
  return repo.searchCategories(query);
});

/// Single category provider
final singleCategoryProvider = FutureProvider.family<Category?, String>((ref, categoryId) async {
  final repo = await ref.watch(categoryRepositoryProvider.future);
  return repo.getCategory(categoryId);
});

/// Category count provider
final categoryCountProvider = FutureProvider<int>((ref) async {
  final repo = await ref.watch(categoryRepositoryProvider.future);
  return repo.getCategoryCount();
});

// ==============================================================================
// INVALIDATION HELPERS
// ==============================================================================

/// Helper to refresh product data
extension ProductRefresh on WidgetRef {
  Future<void> refreshProducts() async {
    invalidate(allProductsProvider);
    invalidate(searchProductsProvider);
    invalidate(lowStockProductsProvider);
    invalidate(outOfStockProductsProvider);
    invalidate(productCountProvider);
    invalidate(totalInventoryValueProvider);
    invalidate(totalInventoryCostProvider);
  }

  Future<void> refreshProductsByCategory(String categoryId) async {
    invalidate(productsByCategoryProvider(categoryId));
  }

  Future<void> refreshSingleProduct(String productId) async {
    invalidate(singleProductProvider(productId));
  }
}

/// Helper to refresh category data
extension CategoryRefresh on WidgetRef {
  Future<void> refreshCategories() async {
    invalidate(allCategoriesProvider);
    invalidate(searchCategoriesProvider);
    invalidate(categoryCountProvider);
  }

  Future<void> refreshSingleCategory(String categoryId) async {
    invalidate(singleCategoryProvider(categoryId));
  }
}
