import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/tema/tema_lb.dart';
import '../pesanan/halaman_pesanan.dart';
import '../peta/halaman_rute_toko.dart';
import '../peta/model_rute_pesanan.dart';
import 'model_hasil_pembayaran.dart';
import 'service_polling_pembayaran.dart';
import 'widgets/kartu_rincian_pembayaran.dart';
import 'widgets/konfeti_perayaan.dart';
import 'widgets/lingkaran_centang_berhasil.dart';

/// Layar penuh beranimasi setelah transaksi Midtrans terverifikasi lunas di backend.
class HalamanPembayaranBerhasil extends StatefulWidget {
  final HasilPembayaranData data;

  const HalamanPembayaranBerhasil({
    super.key,
    required this.data,
  });

  @override
  State<HalamanPembayaranBerhasil> createState() =>
      _HalamanPembayaranBerhasilState();
}

class _HalamanPembayaranBerhasilState extends State<HalamanPembayaranBerhasil>
    with TickerProviderStateMixin {
  late final AnimationController _timeline;
  late final AnimationController _pulseCtrl;
  late final Animation<double> _circleScale;
  late final Animation<double> _checkDraw;
  late final Animation<double> _titleFade;
  late final Animation<Offset> _titleSlide;
  late final Animation<double> _amountFade;
  late final Animation<double> _amountCount;
  late final Animation<double> _cardFade;
  late final Animation<Offset> _cardSlide;

  bool _hapticDipicu = false;

  @override
  void initState() {
    super.initState();
    ServicePollingPembayaran.tandaiSuksesDitampilkan(widget.data.kode);

    _timeline = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2100),
    );

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1700),
    )..repeat();

    _circleScale = CurvedAnimation(
      parent: _timeline,
      curve: const Interval(0.0, 0.28, curve: Curves.easeOutBack),
    );
    _checkDraw = CurvedAnimation(
      parent: _timeline,
      curve: const Interval(0.22, 0.54, curve: Curves.easeOutCubic),
    );
    _titleFade = CurvedAnimation(
      parent: _timeline,
      curve: const Interval(0.42, 0.68, curve: Curves.easeOut),
    );
    _titleSlide = Tween<Offset>(
      begin: const Offset(0, 0.28),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _timeline,
        curve: const Interval(0.42, 0.68, curve: Curves.easeOutCubic),
      ),
    );

    _amountFade = CurvedAnimation(
      parent: _timeline,
      curve: const Interval(0.46, 0.68, curve: Curves.easeOut),
    );
    // ~1 detik hitung naik nominal (0.48 -> 0.96 dari 2100ms = ~1008ms)
    _amountCount = CurvedAnimation(
      parent: _timeline,
      curve: const Interval(0.48, 0.96, curve: Curves.easeOutCubic),
    );

    _cardFade = CurvedAnimation(
      parent: _timeline,
      curve: const Interval(0.56, 0.92, curve: Curves.easeOut),
    );
    _cardSlide = Tween<Offset>(
      begin: const Offset(0, 0.16),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _timeline,
        curve: const Interval(0.56, 0.92, curve: Curves.easeOutCubic),
      ),
    );

    _timeline.addListener(_cekHaptic);
    _timeline.forward();
  }

  void _cekHaptic() {
    if (!_hapticDipicu && _timeline.value >= 0.23) {
      _hapticDipicu = true;
      try {
        HapticFeedback.lightImpact();
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _timeline.removeListener(_cekHaptic);
    _timeline.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _lihatRute() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => HalamanRuteToko(
          pesanan: DataRutePesanan.fromHasilPembayaran(widget.data),
        ),
      ),
    );
  }

  void _selesai() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const PesananScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _selesai();
      },
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF9CCC5A),
                LbColors.sage,
                LbColors.sageDeep,
              ],
            ),
          ),
          child: Stack(
            children: [
              SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Column(
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(22, 24, 22, 16),
                            child: AnimatedBuilder(
                              animation: _timeline,
                              builder: (context, _) {
                                final nominalSekarang =
                                    (d.total * _amountCount.value).round();
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    const SizedBox(height: 8),
                                    LingkaranCentangBerhasil(
                                      scaleProgress: _circleScale.value,
                                      checkProgress: _checkDraw.value,
                                      pulseAnimation: _pulseCtrl,
                                    ),
                                    const SizedBox(height: 16),
                                    FadeTransition(
                                      opacity: _titleFade,
                                      child: SlideTransition(
                                        position: _titleSlide,
                                        child: Text(
                                          'Pembayaran berhasil!',
                                          textAlign: TextAlign.center,
                                          style: LbText.heading(
                                            22,
                                            weight: FontWeight.w700,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    FadeTransition(
                                      opacity: _amountFade,
                                      child: Column(
                                        children: [
                                          Text(
                                            formatRupiahPembayaran(
                                              nominalSekarang,
                                            ),
                                            textAlign: TextAlign.center,
                                            style: LbText.heading(
                                              36,
                                              weight: FontWeight.w800,
                                              color: Colors.white,
                                              letterSpacing: -0.5,
                                            ),
                                          ),
                                          if (d.waktuTransaksi.isNotEmpty) ...[
                                            const SizedBox(height: 6),
                                            Text(
                                              '${d.metodeLabel} · ${d.waktuTransaksi}',
                                              textAlign: TextAlign.center,
                                              style: LbText.body(
                                                13.5,
                                                weight: FontWeight.w600,
                                                color: Colors.white
                                                    .withValues(alpha: 0.9),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 28),
                                    FadeTransition(
                                      opacity: _cardFade,
                                      child: SlideTransition(
                                        position: _cardSlide,
                                        child: KartuRincianPembayaran(data: d),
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
                            padding: const EdgeInsets.fromLTRB(22, 8, 22, 20),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: double.infinity,
                                  height: 50,
                                  child: OutlinedButton.icon(
                                    onPressed: _lihatRute,
                                    icon: const Icon(
                                      Icons.directions_walk_rounded,
                                      size: 20,
                                      color: Colors.white,
                                    ),
                                    label: Text(
                                      'Lihat Rute ke Toko',
                                      style: LbText.heading(
                                        15,
                                        weight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.white,
                                      side: const BorderSide(
                                        color: Colors.white,
                                        width: 1.5,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(28),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                SizedBox(
                                  width: double.infinity,
                                  height: 52,
                                  child: ElevatedButton(
                                    onPressed: _selesai,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.white,
                                      foregroundColor: LbColors.sageDeep,
                                      elevation: 4,
                                      shadowColor:
                                          Colors.black.withValues(alpha: 0.16),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(28),
                                      ),
                                    ),
                                    child: Text(
                                      'Selesai',
                                      style: LbText.heading(
                                        16,
                                        weight: FontWeight.w700,
                                        color: LbColors.sageDeep,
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
              const Positioned.fill(child: KonfetiPerayaan()),
            ],
          ),
        ),
      ),
    );
  }
}
