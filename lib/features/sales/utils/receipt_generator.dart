import 'package:intl/intl.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import '../models/receipt_model.dart';

/// Generates professional PDF receipts from Receipt data
class ReceiptGenerator {
  /// Generate a PDF document for a receipt
  static pw.Document generateReceiptPdf(Receipt receipt) {
    final doc = pw.Document();

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(20),
        build: (context) => _buildReceiptContent(receipt),
      ),
    );

    return doc;
  }

  /// Generate a thermal receipt PDF (80mm width, continuous length)
  static pw.Document generateThermalReceiptPdf(Receipt receipt) {
    final doc = pw.Document();

    // 80mm thermal paper width in points (80mm ≈ 227 points)
    const thermalWidth = 80 * 72 / 25.4; // 80mm to points

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat(thermalWidth, 1000), // Continuous
        margin: const pw.EdgeInsets.all(8),
        build: (context) => _buildThermalReceiptContent(receipt),
      ),
    );

    return doc;
  }

  /// Build receipt content for standard A4 format
  static pw.Widget _buildReceiptContent(Receipt receipt) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        // Header
        pw.Center(
          child: pw.Text(
            receipt.businessName,
            style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
          ),
        ),
        pw.SizedBox(height: 4),
        if (receipt.businessAddress != null)
          pw.Center(
            child: pw.Text(
              receipt.businessAddress!,
              style: const pw.TextStyle(fontSize: 9),
            ),
          ),
        if (receipt.businessPhone != null)
          pw.Center(
            child: pw.Text(
              'Phone: ${receipt.businessPhone!}',
              style: const pw.TextStyle(fontSize: 9),
            ),
          ),
        pw.SizedBox(height: 10),

        // Receipt metadata
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('Receipt ID:', style: const pw.TextStyle(fontSize: 9)),
                pw.Text(receipt.sale.id.substring(0, 8),
                    style: pw.TextStyle(
                      fontSize: 9,
                      fontWeight: pw.FontWeight.bold,
                    )),
              ],
            ),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(_formatDate(receipt.sale.createdAt),
                    style: const pw.TextStyle(fontSize: 9)),
                pw.Text(_formatTime(receipt.sale.createdAt),
                    style: const pw.TextStyle(fontSize: 9)),
              ],
            ),
          ],
        ),
        pw.SizedBox(height: 10),

        // Line items table
        pw.Table(
          border: pw.TableBorder.all(width: 0.5),
          columnWidths: {
            0: const pw.FlexColumnWidth(4), // Product
            1: const pw.FlexColumnWidth(1), // Qty
            2: const pw.FlexColumnWidth(2), // Price
            3: const pw.FlexColumnWidth(2), // Subtotal
          },
          children: [
            // Header row
            pw.TableRow(
              decoration: pw.BoxDecoration(color: PdfColors.grey300),
              children: [
                pw.Padding(
                  padding: const pw.EdgeInsets.all(4),
                  child: pw.Text('Item',
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9)),
                ),
                pw.Padding(
                  padding: const pw.EdgeInsets.all(4),
                  child: pw.Text('Qty',
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9)),
                ),
                pw.Padding(
                  padding: const pw.EdgeInsets.all(4),
                  child: pw.Text('Price',
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9)),
                ),
                pw.Padding(
                  padding: const pw.EdgeInsets.all(4),
                  child: pw.Text('Total',
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9)),
                ),
              ],
            ),
            // Item rows
            ...receipt.lineItems.map((item) => pw.TableRow(
              children: [
                pw.Padding(
                  padding: const pw.EdgeInsets.all(4),
                  child: pw.Text(item.productName,
                      maxLines: 2, style: const pw.TextStyle(fontSize: 8)),
                ),
                pw.Padding(
                  padding: const pw.EdgeInsets.all(4),
                  child: pw.Text(
                    item.quantity.toStringAsFixed(0),
                    textAlign: pw.TextAlign.center,
                    style: const pw.TextStyle(fontSize: 8),
                  ),
                ),
                pw.Padding(
                  padding: const pw.EdgeInsets.all(4),
                  child: pw.Text(
                    '${receipt.currencySymbol}${item.unitPrice.toStringAsFixed(2)}',
                    textAlign: pw.TextAlign.right,
                    style: const pw.TextStyle(fontSize: 8),
                  ),
                ),
                pw.Padding(
                  padding: const pw.EdgeInsets.all(4),
                  child: pw.Text(
                    '${receipt.currencySymbol}${item.subtotal.toStringAsFixed(2)}',
                    textAlign: pw.TextAlign.right,
                    style: const pw.TextStyle(fontSize: 8),
                  ),
                ),
              ],
            )),
          ],
        ),
        pw.SizedBox(height: 10),

        // Totals section
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.end,
              children: [
                pw.Text('Subtotal:', style: const pw.TextStyle(fontSize: 10)),
                pw.SizedBox(width: 10),
                pw.Text(
                  '${receipt.currencySymbol}${receipt.subtotal.toStringAsFixed(2)}',
                  style: const pw.TextStyle(fontSize: 10),
                ),
              ],
            ),
            if (receipt.taxPercentage > 0)
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.end,
                children: [
                  pw.Text('Tax (${receipt.taxPercentage.toStringAsFixed(1)}%):',
                      style: const pw.TextStyle(fontSize: 10)),
                  pw.SizedBox(width: 10),
                  pw.Text(
                    '${receipt.currencySymbol}${receipt.taxAmount.toStringAsFixed(2)}',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                ],
              ),
            pw.SizedBox(height: 4),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.end,
              children: [
                pw.Text('Total:',
                    style: pw.TextStyle(
                      fontSize: 12,
                      fontWeight: pw.FontWeight.bold,
                    )),
                pw.SizedBox(width: 10),
                pw.Text(
                  '${receipt.currencySymbol}${receipt.sale.totalAmount.toStringAsFixed(2)}',
                  style: pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 4),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.end,
              children: [
                pw.Text('Profit:',
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.green,
                    )),
                pw.SizedBox(width: 10),
                pw.Text(
                  '${receipt.currencySymbol}${receipt.totalProfit.toStringAsFixed(2)}',
                  style: pw.TextStyle(
                    fontSize: 10,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.green,
                  ),
                ),
              ],
            ),
          ],
        ),
        pw.SizedBox(height: 10),

        // Payment method
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.center,
          children: [
            pw.Text('Payment: ${receipt.sale.paymentMethod.displayName}',
                style: const pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
          ],
        ),
        if (receipt.sale.notes != null && receipt.sale.notes!.isNotEmpty)
          pw.Column(
            children: [
              pw.SizedBox(height: 8),
              pw.Text('Notes: ${receipt.sale.notes!}',
                  style: const pw.TextStyle(fontSize: 8)),
            ],
          ),
        pw.Spacer(),

        // Footer
        pw.Center(
          child: pw.Text('Thank you for your purchase!',
              style: const pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
        ),
      ],
    );
  }

  /// Build receipt content for thermal printer (80mm)
  static pw.Widget _buildThermalReceiptContent(Receipt receipt) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        // Header
        pw.Center(
          child: pw.Text(
            receipt.businessName,
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
            textAlign: pw.TextAlign.center,
          ),
        ),
        pw.SizedBox(height: 2),
        if (receipt.businessPhone != null)
          pw.Center(
            child: pw.Text(
              receipt.businessPhone!,
              style: const pw.TextStyle(fontSize: 7),
            ),
          ),
        pw.SizedBox(height: 6),

        // Receipt ID and date
        pw.Center(
          child: pw.Text(
            'Receipt #${receipt.sale.id.substring(0, 8)}',
            style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
          ),
        ),
        pw.Center(
          child: pw.Text(
            '${_formatDate(receipt.sale.createdAt)} ${_formatTime(receipt.sale.createdAt)}',
            style: const pw.TextStyle(fontSize: 7),
          ),
        ),
        pw.SizedBox(height: 6),

        // Divider
        pw.Text('─' * 32, style: const pw.TextStyle(fontSize: 7)),
        pw.SizedBox(height: 2),

        // Line items (simplified for thermal)
        ...receipt.lineItems.map((item) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              item.productName,
              maxLines: 1,
              overflow: pw.TextOverflow.clip,
              style: const pw.TextStyle(fontSize: 8),
            ),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  '${item.quantity.toStringAsFixed(0)}x ${receipt.currencySymbol}${item.unitPrice.toStringAsFixed(2)}',
                  style: const pw.TextStyle(fontSize: 7),
                ),
                pw.Text(
                  '${receipt.currencySymbol}${item.subtotal.toStringAsFixed(2)}',
                  style: const pw.TextStyle(fontSize: 8),
                ),
              ],
            ),
            pw.SizedBox(height: 2),
          ],
        )),

        // Divider
        pw.Text('─' * 32, style: const pw.TextStyle(fontSize: 7)),
        pw.SizedBox(height: 4),

        // Totals
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text('Subtotal:', style: const pw.TextStyle(fontSize: 8)),
            pw.Text('${receipt.currencySymbol}${receipt.subtotal.toStringAsFixed(2)}',
                style: const pw.TextStyle(fontSize: 8)),
          ],
        ),
        if (receipt.taxPercentage > 0)
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('Tax (${receipt.taxPercentage.toStringAsFixed(1)}%):',
                  style: const pw.TextStyle(fontSize: 8)),
              pw.Text('${receipt.currencySymbol}${receipt.taxAmount.toStringAsFixed(2)}',
                  style: const pw.TextStyle(fontSize: 8)),
            ],
          ),
        pw.SizedBox(height: 2),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text('Total:',
                style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
            pw.Text('${receipt.currencySymbol}${receipt.sale.totalAmount.toStringAsFixed(2)}',
                style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
          ],
        ),

        // Payment method
        pw.SizedBox(height: 4),
        pw.Text('Payment: ${receipt.sale.paymentMethod.displayName}',
            style: const pw.TextStyle(fontSize: 7)),

        pw.SizedBox(height: 6),
        pw.Text('Thank you!', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
      ],
    );
  }

  static String _formatDate(DateTime dt) {
    return DateFormat('yyyy-MM-dd').format(dt);
  }

  static String _formatTime(DateTime dt) {
    return DateFormat('HH:mm:ss').format(dt);
  }
}
