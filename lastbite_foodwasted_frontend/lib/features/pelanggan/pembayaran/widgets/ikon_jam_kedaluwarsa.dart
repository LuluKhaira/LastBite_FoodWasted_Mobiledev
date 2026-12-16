import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Lingkaran putih elastis berisi ikon jam pasir yang berayun pelan untuk status kedaluwarsa.
class IkonJamKedaluwarsa extends StatelessWidget {
  final double scaleProgress;
  final Animation<double> swayAnimation;

  const IkonJamKedaluwarsa({
    super.key,
    required this.scaleProgress,
    required this.swayAnimation,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 120,
      height: 120,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Transform.scale(
            scale: (scaleProgress * 1.16).clamp(0.0, 1.25),
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.18),
              ),
            ),
          ),
          Transform.scale(
            scale: scaleProgress.clamp(0.0, 1.15),
            child: Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: AnimatedBuilder(
                animation: swayAnimation,
                builder: (context, child) {
                  final sudut =
                      math.sin(swayAnimation.value * math.pi * 2) * 0.14;
                  return Transform.rotate(angle: sudut, child: child);
                },
                child: const Icon(
                  Icons.hourglass_bottom_rounded,
                  color: Color(0xFFD97736),
                  size: 42,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
