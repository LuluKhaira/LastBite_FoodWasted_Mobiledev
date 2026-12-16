import 'package:flutter/material.dart';
import '../../../../core/tema/tema_lb.dart';

/// Lingkaran putih dengan efek scale-in elastis, ring berdenyut, dan centang tergambar bertahap.
class LingkaranCentangBerhasil extends StatelessWidget {
  final double scaleProgress;
  final double checkProgress;
  final Animation<double> pulseAnimation;

  const LingkaranCentangBerhasil({
    super.key,
    required this.scaleProgress,
    required this.checkProgress,
    required this.pulseAnimation,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 132,
      height: 132,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedBuilder(
            animation: pulseAnimation,
            builder: (context, _) {
              final t = pulseAnimation.value;
              final scale = 0.96 + (t * 0.42);
              final opacity = ((1.0 - t) * 0.48 * scaleProgress.clamp(0.0, 1.0))
                  .clamp(0.0, 1.0);
              return Transform.scale(
                scale: scale,
                child: Container(
                  width: 92,
                  height: 92,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: opacity),
                      width: 2.2,
                    ),
                  ),
                ),
              );
            },
          ),
          Transform.scale(
            scale: scaleProgress.clamp(0.0, 1.15),
            child: Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 22,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: CustomPaint(
                painter: _CentangBertahapPainter(
                  progress: checkProgress.clamp(0.0, 1.0),
                  warna: LbColors.sageDeep,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CentangBertahapPainter extends CustomPainter {
  final double progress;
  final Color warna;

  const _CentangBertahapPainter({
    required this.progress,
    required this.warna,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;

    final path = Path()
      ..moveTo(size.width * 0.27, size.height * 0.52)
      ..lineTo(size.width * 0.43, size.height * 0.68)
      ..lineTo(size.width * 0.74, size.height * 0.35);

    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return;
    final metric = metrics.first;
    final partial = metric.extractPath(0, metric.length * progress);

    final paint = Paint()
      ..color = warna
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(partial, paint);
  }

  @override
  bool shouldRepaint(covariant _CentangBertahapPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.warna != warna;
}
