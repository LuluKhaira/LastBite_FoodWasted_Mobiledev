import 'dart:async';
import 'package:flutter/material.dart';

/// Format durasi hitung mundur:
/// - Kurang dari 1 jam -> `mm:ss` (contoh `14:32`)
/// - 1 jam atau lebih  -> `Xj Ym` (contoh `1j 20m`)
String formatSisaHitungMundur(Duration sisa) {
  if (sisa <= Duration.zero) return '00:00';
  final totalDetik = sisa.inSeconds;
  if (totalDetik >= 3600) {
    final jam = totalDetik ~/ 3600;
    final menit = (totalDetik % 3600) ~/ 60;
    return '${jam}j ${menit}m';
  }
  final menit = (totalDetik ~/ 60).toString().padLeft(2, '0');
  final detik = (totalDetik % 60).toString().padLeft(2, '0');
  return '$menit:$detik';
}

/// Widget hitung mundur reusable berbasis jam server (`waktuServerIso`),
/// bukan jam lokal perangkat. Menghentikan Timer di dispose().
class HitungMundurPesanan extends StatefulWidget {
  final String? batasIso;
  final String? waktuServerIso;
  final String awalan;
  final String akhiran;
  final String teksHabis;
  final Duration merahSaatKurangDari;
  final VoidCallback? onHabis;
  final Widget Function(
    BuildContext context,
    String sisaTeks,
    bool hampirHabis,
    bool sudahHabis,
  )? builder;
  final TextStyle? style;
  final Color? warnaNormal;
  final Color warnaMerah;

  const HitungMundurPesanan({
    super.key,
    required this.batasIso,
    required this.waktuServerIso,
    this.awalan = 'Sisa ',
    this.akhiran = '',
    this.teksHabis = 'Waktu habis, memeriksa status...',
    this.merahSaatKurangDari = const Duration(minutes: 3),
    this.onHabis,
    this.builder,
    this.style,
    this.warnaNormal,
    this.warnaMerah = const Color(0xFFD32F2F),
  });

  @override
  State<HitungMundurPesanan> createState() => _HitungMundurPesananState();
}

class _HitungMundurPesananState extends State<HitungMundurPesanan> {
  Timer? _timer;
  DateTime? _batas;
  Duration _offsetServer = Duration.zero;
  Duration _sisa = Duration.zero;
  bool _sudahPanggilHabis = false;

  @override
  void initState() {
    super.initState();
    _konfigurasiTimer();
  }

  @override
  void didUpdateWidget(covariant HitungMundurPesanan oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.batasIso != widget.batasIso ||
        oldWidget.waktuServerIso != widget.waktuServerIso) {
      _konfigurasiTimer();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _konfigurasiTimer() {
    _timer?.cancel();
    _sudahPanggilHabis = false;

    final batasParsed = widget.batasIso != null
        ? DateTime.tryParse(widget.batasIso!)?.toUtc()
        : null;
    if (batasParsed == null) {
      setState(() {
        _batas = null;
        _sisa = Duration.zero;
      });
      return;
    }

    final serverParsed = widget.waktuServerIso != null
        ? DateTime.tryParse(widget.waktuServerIso!)?.toUtc()
        : null;
    final sekarangLokal = DateTime.now().toUtc();

    _batas = batasParsed;
    _offsetServer = serverParsed != null
        ? serverParsed.difference(sekarangLokal)
        : Duration.zero;

    _hitungSisa();

    if (_sisa > Duration.zero) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        _hitungSisa();
      });
    }
  }

  void _hitungSisa() {
    if (_batas == null) return;
    final sekarangServer = DateTime.now().toUtc().add(_offsetServer);
    final selisih = _batas!.difference(sekarangServer);

    if (selisih <= Duration.zero) {
      _timer?.cancel();
      setState(() => _sisa = Duration.zero);
      if (!_sudahPanggilHabis) {
        _sudahPanggilHabis = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) widget.onHabis?.call();
        });
      }
      return;
    }

    setState(() => _sisa = selisih);
  }

  @override
  Widget build(BuildContext context) {
    if (_batas == null) return const SizedBox.shrink();

    final sudahHabis = _sisa <= Duration.zero;
    final hampirHabis =
        !sudahHabis && _sisa < widget.merahSaatKurangDari;
    final sisaTeks = formatSisaHitungMundur(_sisa);

    if (widget.builder != null) {
      return widget.builder!(context, sisaTeks, hampirHabis, sudahHabis);
    }

    final warna = (sudahHabis || hampirHabis)
        ? widget.warnaMerah
        : (widget.warnaNormal ?? const Color(0xFF2F5D34));
    final teksTampil =
        sudahHabis ? widget.teksHabis : '${widget.awalan}$sisaTeks${widget.akhiran}';

    return Text(
      teksTampil,
      style: (widget.style ?? const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700))
          .copyWith(color: warna),
    );
  }
}
