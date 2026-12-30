import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../constants/theme.dart';

/// Shared company avatar badge used across job and application cards.
class CompanyLogo extends StatelessWidget {
  final String company;
  final bool isGovt;
  final double size;

  const CompanyLogo({
    super.key,
    required this.company,
    this.isGovt = false,
    this.size = 46,
  });

  @override
  Widget build(BuildContext context) {
    if (company.contains('Urban')) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: const Color(0xFF0A0A0A),
          borderRadius: BorderRadius.circular(12),
        ),
        alignment: Alignment.center,
        child: Text(
          'UC',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
            fontSize: size * 0.36,
            letterSpacing: -0.5,
          ),
        ),
      );
    }

    if (company.contains('National Health') || isGovt) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: const Color(0xFF1E3A8A),
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFF93C5FD), width: 1.5),
        ),
        alignment: Alignment.center,
        child: Icon(
          CupertinoIcons.building_2_fill,
          color: Colors.white,
          size: size * 0.44,
        ),
      );
    }

    if (company.contains('PixelPlay')) {
      return Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFEC1767), Color(0xFFF43F7E)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text(
              'P',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: size * 0.48,
                height: 1,
              ),
            ),
            Positioned(
              right: size * 0.25,
              top: size * 0.28,
              child: Icon(
                CupertinoIcons.play_fill,
                color: const Color(0xFFEC1767),
                size: size * 0.16,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: DohiveTheme.primaryTeal.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: Alignment.center,
      child: Text(
        company.isNotEmpty ? company[0].toUpperCase() : 'D',
        style: TextStyle(
          color: DohiveTheme.primaryTeal,
          fontWeight: FontWeight.w800,
          fontSize: size * 0.40,
        ),
      ),
    );
  }
}
