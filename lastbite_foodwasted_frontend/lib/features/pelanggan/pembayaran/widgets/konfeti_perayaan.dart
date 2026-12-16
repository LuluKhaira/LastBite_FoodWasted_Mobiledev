import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Overlay konfeti warna-warni ringan yang jatuh dari atas selama 2.6 detik.
class KonfetiPerayaan extends StatefulWidget {
  const KonfetiPerayaan({super.key});

  @override
  State<KonfetiPerayaan> createState() => _KonfetiPerayaanState();
}

class _KonfetiPerayaanState extends State<KonfetiPerayaan>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_PartikelKonfeti> _partikel;

  static const _warna = <Color>[
    Colors.white,
    Color(0xFFFFD54F),
    Color(0xFFFF8A65),
    Color(0xFFDCEDC8),
    Color(0xFF80DEEA),
    Color(0xFFF48FB1),
  ];

  @override
  void initState() {
    super.initState();
    final rnd = math.Random(42);
    _partikel = List.generate(42, (i) {
      return _PartikelKonfeti(
        xAwal: rnd.nextDouble(),
        yAwal: -0.08 - rnd.nextDouble() * 0.35,
        kecepatan: 0.72 + rnd.nextDouble() * 0.68,
        ayunAmplitudo: 0.015 + rnd.nextDouble() * 0.035,
        ayunFrekuensi: 2.0 + rnd.nextDouble() * 3.5,
        fase: rnd.nextDouble() * math.pi * 2,
        rotasiAwal: rnd.nextDouble() * math.pi * 2,
        kecepatanRotasi: (rnd.nextDouble() - 0.5) * 10.0,
        lebar: 6.0 + rnd.nextDouble() * 5.0,
        tinggi: 9.0 + rnd.nextDouble() * 7.0,
        bulat: i % 5 == 0,
        warna: _warna[i % _warna.length],
      );
    });

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          if (_controller.isCompleted) return const SizedBox.shrink();
          return CustomPaint(
            painter: _KonfetiPainter(
              progress: _controller.value,
              partikel: _partikel,
            ),
            size: Size.infinite,
          );
        },
      ),
    );
  }
}

class _PartikelKonfeti {
  final double xAwal;
  final double yAwal;
  final double kecepatan;
  final double ayunAmplitudo;
  final double ayunFrekuensi;
  final double fase;
  final double rotasiAwal;
  final double kecepatanRotasi;
  final double lebar;
  final double tinggi;
  final bool bulat;
  final Color warna;

  const _PartikelKonfeti({
    required this.xAwal,
    required this.yAwal,
    required this.kecepatan,
    required this.ayunAmplitudo,
    required this.ayunFrekuensi,
    required this.fase,
    required this.rotasiAwal,
    required this.kecepatanRotasi,
    required this.lebar,
    required this.tinggi,
    required this.bulat,
    required this.warna,
  });
}

class _KonfetiPainter extends CustomPainter {
  final double progress;
  final List<_PartikelKonfeti> partikel;

  const _KonfetiPainter({
    required this.progress,
    required this.partikel,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final fadeOut = progress > 0.78
        ? (1.0 - ((progress - 0.78) / 0.22)).clamp(0.0, 1.0)
        : 1.0;

    final paint = Paint()..style = PaintingStyle.fill;

    for (final p in partikel) {
      final yNorm = p.yAwal + progress * p.kecepatan * 1.32;
      if (yNorm < -0.1 || yNorm > 1.08) continue;

      final xNorm = p.xAwal +
          math.sin(progress * p.ayunFrekuensi * math.pi * 2 + p.fase) *
              p.ayunAmplitudo;
      final cx = xNorm * size.width;
      final cy = yNorm * size.height;

      paint.color = p.warna.withValues(alpha: 0.92 * fadeOut);
      canvas.save();
      canvas.translate(cx, cy);
      canvas.rotate(p.rotasiAwal + progress * p.kecepatanRotasi);
      if (p.bulat) {
        canvas.drawCircle(Offset.zero, p.lebar * 0.5, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: p.lebar, height: p.tinggi),
            const Radius.circular(2),
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _KonfetiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
