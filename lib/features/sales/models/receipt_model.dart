import 'sale_model.dart';

/// A receipt represents a formatted view of a sale for printing or preview
class Receipt {
  final Sale sale;
  final List<ReceiptLineItem> lineItems;
  final String businessName;
  final String? businessPhone;
  final String? businessAddress;
  final String currencySymbol;
  final double taxPercentage;

  Receipt({
    required this.sale,
    required this.lineItems,
    required this.businessName,
    this.businessPhone,
    this.businessAddress,
    this.currencySymbol = '\$',
    this.taxPercentage = 0,
  });

  /// Total items in receipt
  int get itemCount => lineItems.length;

  /// Sum of all line subtotals
  double get subtotal => lineItems.fold(0, (sum, item) => sum + item.subtotal);

  /// Calculated tax amount
  double get taxAmount => subtotal * (taxPercentage / 100);

  /// Total after tax (should match sale.totalAmount for most cases)
  double get totalAfterTax => subtotal + taxAmount;

  /// Total profit/margin from the sale
  double get totalProfit => lineItems.fold(
    0,
    (sum, item) => sum + item.profit,
  );

  /// Profit margin percentage
  double get profitMarginPercent {
    if (subtotal <= 0) return 0;
    return (totalProfit / subtotal) * 100;
  }
}

/// A line item within a receipt (enriched from SaleItem)
class ReceiptLineItem {
  final String productId;
  final String productName;
  final double quantity;
  final double unitPrice;
  final double subtotal;
  final double costPriceAtSale;

  ReceiptLineItem({
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.unitPrice,
    required this.subtotal,
    required this.costPriceAtSale,
  });

  /// Profit on this line item
  double get profit => (unitPrice - costPriceAtSale) * quantity;

  /// Profit margin percentage for this item
  double get profitMarginPercent {
    if (unitPrice <= 0) return 0;
    return ((unitPrice - costPriceAtSale) / unitPrice) * 100;
  }

  /// Create from SaleItem with product name
  static ReceiptLineItem fromSaleItem(
    SaleItem item,
    String productName,
  ) {
    return ReceiptLineItem(
      productId: item.productId,
      productName: productName,
      quantity: item.quantity,
      unitPrice: item.unitPrice,
      subtotal: item.subtotal,
      costPriceAtSale: item.costPriceAtSale,
    );
  }
}
