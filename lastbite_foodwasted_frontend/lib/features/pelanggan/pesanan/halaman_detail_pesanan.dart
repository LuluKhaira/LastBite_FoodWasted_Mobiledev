import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/tema/tema_lb.dart';
import '../../../services/osm_service.dart';
import '../beranda/api_service.dart';
import '../peta/halaman_rute_toko.dart';
import '../peta/model_rute_pesanan.dart';
import 'halaman_beri_nilai.dart';
import 'widgets/dialog_pesanan.dart';
import 'widgets/kartu_pesanan.dart';
import 'widgets/kartu_riwayat.dart';
import 'widgets/lembar_nota.dart';

/// Halaman Detail Pesanan Pelanggan.
/// Selalu mengambil ulang data dari API setiap dibuka, menangani hitung mundur
/// dan berbagi lokasi pelanggan ke toko selama status = siap diambil.
class HalamanDetailPesananPelanggan extends StatefulWidget {
  final String kode;
  final Map<String, dynamic>? dataAwal;

  const HalamanDetailPesananPelanggan({
    super.key,
    required this.kode,
    this.dataAwal,
  });

  @override
  State<HalamanDetailPesananPelanggan> createState() =>
      _HalamanDetailPesananPelangganState();
}

class _HalamanDetailPesananPelangganState
    extends State<HalamanDetailPesananPelanggan> with WidgetsBindingObserver {
  Map<String, dynamic>? _p;
  bool _loading = true;
  String? _error;

  bool _berbagiLokasiAktif = false;
  bool _sudahTanyaLokasi = false;
  bool _appDiForeground = true;
  Timer? _timerLokasi;
  Timer? _timerRefresh;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _p = widget.dataAwal;
    _muatDetail();
    _timerRefresh =
        Timer.periodic(const Duration(seconds: 10), (_) => _muatDetail(diam: true));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appDiForeground = state == AppLifecycleState.resumed;
    if (_appDiForeground && _berbagiLokasiAktif) {
      _kirimLokasiSekali();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timerLokasi?.cancel();
    _timerRefresh?.cancel();
    super.dispose();
  }

  bool _isSiap(Map<String, dynamic>? data) {
    final s = '${data?['status'] ?? ''}'.toLowerCase();
    return s == 'siap' || s == 'ready_for_pickup';
  }

  bool _isAktifTab(Map<String, dynamic> p) {
    final s = '${p['status'] ?? ''}'.toLowerCase();
    final aktifStatus = s == 'menunggu' || s == 'diproses' || s == 'siap';
    final sb = '${p['status_bayar'] ?? ''}'.toLowerCase();
    return aktifStatus && (sb == 'lunas' || sb == 'menunggu' || sb == 'belum');
  }

  Future<void> _muatDetail({bool diam = false}) async {
    if (!diam && mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final d = await ApiService.getDetailPesanan(widget.kode);
      if (!mounted) return;
      final siapSekarang = _isSiap(d);
      final serverBerbagi = d['berbagi_lokasi'] == true;

      setState(() {
        _p = d;
        _loading = false;
        _error = null;
        if (siapSekarang && serverBerbagi) {
          _berbagiLokasiAktif = true;
        } else if (!siapSekarang) {
          _berbagiLokasiAktif = false;
          _timerLokasi?.cancel();
        }
      });

      if (siapSekarang && _berbagiLokasiAktif) {
        _mulaiTimerLokasi();
      } else if (siapSekarang && !serverBerbagi && !_sudahTanyaLokasi) {
        _sudahTanyaLokasi = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _tanyaPersetujuanLokasi();
        });
      }
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString().replaceFirst('Exception: ', '');
      if (!diam) {
        setState(() {
          _loading = false;
          _error = msg;
        });
      }
    }
  }

  Future<void> _tanyaPersetujuanLokasi() async {
    final setuju = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Bagikan Lokasi ke Toko?',
          style: LbText.heading(16, weight: FontWeight.w700),
        ),
        content: Text(
          'Bagikan lokasimu ke toko agar mereka tahu kamu sedang menuju ke sana?',
          style: LbText.body(13.5, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Tidak'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: LbColors.forest,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Bagikan'),
          ),
        ],
      ),
    );
    if (setuju == true && mounted) {
      await _aktifkanBerbagiLokasi();
    }
  }

  Future<void> _aktifkanBerbagiLokasi() async {
    final gpsRes = await OsmService.getCurrentLocation(requestPermission: true);
    if (!mounted) return;

    if (!gpsRes.isOk || gpsRes.position == null) {
      final pesan = gpsRes.status == GpsStatus.serviceDisabled
          ? 'GPS perangkat mati. Nyalakan lokasi untuk membagikan posisimu ke toko.'
          : (gpsRes.message ?? 'Izin lokasi ditolak. Pesanan tetap berjalan normal.');
      _snack(pesan);
      if (gpsRes.status == GpsStatus.permissionDeniedForever) {
        await Geolocator.openAppSettings();
      }
      return;
    }

    setState(() => _berbagiLokasiAktif = true);
    await _kirimLokasiSekali(posisiAwal: gpsRes.position);
    _mulaiTimerLokasi();
    _snack('Lokasimu dibagikan ke toko');
  }

  void _mulaiTimerLokasi() {
    _timerLokasi?.cancel();
    _timerLokasi = Timer.periodic(const Duration(seconds: 20), (_) {
      if (!mounted || !_berbagiLokasiAktif || !_appDiForeground) return;
      _kirimLokasiSekali();
    });
  }

  Future<void> _kirimLokasiSekali({dynamic posisiAwal}) async {
    if (!_appDiForeground || !_berbagiLokasiAktif || !_isSiap(_p)) return;
    try {
      final pos = posisiAwal ??
          (await OsmService.getCurrentLocation(requestPermission: false))
              .position;
      if (pos == null) return;
      await ApiService.perbaruiLokasiPesanan(
        widget.kode,
        berbagiLokasi: true,
        lat: pos.latitude,
        lng: pos.longitude,
      );
    } catch (_) {}
  }

  Future<void> _hentikanBerbagiLokasi() async {
    _timerLokasi?.cancel();
    if (mounted) setState(() => _berbagiLokasiAktif = false);
    try {
      await ApiService.hentikanLokasiPesanan(widget.kode);
      _snack('Berbagi lokasi dihentikan.');
    } catch (e) {
      _snack(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  void _snack(String t) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: LbColors.forest,
        content: Text(t, style: LbText.body(13, color: Colors.white)),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final p = _p;

    return Scaffold(
      backgroundColor: LbColors.offWhite,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: LbColors.forest,
        title: Text(
          'Detail Pesanan',
          style: LbText.heading(16.5, weight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () => _muatDetail(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _loading && p == null
          ? const Center(
              child: CircularProgressIndicator(color: LbColors.forest),
            )
          : _error != null && p == null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: () => _muatDetail(),
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: () => _muatDetail(),
                  color: LbColors.forest,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                    children: [
                      if (_isAktifTab(p!))
                        KartuPesananAktif(
                          p: p,
                          onMaps: () {
                            final ruteData = DataRutePesanan.fromOrderMap(p);
                            if (!ruteData.bolehBukaRute) {
                              _snack(ruteData.alasanTidakBisaRute);
                              return;
                            }
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    HalamanRuteToko(pesanan: ruteData),
                              ),
                            );
                          },
                          onHubungi: () async {
                            var no = '${p['telp_toko'] ?? ''}'
                                .replaceAll(RegExp(r'[^0-9]'), '');
                            if (no.isEmpty) {
                              return _snack('Nomor telepon toko belum tersedia');
                            }
                            if (no.startsWith('0')) no = '62${no.substring(1)}';
                            await launchUrl(Uri.parse('https://wa.me/$no'),
                                webOnlyWindowName: '_blank');
                          },
                          onBayar: () => _snack('Lanjutkan pembayaran lewat daftar Pesanan.'),
                          onCek: () => _muatDetail(),
                          onBatal: () async {
                            final ya = await dialogKonfirmasiBatal(
                                context, (p['total'] as num?)?.toInt() ?? 0);
                            if (!ya) return;
                            try {
                              final res =
                                  await ApiService.batalPesanan(widget.kode);
                              final msg = (res['message'] ?? '').toString().trim();
                              _snack(msg.isNotEmpty
                                  ? msg
                                  : 'Pesanan berhasil dibatalkan.');
                              _muatDetail();
                            } catch (e) {
                              _snack(
                                  e.toString().replaceFirst('Exception: ', ''));
                              _muatDetail();
                            }
                          },
                          onDisalin: (k) =>
                              _snack('Kode pengambilan $k berhasil disalin'),
                          onWaktuHabis: () => _muatDetail(diam: true),
                          sedangBerbagiLokasi: _berbagiLokasiAktif,
                          onToggleBerbagiLokasi: _isSiap(p)
                              ? () => _berbagiLokasiAktif
                                  ? _hentikanBerbagiLokasi()
                                  : _tanyaPersetujuanLokasi()
                              : null,
                        )
                      else
                        KartuRiwayat(
                          p: p,
                          onNota: () => tampilLembarNota(context, p),
                          onNilai: () async {
                            final ok = await Navigator.push<bool>(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => HalamanBeriNilai.dariMap(p)),
                            );
                            if (ok == true) _muatDetail();
                          },
                        ),
                    ],
                  ),
                ),
    );
  }
}
