import 'dart:ui';
import 'package:flutter/material.dart';

class CircularBlurContainer extends StatelessWidget {
  final Color color;
  final double size;
  final double blurSigma;

  const CircularBlurContainer({
    super.key,
    required this.color,
    required this.size,
    this.blurSigma = 60.0, // Memberikan nilai default agar fleksibel
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Lingkaran warna dasar
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: color.withValues(
              alpha: 0.4,
            ), // Dibuat agak transparan agar efek blur cantik
            shape: BoxShape.circle,
          ),
        ),
        // Efek Blur
        Positioned.fill(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
            child: const SizedBox.expand(),
          ),
        ),
      ],
    );
  }
}
