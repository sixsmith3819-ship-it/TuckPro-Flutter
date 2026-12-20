import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_service.dart';
import '../../products/models/product_model.dart';
import '../../products/providers/product_provider.dart';
import '../models/sale_model.dart';
import '../repositories/sale_repository.dart';

// ==============================================================================
// REPOSITORY
// ==============================================================================

final saleRepositoryProvider = FutureProvider<SaleRepository>((ref) async {
  await DatabaseService.instance.database;
  return SaleRepository(DatabaseService.instance);
});

// ==============================================================================
// SALES READ PROVIDERS
// ==============================================================================

final allSalesProvider = FutureProvider<List<Sale>>((ref) async {
  final repo = await ref.watch(saleRepositoryProvider.future);
  return repo.getAllSales();
});

final salesCountProvider = FutureProvider<int>((ref) async {
  final repo = await ref.watch(saleRepositoryProvider.future);
  return repo.getSalesCount();
});

final totalRevenueProvider = FutureProvider<double>((ref) async {
  final repo = await ref.watch(saleRepositoryProvider.future);
  return repo.getTotalRevenue();
});

final todaySalesStatsProvider = FutureProvider<Map<String, dynamic>>(
  (ref) async {
    final repo = await ref.watch(saleRepositoryProvider.future);
    return repo.getTodayStats();
  },
);

// ==============================================================================
// SHOPPING CART
// ==============================================================================

/// A product held in the cart with the chosen quantity
class CartItem {
  final Product product;
  final double quantity;

  const CartItem({required this.product, required this.quantity});

  double get subtotal => product.sellingPrice * quantity;

  CartItem copyWith({Product? product, double? quantity}) => CartItem(
        product: product ?? this.product,
        quantity: quantity ?? this.quantity,
      );
}

/// Cart state: add/remove items, validate quantities against available stock
class CartNotifier extends StateNotifier<List<CartItem>> {
  CartNotifier() : super(const []);

  /// Quantity currently in the cart for a product
  double _qtyInCart(String productId) => state
      .where((i) => i.product.id == productId)
      .fold(0, (sum, i) => sum + i.quantity);

  /// Add one unit of [product]. Returns an error message or null on success.
  String? addItem(Product product) {
    if (product.quantity <= 0) {
      return '${product.name} is out of stock';
    }
    final inCart = _qtyInCart(product.id);
    if (inCart + 1 > product.quantity) {
      return 'Only ${product.quantity.toStringAsFixed(0)} '
          '${product.name} available';
    }

    final existingIndex =
        state.indexWhere((i) => i.product.id == product.id);
    if (existingIndex >= 0) {
      final updated = [...state];
      updated[existingIndex] =
          updated[existingIndex].copyWith(quantity: inCart + 1);
      state = updated;
    } else {
      state = [...state, CartItem(product: product, quantity: 1)];
    }
    return null;
  }

  /// Set an exact quantity for a product already in the cart.
  /// Returns an error message or null on success.
  String? setQuantity(Product product, double quantity) {
    if (quantity <= 0) {
      removeItem(product.id);
      return null;
    }
    if (quantity > product.quantity) {
      state = [
        for (final item in state)
          if (item.product.id == product.id)
            item.copyWith(quantity: product.quantity)
          else
            item
      ];
      return 'Only ${product.quantity.toStringAsFixed(0)} '
          '${product.name} available';
    }

    state = [
      for (final item in state)
        if (item.product.id == product.id)
          item.copyWith(quantity: quantity)
        else
          item
    ];
    return null;
  }

  void removeItem(String productId) {
    state = state.where((i) => i.product.id != productId).toList();
  }

  void clear() => state = const [];
}

final cartProvider =
    StateNotifierProvider<CartNotifier, List<CartItem>>((ref) {
  return CartNotifier();
});

/// Number of distinct products in the cart
final cartDistinctCountProvider = Provider<int>((ref) {
  return ref.watch(cartProvider).length;
});

/// Total number of units in the cart
final cartUnitCountProvider = Provider<double>((ref) {
  return ref
      .watch(cartProvider)
      .fold(0, (sum, item) => sum + item.quantity);
});

/// Cart subtotal in currency units
final cartSubtotalProvider = Provider<double>((ref) {
  return ref.watch(cartProvider).fold(0, (sum, item) => sum + item.subtotal);
});

// ==============================================================================
// CHECKOUT STATE
// ==============================================================================

final selectedPaymentMethodProvider =
    StateProvider<PaymentMethod>((ref) => PaymentMethod.cash);

// ==============================================================================
// INVALIDATION HELPERS
// ==============================================================================

extension SaleRefresh on WidgetRef {
  /// Refresh sales history and statistics
  void refreshSales() {
    invalidate(allSalesProvider);
    invalidate(salesCountProvider);
    invalidate(totalRevenueProvider);
    invalidate(todaySalesStatsProvider);
  }

  /// Refresh product/stock data after a completed sale
  void refreshProductsAfterSale() {
    invalidate(allProductsProvider);
    invalidate(searchProductsProvider);
    invalidate(lowStockProductsProvider);
    invalidate(outOfStockProductsProvider);
  }
}
