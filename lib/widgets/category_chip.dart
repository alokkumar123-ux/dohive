import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../constants/theme.dart';

enum CategoryIconType { govt, privateJob, freelance, local, partTime }

class CategoryChip extends StatelessWidget {
  final String label;
  final CategoryIconType iconType;
  final bool isSelected;
  final VoidCallback onTap;

  const CategoryChip({
    super.key,
    required this.label,
    required this.iconType,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          color: isSelected ? DohiveTheme.mintSoft : DohiveTheme.surfaceWhite,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? DohiveTheme.primaryTeal
                : const Color(0xFFEDF1F5),
            width: isSelected ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? DohiveTheme.primaryTeal.withValues(alpha: 0.14)
                  : Colors.black.withValues(alpha: 0.04),
              blurRadius: isSelected ? 14 : 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 34,
              height: 31,
              child: switch (iconType) {
                CategoryIconType.local => const Icon(
                  Icons.location_on_rounded,
                  color: Color(0xFFF97858),
                  size: 31,
                ),
                CategoryIconType.partTime => const Icon(
                  Icons.payments_rounded,
                  color: Color(0xFF338A71),
                  size: 29,
                ),
                _ => CustomPaint(painter: _CategoryIconPainter(iconType)),
              },
            ),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected
                    ? DohiveTheme.primaryTeal
                    : const Color(0xFF1E293B),
                letterSpacing: -0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryIconPainter extends CustomPainter {
  final CategoryIconType type;

  _CategoryIconPainter(this.type);

  @override
  void paint(Canvas canvas, Size size) {
    switch (type) {
      case CategoryIconType.govt:
        _paintGovtBuilding(canvas, size);
      case CategoryIconType.privateJob:
        _paintBriefcase(canvas, size);
      case CategoryIconType.freelance:
        _paintLaptop(canvas, size);
      case CategoryIconType.local:
      case CategoryIconType.partTime:
        break;
    }
  }

  void _paintGovtBuilding(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final darkTeal = Paint()..color = const Color(0xFF0A5C4F);
    final midTeal = Paint()..color = const Color(0xFF128473);
    final lightTeal = Paint()..color = const Color(0xFF28A995);

    // Roof triangle
    final roof = Path()
      ..moveTo(w * 0.5, h * 0.06)
      ..lineTo(w * 0.94, h * 0.34)
      ..lineTo(w * 0.06, h * 0.34)
      ..close();
    canvas.drawPath(roof, midTeal);

    // Inner pediment highlight
    final innerRoof = Path()
      ..moveTo(w * 0.5, h * 0.14)
      ..lineTo(w * 0.78, h * 0.31)
      ..lineTo(w * 0.22, h * 0.31)
      ..close();
    canvas.drawPath(innerRoof, lightTeal);

    // Architrave beam
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.1, h * 0.34, w * 0.8, h * 0.09),
        const Radius.circular(2),
      ),
      darkTeal,
    );

    // 3 Pillars
    for (final xFactor in [0.21, 0.45, 0.69]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(w * xFactor, h * 0.45, w * 0.10, h * 0.34),
          const Radius.circular(1.5),
        ),
        midTeal,
      );
      canvas.drawRect(
        Rect.fromLTWH(w * xFactor, h * 0.45, w * 0.04, h * 0.34),
        lightTeal,
      );
    }

    // Steps / base
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.11, h * 0.79, w * 0.78, h * 0.08),
        const Radius.circular(2),
      ),
      midTeal,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.06, h * 0.87, w * 0.88, h * 0.09),
        const Radius.circular(2),
      ),
      darkTeal,
    );
  }

  void _paintBriefcase(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final handlePaint = Paint()
      ..color = const Color(0xFF1E293B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;

    final bodyBlue = Paint()..color = const Color(0xFF2563EB);
    final flapBlue = Paint()..color = const Color(0xFF3B82F6);
    final darkEdge = Paint()..color = const Color(0xFF1D4ED8);
    final claspGold = Paint()..color = const Color(0xFFFACC15);

    // Top handle
    final handleRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.34, h * 0.08, w * 0.32, h * 0.22),
      const Radius.circular(4),
    );
    canvas.drawRRect(handleRect, handlePaint);

    // Main briefcase body
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.10, h * 0.24, w * 0.80, h * 0.66),
      const Radius.circular(7),
    );
    canvas.drawRRect(bodyRect, bodyBlue);

    // Bottom depth shadow
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.10, h * 0.78, w * 0.80, h * 0.12),
        const Radius.circular(6),
      ),
      darkEdge,
    );

    // Top flap
    final flapRect = RRect.fromRectAndCorners(
      Rect.fromLTWH(w * 0.10, h * 0.24, w * 0.80, h * 0.31),
      topLeft: const Radius.circular(7),
      topRight: const Radius.circular(7),
      bottomLeft: const Radius.circular(10),
      bottomRight: const Radius.circular(10),
    );
    canvas.drawRRect(flapRect, flapBlue);

    // Center gold clasp
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.50, h * 0.55),
        width: w * 0.16,
        height: h * 0.14,
      ),
      claspGold,
    );
  }

  void _paintLaptop(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final bezelPaint = Paint()..color = const Color(0xFF312E81);
    final screenPaint = Paint()..color = const Color(0xFF60A5FA);
    final screenHighlight = Paint()..color = const Color(0xFF93C5FD);
    final basePaint = Paint()..color = const Color(0xFF94A3B8);
    final baseEdge = Paint()..color = const Color(0xFF64748B);

    // Screen frame
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.14, h * 0.12, w * 0.72, h * 0.56),
        const Radius.circular(5),
      ),
      bezelPaint,
    );

    // Inner display
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.19, h * 0.17, w * 0.62, h * 0.45),
        const Radius.circular(3),
      ),
      screenPaint,
    );

    // Diagonal glossy reflection
    final shine = Path()
      ..moveTo(w * 0.19, h * 0.17)
      ..lineTo(w * 0.58, h * 0.17)
      ..lineTo(w * 0.32, h * 0.62)
      ..lineTo(w * 0.19, h * 0.62)
      ..close();
    canvas.drawPath(shine, screenHighlight);

    // Keyboard deck / base
    final deck = Path()
      ..moveTo(w * 0.12, h * 0.70)
      ..lineTo(w * 0.88, h * 0.70)
      ..lineTo(w * 0.95, h * 0.84)
      ..lineTo(w * 0.05, h * 0.84)
      ..close();
    canvas.drawPath(deck, basePaint);

    // Base front lip
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.05, h * 0.82, w * 0.90, h * 0.06),
        const Radius.circular(3),
      ),
      baseEdge,
    );
  }

  @override
  bool shouldRepaint(covariant _CategoryIconPainter oldDelegate) {
    return oldDelegate.type != type;
  }
}
