import 'dart:async';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/tema/tema_lb.dart';
import '../beranda/model_bahan.dart';
import '../pesanan/halaman_pesanan.dart';
import 'halaman_pembayaran_berhasil.dart';
import 'halaman_pesanan_kedaluwarsa.dart';
import 'model_hasil_pembayaran.dart';
import 'service_polling_pembayaran.dart';

/// Layar tunggu bersih pasca-buka Snap Midtrans dengan deteksi otomatis status server.
class HalamanMenungguPembayaran extends StatefulWidget {
  final String kode;
  final String namaPaket;
  final int nominalTotal;
  final String redirectUrl;
  final DateTime kedaluwarsaPada;
  final BahanItem? itemPaket;
  final Future<Map<String, dynamic>> Function(String kode)? cekStatusFn;

  const HalamanMenungguPembayaran({
    super.key,
    required this.kode,
    required this.namaPaket,
    required this.nominalTotal,
    required this.redirectUrl,
    required this.kedaluwarsaPada,
    this.itemPaket,
    this.cekStatusFn,
  });

  @override
  State<HalamanMenungguPembayaran> createState() =>
      _HalamanMenungguPembayaranState();
}

class _HalamanMenungguPembayaranState extends State<HalamanMenungguPembayaran> {
  late final ServicePollingPembayaran _polling;
  Timer? _timerHitungMundur;
  late Duration _sisaWaktu;
  bool _sedangVerifikasiAkhir = false;
  bool _sudahNavigasi = false;

  @override
  void initState() {
    super.initState();
    _sisaWaktu = _hitungSisaWaktu();

    _polling = ServicePollingPembayaran(
      kode: widget.kode,
      cekStatusFn: widget.cekStatusFn,
      onStatusSelesai: _tanganiStatusAkhir,
    );

    if (ServicePollingPembayaran.sudahTampilSukses(widget.kode)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _sudahNavigasi) return;
        _sudahNavigasi = true;
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const PesananScreen()),
          (_) => false,
        );
      });
      return;
    }

    _polling.mulai();
    _polling.cekSekarang(paksa: true);

    if (_sisaWaktu <= Duration.zero) {
      _picuVerifikasiSaatHabis();
    } else {
      _timerHitungMundur = Timer.periodic(
        const Duration(seconds: 1),
        (_) => _perbaruiHitungMundur(),
      );
    }
  }

  Duration _hitungSisaWaktu() {
    final diff = widget.kedaluwarsaPada.difference(DateTime.now());
    return diff.isNegative ? Duration.zero : diff;
  }

  void _perbaruiHitungMundur() {
    if (!mounted || _sudahNavigasi) return;
    final sisa = _hitungSisaWaktu();
    setState(() => _sisaWaktu = sisa);
    if (sisa <= Duration.zero) {
      _timerHitungMundur?.cancel();
      _picuVerifikasiSaatHabis();
    }
  }

  void _picuVerifikasiSaatHabis() {
    if (_sedangVerifikasiAkhir || _sudahNavigasi) return;
    setState(() => _sedangVerifikasiAkhir = true);
    _polling.cekSekarang(paksa: true, saatWaktuHabis: true);
  }

  void _tanganiStatusAkhir(String statusBayar, Map<String, dynamic> data) {
    if (!mounted || _sudahNavigasi) return;
    _sudahNavigasi = true;
    _timerHitungMundur?.cancel();

    if (statusBayar == 'lunas') {
      if (ServicePollingPembayaran.sudahTampilSukses(widget.kode)) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const PesananScreen()),
          (_) => false,
        );
        return;
      }
      ServicePollingPembayaran.tandaiSuksesDitampilkan(widget.kode);
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => HalamanPembayaranBerhasil(
            data: HasilPembayaranData.fromJson(data),
          ),
        ),
        (_) => false,
      );
      return;
    }

    if (statusBayar == 'kedaluwarsa') {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => HalamanPesananKedaluwarsa(
            namaPaket: widget.namaPaket,
            nominalTotal: widget.nominalTotal,
            itemPaket: widget.itemPaket,
          ),
        ),
      );
      return;
    }

    // Pembayaran gagal / ditolak (deny / cancel)
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: LbColors.forest,
          content: Text(
            'Pembayaran dibatalkan atau gagal. Silakan coba lagi.',
            style: LbText.body(13, color: Colors.white),
          ),
        ),
      );
    Navigator.of(context).pop();
  }

  String _formatCountdown(Duration d) {
    final totalDetik = d.inSeconds;
    final jam = totalDetik ~/ 3600;
    final menit = (totalDetik % 3600) ~/ 60;
    final detik = totalDetik % 60;
    String dua(int n) => n.toString().padLeft(2, '0');
    if (jam > 0) return '${dua(jam)}:${dua(menit)}:${dua(detik)}';
    return '${dua(menit)}:${dua(detik)}';
  }

  Future<void> _bukaLagi() async {
    if (widget.redirectUrl.isEmpty || _sisaWaktu <= Duration.zero) return;
    await launchUrl(
      Uri.parse(widget.redirectUrl),
      webOnlyWindowName: '_blank',
    );
  }

  @override
  void dispose() {
    _timerHitungMundur?.cancel();
    _polling.hentikan();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final masihAdaWaktu = _sisaWaktu > Duration.zero;
    return Scaffold(
      backgroundColor: LbColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: LbColors.forest),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Status Pembayaran',
          style: LbText.heading(16.5, weight: FontWeight.w700),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      color: LbColors.sageLight,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: LbColors.sage.withValues(alpha: 0.35),
                        width: 2,
                      ),
                    ),
                    child: const Center(
                      child: SizedBox(
                        width: 34,
                        height: 34,
                        child: CircularProgressIndicator(
                          strokeWidth: 3.2,
                          color: LbColors.sageDeep,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    'Menunggu pembayaran...',
                    textAlign: TextAlign.center,
                    style: LbText.heading(
                      20,
                      weight: FontWeight.w700,
                      color: LbColors.forest,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _sedangVerifikasiAkhir
                        ? 'Memeriksa status pembayaran terakhir ke server...'
                        : 'Selesaikan pembayaran di halaman Midtrans. Halaman ini akan diperbarui otomatis.',
                    textAlign: TextAlign.center,
                    style: LbText.body(13.5, height: 1.45),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: LbColors.peachLight,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.timer_outlined,
                          size: 18,
                          color: LbColors.peachDeep,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Batas waktu: ${_formatCountdown(_sisaWaktu)}',
                          style: LbText.heading(
                            14,
                            weight: FontWeight.w700,
                            color: LbColors.peachDeep,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: LbColors.border),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _BarisMenunggu(
                          label: 'No. pesanan',
                          nilai: widget.kode,
                        ),
                        const SizedBox(height: 10),
                        _BarisMenunggu(
                          label: 'Paket',
                          nilai: widget.namaPaket,
                        ),
                        const Divider(height: 22, color: LbColors.border),
                        _BarisMenunggu(
                          label: 'Total pembayaran',
                          nilai: formatRupiahPembayaran(widget.nominalTotal),
                          tebal: true,
                        ),
                      ],
                    ),
                  ),
                  if (masihAdaWaktu && widget.redirectUrl.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    TextButton.icon(
                      onPressed: _bukaLagi,
                      icon: const Icon(
                        Icons.open_in_new_rounded,
                        size: 17,
                        color: LbColors.sageDeep,
                      ),
                      label: Text(
                        'Buka halaman pembayaran lagi',
                        style: LbText.heading(
                          13.5,
                          weight: FontWeight.w600,
                          color: LbColors.sageDeep,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BarisMenunggu extends StatelessWidget {
  final String label;
  final String nilai;
  final bool tebal;

  const _BarisMenunggu({
    required this.label,
    required this.nilai,
    this.tebal = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: LbText.body(
            13,
            weight: tebal ? FontWeight.w700 : FontWeight.w600,
            color: LbColors.textGrey,
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            nilai,
            textAlign: TextAlign.end,
            style: LbText.body(
              tebal ? 15 : 13.5,
              weight: tebal ? FontWeight.w800 : FontWeight.w700,
              color: tebal ? LbColors.sageDeep : LbColors.forest,
            ),
          ),
        ),
      ],
    );
  }
}
