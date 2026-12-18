import 'package:flutter/material.dart';

/// Icon generator for TuckPro - creates elegant grocery store icon
class TuckProIconGenerator {
  /// Generate elegant grocery store icon
  static Widget buildTuckProIcon({
    double size = 100,
    Color primaryColor = const Color(0xFF10B981),
    Color accentColor = const Color(0xFFFFB84D),
  }) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            primaryColor,
            primaryColor.withValues(alpha: 0.8),
          ],
        ),
        borderRadius: BorderRadius.circular(size * 0.25),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withValues(alpha: 0.4),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Center(
        child: CustomPaint(
          size: Size(size * 0.6, size * 0.6),
          painter: GroceryIconPainter(
            primaryColor: primaryColor,
            accentColor: accentColor,
          ),
        ),
      ),
    );
  }

  /// Generate mini icon for app launcher
  static Widget buildMiniIcon({
    double size = 50,
    Color primaryColor = const Color(0xFF10B981),
    Color accentColor = const Color(0xFFFFB84D),
  }) {
    return buildTuckProIcon(
      size: size,
      primaryColor: primaryColor,
      accentColor: accentColor,
    );
  }
}

/// Custom painter for grocery store icon
class GroceryIconPainter extends CustomPainter {
  final Color primaryColor;
  final Color accentColor;

  GroceryIconPainter({
    required this.primaryColor,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final white = Colors.white;

    // Draw shopping basket/cart
    _drawShoppingCart(canvas, center, size, white, accentColor);
  }

  void _drawShoppingCart(
    Canvas canvas,
    Offset center,
    Size size,
    Color cartColor,
    Color accentColor,
  ) {
    final paint = Paint()
      ..color = cartColor
      ..strokeWidth = size.width * 0.08
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final accentPaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.fill;

    // Cart body (trapezoid shape)
    final cartPath = Path();
    final cartWidth = size.width * 0.7;
    final cartHeight = size.height * 0.5;

    cartPath.moveTo(center.dx - cartWidth * 0.4, center.dy - cartHeight * 0.3);
    cartPath.lineTo(center.dx + cartWidth * 0.4, center.dy - cartHeight * 0.3);
    cartPath.lineTo(
      center.dx + cartWidth * 0.5,
      center.dy + cartHeight * 0.4,
    );
    cartPath.lineTo(
      center.dx - cartWidth * 0.5,
      center.dy + cartHeight * 0.4,
    );
    cartPath.close();

    // Draw cart body
    canvas.drawPath(cartPath, paint);

    // Draw cart handle
    final handlePaint = Paint()
      ..color = cartColor
      ..strokeWidth = size.width * 0.08
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCenter(
        center: center,
        width: cartWidth * 1.2,
        height: cartHeight * 0.8,
      ),
      3.14 * 0.3,
      3.14 * 0.4,
      false,
      handlePaint,
    );

    // Draw items in cart (dots representing produce)
    final itemRadius = size.width * 0.08;

    // Item 1 - left
    canvas.drawCircle(
      Offset(center.dx - cartWidth * 0.2, center.dy),
      itemRadius,
      accentPaint,
    );

    // Item 2 - center
    canvas.drawCircle(
      Offset(center.dx, center.dy + itemRadius * 0.5),
      itemRadius,
      accentPaint,
    );

    // Item 3 - right
    canvas.drawCircle(
      Offset(center.dx + cartWidth * 0.2, center.dy),
      itemRadius,
      accentPaint,
    );

    // Draw wheels
    final wheelRadius = size.width * 0.08;
    final wheelCenterY = center.dy + cartHeight * 0.42;

    // Left wheel
    canvas.drawCircle(
      Offset(center.dx - cartWidth * 0.35, wheelCenterY),
      wheelRadius,
      paint,
    );

    // Right wheel
    canvas.drawCircle(
      Offset(center.dx + cartWidth * 0.35, wheelCenterY),
      wheelRadius,
      paint,
    );
  }

  @override
  bool shouldRepaint(GroceryIconPainter oldDelegate) => false;
}
