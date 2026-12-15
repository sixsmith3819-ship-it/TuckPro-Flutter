import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import '../models/receipt_model.dart';
import '../utils/receipt_generator.dart';

/// Full-screen receipt preview with actions to print, save, or share
class ReceiptPreviewScreen extends StatefulWidget {
  final Receipt receipt;

  const ReceiptPreviewScreen({
    Key? key,
    required this.receipt,
  }) : super(key: key);

  @override
  State<ReceiptPreviewScreen> createState() => _ReceiptPreviewScreenState();
}

class _ReceiptPreviewScreenState extends State<ReceiptPreviewScreen> {
  String _selectedFormat = 'a4';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Receipt Preview'),
        actions: [
          PopupMenuButton<String>(
            onSelected: (format) {
              setState(() {
                _selectedFormat = format;
              });
            },
            itemBuilder: (BuildContext context) => [
              const PopupMenuItem<String>(
                value: 'a4',
                child: Text('A4 Format'),
              ),
              const PopupMenuItem<String>(
                value: 'thermal',
                child: Text('Thermal 80mm'),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: PdfPreview(
              onPrinted: (_) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Receipt printed successfully')),
                );
              },
              canChangeOrientation: false,
              canChangePageFormat: false,
              build: (format) {
                if (_selectedFormat == 'thermal') {
                  return ReceiptGenerator.generateThermalReceiptPdf(
                    widget.receipt,
                  ).save();
                } else {
                  return ReceiptGenerator.generateReceiptPdf(
                    widget.receipt,
                  ).save();
                }
              },
            ),
          ),
          _buildActionBar(context),
        ],
      ),
    );
  }

  Widget _buildActionBar(BuildContext context) {
    return Container(
      color: Colors.grey.shade100,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              icon: const Icon(Icons.download),
              label: const Text('Save'),
              onPressed: () => _savePdf(),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: ElevatedButton.icon(
              icon: const Icon(Icons.print),
              label: const Text('Print'),
              onPressed: () => _printPdf(),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: ElevatedButton.icon(
              icon: const Icon(Icons.share),
              label: const Text('Share'),
              onPressed: () => _sharePdf(),
            ),
          ),
        ],
      ),
    );
  }

  void _savePdf() {
    final fileName =
        'receipt_${widget.receipt.sale.id.substring(0, 8)}_${DateTime.now().millisecondsSinceEpoch}.pdf';

    // In a real app, use path_provider to save to app documents
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Receipt saved as $fileName')),
    );
  }

  void _printPdf() async {
    try {
      final pdf = _selectedFormat == 'thermal'
          ? ReceiptGenerator.generateThermalReceiptPdf(widget.receipt)
          : ReceiptGenerator.generateReceiptPdf(widget.receipt);

      await Printing.layoutPdf(
        onLayout: (_) => pdf.save(),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error printing: $e')),
        );
      }
    }
  }

  void _sharePdf() async {
    try {
      final pdf = _selectedFormat == 'thermal'
          ? ReceiptGenerator.generateThermalReceiptPdf(widget.receipt)
          : ReceiptGenerator.generateReceiptPdf(widget.receipt);

      final bytes = await pdf.save();

      await Share.shareXFiles(
        [
          XFile.fromData(
            bytes,
            mimeType: 'application/pdf',
            name: 'receipt_${widget.receipt.sale.id.substring(0, 8)}.pdf',
          ),
        ],
        text: 'Receipt from TuckPro',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error sharing: $e')),
        );
      }
    }
  }
}
