import 'package:flutter/material.dart';
import '../../../../core/tema/tema_lb.dart';
import '../beranda/detail_paket.dart';
import '../beranda/halaman_beranda.dart';
import '../beranda/model_bahan.dart';
import 'model_hasil_pembayaran.dart';
import 'widgets/ikon_jam_kedaluwarsa.dart';

/// Layar beranimasi ketika batas waktu pembayaran Midtrans habis sebelum dibayar.
class HalamanPesananKedaluwarsa extends StatefulWidget {
  final String namaPaket;
  final int nominalTotal;
  final BahanItem? itemPaket;

  const HalamanPesananKedaluwarsa({
    super.key,
    required this.namaPaket,
    required this.nominalTotal,
    this.itemPaket,
  });

  @override
  State<HalamanPesananKedaluwarsa> createState() =>
      _HalamanPesananKedaluwarsaState();
}

class _HalamanPesananKedaluwarsaState extends State<HalamanPesananKedaluwarsa>
    with TickerProviderStateMixin {
  late final AnimationController _timeline;
  late final AnimationController _swayCtrl;
  late final Animation<double> _circleScale;
  late final Animation<double> _titleFade;
  late final Animation<Offset> _titleSlide;
  late final Animation<double> _cardFade;
  late final Animation<Offset> _cardSlide;

  @override
  void initState() {
    super.initState();

    _timeline = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _swayCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat();

    _circleScale = CurvedAnimation(
      parent: _timeline,
      curve: const Interval(0.0, 0.38, curve: Curves.easeOutBack),
    );
    _titleFade = CurvedAnimation(
      parent: _timeline,
      curve: const Interval(0.28, 0.65, curve: Curves.easeOut),
    );
    _titleSlide = Tween<Offset>(
      begin: const Offset(0, 0.28),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _timeline,
        curve: const Interval(0.28, 0.65, curve: Curves.easeOutCubic),
      ),
    );
    _cardFade = CurvedAnimation(
      parent: _timeline,
      curve: const Interval(0.45, 0.95, curve: Curves.easeOut),
    );
    _cardSlide = Tween<Offset>(
      begin: const Offset(0, 0.16),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _timeline,
        curve: const Interval(0.45, 0.95, curve: Curves.easeOutCubic),
      ),
    );

    _timeline.forward();
  }

  @override
  void dispose() {
    _timeline.dispose();
    _swayCtrl.dispose();
    super.dispose();
  }

  void _keBeranda() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const BerandaScreen()),
      (_) => false,
    );
  }

  void _buatPesananBaru() {
    final item = widget.itemPaket;
    if (item == null) {
      _keBeranda();
      return;
    }
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const BerandaScreen()),
      (_) => false,
    );
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => DetailPaketScreen(item: item)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _keBeranda();
      },
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFFF3B079),
                Color(0xFFE89054),
                Color(0xFFD6753B),
              ],
            ),
          ),
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(24, 32, 24, 16),
                        child: AnimatedBuilder(
                          animation: _timeline,
                          builder: (context, _) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                const SizedBox(height: 12),
                                IkonJamKedaluwarsa(
                                  scaleProgress: _circleScale.value,
                                  swayAnimation: _swayCtrl,
                                ),
                                const SizedBox(height: 20),
                                FadeTransition(
                                  opacity: _titleFade,
                                  child: SlideTransition(
                                    position: _titleSlide,
                                    child: Column(
                                      children: [
                                        Text(
                                          'Maaf, pesanan sudah kedaluwarsa',
                                          textAlign: TextAlign.center,
                                          style: LbText.heading(
                                            21,
                                            weight: FontWeight.w700,
                                            color: Colors.white,
                                            height: 1.25,
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        Text(
                                          'Waktu pembayaran sudah habis. Kamu bisa membuat pesanan baru kapan saja.',
                                          textAlign: TextAlign.center,
                                          style: LbText.body(
                                            14,
                                            weight: FontWeight.w600,
                                            color: Colors.white
                                                .withValues(alpha: 0.92),
                                            height: 1.45,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 28),
                                FadeTransition(
                                  opacity: _cardFade,
                                  child: SlideTransition(
                                    position: _cardSlide,
                                    child: Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.all(20),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(24),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black
                                                .withValues(alpha: 0.1),
                                            blurRadius: 20,
                                            offset: const Offset(0, 10),
                                          ),
                                        ],
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Ringkasan pesanan',
                                            style: LbText.body(
                                              12.5,
                                              weight: FontWeight.w700,
                                              color: LbColors.textGrey,
                                            ),
                                          ),
                                          const SizedBox(height: 10),
                                          Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  widget.namaPaket.isNotEmpty
                                                      ? widget.namaPaket
                                                      : 'Paket Makanan',
                                                  style: LbText.heading(
                                                    15,
                                                    weight: FontWeight.w700,
                                                    color: LbColors.forest,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Text(
                                                formatRupiahPembayaran(
                                                    widget.nominalTotal),
                                                style: LbText.heading(
                                                  15,
                                                  weight: FontWeight.w800,
                                                  color:
                                                      const Color(0xFFD6753B),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                    FadeTransition(
                      opacity: _cardFade,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 8, 24, 22),
                        child: Column(
                          children: [
                            SizedBox(
                              width: double.infinity,
                              height: 52,
                              child: ElevatedButton(
                                onPressed: _buatPesananBaru,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: const Color(0xFFD6753B),
                                  elevation: 3,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(28),
                                  ),
                                ),
                                child: Text(
                                  'Buat Pesanan Baru',
                                  style: LbText.heading(
                                    15.5,
                                    weight: FontWeight.w700,
                                    color: const Color(0xFFD6753B),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              height: 48,
                              child: OutlinedButton(
                                onPressed: _keBeranda,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  side: BorderSide(
                                    color: Colors.white.withValues(alpha: 0.78),
                                    width: 1.5,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(28),
                                  ),
                                ),
                                child: Text(
                                  'Kembali ke Beranda',
                                  style: LbText.heading(
                                    14.5,
                                    weight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
