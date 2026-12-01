import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Geometric RingLoop emblem with subtle studio gradient.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: StudioColors.brandGradient,
        borderRadius: BorderRadius.circular(size * 0.28),
        boxShadow: [
          BoxShadow(
            color: StudioColors.indigo.withValues(alpha: 0.22),
            blurRadius: size * 0.35,
            offset: Offset(0, size * 0.12),
          ),
        ],
      ),
      child: Icon(
        Icons.phone_callback_rounded,
        color: Colors.white,
        size: size * 0.54,
      ),
    );
  }
}
