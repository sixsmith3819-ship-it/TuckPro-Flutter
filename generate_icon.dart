import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'dart:ui' as ui;
import 'package:image/image.dart' as img;

Future<void> main() async {
  print('Generating TuckPro app icons...');
  
  // Icon sizes for different densities
  const iconSizes = {
    'ldpi': 36,
    'mdpi': 48,
    'hdpi': 72,
    'xhdpi': 96,
    'xxhdpi': 144,
    'xxxhdpi': 192,
  };

  // Create icons for each density
  for (final entry in iconSizes.entries) {
    final density = entry.key;
    final size = entry.value;
    print('Generating $density ($size px)...');
    
    // Create the icon image
    final picture = await _generateIconPicture(size);
    final image = await picture.toImage(size, size);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    
    if (bytes != null) {
      final pngBytes = bytes.buffer.asUint8List();
      
      // Save to appropriate mipmap directory
      final dir = Directory('android/app/src/main/res/mipmap-$density');
      dir.createSync(recursive: true);
      
      final file = File('${dir.path}/ic_launcher.png');
      file.writeAsBytesSync(pngBytes);
      print('  ✓ Saved to ${file.path}');
    }
  }
  
  print('Icon generation complete!');
}

Future<ui.Picture> _generateIconPicture(int size) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder, Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble()));
  
  // Draw gradient background
  final paint = Paint()
    ..shader = ui.Gradient.linear(
      Offset(0, 0),
      Offset(size.toDouble(), size.toDouble()),
      [Color(0xFF10B981), Color(0xFF059669)],
    );
  
  final borderRadius = size * 0.25;
  final roundedRect = RRect.fromRectAndRadius(
    Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble()),
    Radius.circular(borderRadius),
  );
  
  canvas.drawRRect(roundedRect, paint);
  
  // Draw shopping cart (simple version)
  _drawShoppingCart(canvas, Offset(size / 2, size / 2), size, Colors.white);
  
  return recorder.endRecording();
}

void _drawShoppingCart(Canvas canvas, Offset center, int size, Color color) {
  final paint = Paint()
    ..color = color
    ..strokeWidth = size * 0.04
    ..style = PaintingStyle.stroke;
  
  final fillPaint = Paint()
    ..color = color
    ..style = PaintingStyle.fill;
  
  // Cart body (simplified)
  final cartWidth = size * 0.4;
  final cartHeight = size * 0.3;
  
  // Cart outline
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: center,
        width: cartWidth,
        height: cartHeight,
      ),
      Radius.circular(size * 0.03),
    ),
    paint,
  );
  
  // Wheels
  final wheelRadius = size * 0.05;
  canvas.drawCircle(
    center + Offset(-cartWidth / 3, cartHeight / 2 + wheelRadius),
    wheelRadius,
    paint,
  );
  canvas.drawCircle(
    center + Offset(cartWidth / 3, cartHeight / 2 + wheelRadius),
    wheelRadius,
    paint,
  );
  
  // Handle
  canvas.drawLine(
    center + Offset(-cartWidth / 2.5, -cartHeight / 2 - size * 0.05),
    center + Offset(cartWidth / 2.5, -cartHeight / 2 - size * 0.05),
    paint,
  );
}
