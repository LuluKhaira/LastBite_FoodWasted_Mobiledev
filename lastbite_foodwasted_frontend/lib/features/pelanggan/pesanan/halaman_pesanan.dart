import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../services/osm_service.dart';
import '../beranda/api_service.dart';
import '../beranda/lb_nav.dart';
import '../pembayaran/halaman_menunggu_pembayaran.dart';
import '../pembayaran/halaman_pembayaran_berhasil.dart';
import '../pembayaran/halaman_pesanan_kedaluwarsa.dart';
import '../pembayaran/model_hasil_pembayaran.dart';
import '../pembayaran/service_polling_pembayaran.dart';
import '../peta/halaman_rute_toko.dart';
import '../peta/model_rute_pesanan.dart';
import 'halaman_detail_pesanan.dart';
import 'widgets/dialog_pesanan.dart';
import 'widgets/kartu_pesanan.dart';
import 'widgets/kartu_riwayat.dart';
import 'widgets/lembar_nota.dart';
import 'widgets/tab_pesanan.dart';
import 'halaman_beri_nilai.dart';
import '../beranda/beranda_widgets.dart';

/// Halaman "Pesanan Saya". Menggunakan header hijau bergradasi agar konsisten.
class PesananScreen extends StatefulWidget {
  final bool denganNavbar;

  const PesananScreen({super.key, this.denganNavbar = true});
  @override
  State<PesananScreen> createState() => _PesananScreenState();
}

class _PesananScreenState extends State<PesananScreen>
    with WidgetsBindingObserver {
  List<Map<String, dynamic>> _data = [];
  bool _loading = true;
  int _tab = 0; // 0 aktif, 1 riwayat
  Timer? _timer;
  Timer? _timerLokasi;
  bool _menyegarkan = false;
  bool _appDiForeground = true;
  final Set<String> _sudahDitanyaLokasi = {};
  final Set<String> _pesananBerbagiLokasi = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _muat();
    _timer =
        Timer.periodic(const Duration(seconds: 6), (_) => _muat(diam: true));
    _timerLokasi = Timer.periodic(
        const Duration(seconds: 20), (_) => _kirimLokasiSemuaAktif());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appDiForeground = state == AppLifecycleState.resumed;
    if (_appDiForeground && _pesananBerbagiLokasi.isNotEmpty) {
      _kirimLokasiSemuaAktif();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _timerLokasi?.cancel();
    super.dispose();
  }

  Future<void> _muat({bool diam = false}) async {
    try {
      final d = await ApiService.getPesanan();
      if (mounted) {
        setState(() {
          _data = d;
          _loading = false;
        });
        _sinkronkanBerbagiLokasi(d);
      }
    } catch (e) {
      if (mounted && !diam) {
        setState(() => _loading = false);
        _snack(e.toString().replaceFirst('Exception: ', ''));
      }
    }
  }

  void _sinkronkanBerbagiLokasi(List<Map<String, dynamic>> list) {
    final siapKodes = <String>{};
    String? kodePerluDitanya;

    for (final p in list) {
      final kode = '${p['kode'] ?? ''}';
      final st = '${p['status'] ?? ''}'.toLowerCase();
      final isSiap = st == 'siap' || st == 'ready_for_pickup';
      if (!isSiap || kode.isEmpty) continue;

      siapKodes.add(kode);
      if (p['berbagi_lokasi'] == true) {
        _pesananBerbagiLokasi.add(kode);
      } else if (!_sudahDitanyaLokasi.contains(kode) &&
          kodePerluDitanya == null) {
        kodePerluDitanya = kode;
      }
    }

    // Hentikan otomatis bila pesanan sudah final / bukan siap diambil
    _pesananBerbagiLokasi.removeWhere((k) => !siapKodes.contains(k));

    if (kodePerluDitanya != null) {
      _sudahDitanyaLokasi.add(kodePerluDitanya);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _tanyaPersetujuanBerbagi(kodePerluDitanya!);
      });
    }
  }

  Future<void> _tanyaPersetujuanBerbagi(String kode) async {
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
      await _mulaiBerbagiUntuk(kode);
    }
  }

  Future<void> _mulaiBerbagiUntuk(String kode) async {
    final gpsRes = await OsmService.getCurrentLocation(requestPermission: true);
    if (!mounted) return;

    if (!gpsRes.isOk || gpsRes.position == null) {
      final msg = gpsRes.status == GpsStatus.serviceDisabled
          ? 'GPS perangkat mati. Nyalakan GPS untuk membagikan lokasi ke toko.'
          : (gpsRes.message ?? 'Izin lokasi ditolak. Pesanan tetap berjalan normal.');
      _snack(msg);
      if (gpsRes.status == GpsStatus.permissionDeniedForever) {
        await Geolocator.openAppSettings();
      }
      return;
    }

    setState(() => _pesananBerbagiLokasi.add(kode));
    try {
      await ApiService.perbaruiLokasiPesanan(
        kode,
        berbagiLokasi: true,
        lat: gpsRes.position!.latitude,
        lng: gpsRes.position!.longitude,
      );
      _snack('Lokasimu dibagikan ke toko');
    } catch (_) {}
  }

  Future<void> _hentikanBerbagiUntuk(String kode) async {
    setState(() => _pesananBerbagiLokasi.remove(kode));
    try {
      await ApiService.hentikanLokasiPesanan(kode);
      _snack('Berbagi lokasi dihentikan.');
    } catch (_) {}
  }

  Future<void> _kirimLokasiSemuaAktif() async {
    if (!_appDiForeground || _pesananBerbagiLokasi.isEmpty) return;
    final gps = await OsmService.getCurrentLocation(requestPermission: false);
    if (!gps.isOk || gps.position == null) return;

    for (final kode in _pesananBerbagiLokasi.toList()) {
      try {
        await ApiService.perbaruiLokasiPesanan(
          kode,
          berbagiLokasi: true,
          lat: gps.position!.latitude,
          lng: gps.position!.longitude,
        );
      } catch (_) {}
    }
  }

  Future<void> _segarkan() async {
    if (_menyegarkan) return;
    setState(() => _menyegarkan = true);
    await _muat();
    if (!mounted) return;
    setState(() => _menyegarkan = false);
    _snack('Pesanan diperbarui');
  }

  void _snack(String t) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: LbColors.forest,
          content: Text(t, style: LbText.body(13, color: Colors.white))));
  }

  bool _aktif(Map p) =>
      (p['status'] == 'menunggu' ||
          p['status'] == 'diproses' ||
          p['status'] == 'siap' ||
          p['status'] == 'WAITING_PREPARATION' ||
          p['status'] == 'IN_PREPARATION' ||
          p['status'] == 'READY_FOR_PICKUP') &&
      (p['status_bayar'] == 'lunas' ||
          p['status_bayar'] == 'menunggu' ||
          p['status_bayar'] == 'belum');

  List<Map<String, dynamic>> get _aktifList => _data.where(_aktif).toList();
  List<Map<String, dynamic>> get _riwayatList =>
      _data.where((p) => !_aktif(p)).toList();

  @override
  Widget build(BuildContext context) {
    final list = _tab == 0 ? _aktifList : _riwayatList;

    return Scaffold(
      backgroundColor: LbColors.offWhite,
      bottomNavigationBar: widget.denganNavbar
          ? LbBottomNav(
              currentIndex: 2,
              onTap: (i) {
                if (i != 2) LbNav.go(context, from: 2, to: i);
              },
            )
          : null,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => _muat(),
          color: LbColors.forest,
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              // ---------- HEADER HIJAU PESANAN ----------
              LbHeaderHijau(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pesanan Saya',
                            style: LbText.heading(22, weight: FontWeight.w700, color: Colors.white),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Pantau status dan pengambilan paket makananmu',
                            style: LbText.body(13, color: Colors.white70),
                          ),
                        ],
                      ),
                      _tombolSegarkan(),
                    ],
                  ),
                ],
              ),
              
              // ---------- ISI KONTEN PESANAN ----------
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                child: Column(
                  children: [
                    TabPesanan(
                      tab: _tab,
                      jumlahAktif: _aktifList.length,
                      jumlahRiwayat: _riwayatList.length,
                      onGanti: (i) => setState(() => _tab = i),
                    ),
                    const SizedBox(height: 16),
                    if (_loading)
                      const Padding(
                          padding: EdgeInsets.all(40),
                          child: Center(
                              child: CircularProgressIndicator(
                                  color: LbColors.forest)))
                    else if (list.isEmpty)
                      _kosong()
                    else
                      for (final p in list)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: _tab == 0
                              ? KartuPesananAktif(
                                  p: p,
                                  onMaps: () => _bukaMaps(p),
                                  onHubungi: () => _hubungi(p),
                                  onBayar: () => _bayar(p),
                                  onCek: () => _cekBayar(p),
                                  onBatal: () => _batal(p),
                                  onDisalin: (kode) => _snack(
                                      'Kode pengambilan $kode berhasil disalin'),
                                  onWaktuHabis: () => _muat(diam: true),
                                  sedangBerbagiLokasi: _pesananBerbagiLokasi
                                      .contains('${p['kode'] ?? ''}'),
                                  onToggleBerbagiLokasi: () {
                                    final kode = '${p['kode'] ?? ''}';
                                    if (_pesananBerbagiLokasi.contains(kode)) {
                                      _hentikanBerbagiUntuk(kode);
                                    } else {
                                      _tanyaPersetujuanBerbagi(kode);
                                    }
                                  },
                                  onDetail: () async {
                                    await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            HalamanDetailPesananPelanggan(
                                          kode: '${p['kode'] ?? ''}',
                                          dataAwal: p,
                                        ),
                                      ),
                                    );
                                    if (mounted) _muat(diam: true);
                                  },
                                )
                              : KartuRiwayat(
                                  p: p,
                                  onNota: () => tampilLembarNota(context, p),
                                  onNilai: () => _beriNilai(p),
                                ),
                        ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tombolSegarkan() => GestureDetector(
        onTap: _segarkan,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.2),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withValues(alpha: 0.35), width: 1.5),
          ),
          child: _menyegarkan
              ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.refresh_rounded,
                  color: Colors.white, size: 24),
        ),
      );

  Widget _kosong() => Padding(
        padding: const EdgeInsets.all(40),
        child: Center(
          child: Column(
            children: [
              Icon(
                _tab == 0
                    ? Icons.takeout_dining_outlined
                    : Icons.history_rounded,
                size: 48,
                color: LbColors.textGrey.withValues(alpha: 0.5),
              ),
              const SizedBox(height: 10),
              Text(
                _tab == 0
                    ? 'Belum ada pesanan aktif'
                    : 'Belum ada riwayat pesanan',
                style: LbText.body(14),
              ),
            ],
          ),
        ),
      );

  Future<void> _bayar(Map p) async {
    try {
      final kode = '${p['kode']}';
      final bayar = await ApiService.buatPembayaranDetail(kode);
      final url = (bayar['redirect_url'] ?? '').toString();
      final rawExpiry = bayar['bayar_kedaluwarsa_at']?.toString();
      final menit = (bayar['expiry_minutes'] as num?)?.toInt() ?? 15;
      final kedaluwarsa = (rawExpiry != null && rawExpiry.isNotEmpty)
          ? (DateTime.tryParse(rawExpiry)?.toLocal() ??
              DateTime.now().add(Duration(minutes: menit)))
          : DateTime.now().add(Duration(minutes: menit));
      await launchUrl(Uri.parse(url), webOnlyWindowName: '_blank');
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => HalamanMenungguPembayaran(
            kode: kode,
            namaPaket: '${p['produk'] ?? 'Paket Makanan'}',
            nominalTotal: (p['total'] as num?)?.toInt() ?? 0,
            redirectUrl: url,
            kedaluwarsaPada: kedaluwarsa,
          ),
        ),
      );
      if (mounted) _muat();
    } catch (e) {
      _snack(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _cekBayar(Map p) async {
    try {
      final kode = '${p['kode']}';
      final res = await ApiService.cekBayarDetail(kode);
      final s = (res['status_bayar'] ?? '').toString();
      if (!mounted) return;
      if (s == 'lunas') {
        if (ServicePollingPembayaran.sudahTampilSukses(kode)) {
          _muat();
          return;
        }
        final detailMap = res['data'] is Map
            ? Map<String, dynamic>.from(res['data'] as Map)
            : Map<String, dynamic>.from(p);
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => HalamanPembayaranBerhasil(
              data: HasilPembayaranData.fromJson(detailMap),
            ),
          ),
          (_) => false,
        );
        return;
      }
      if (s == 'kedaluwarsa') {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => HalamanPesananKedaluwarsa(
              namaPaket: '${p['produk'] ?? 'Paket Makanan'}',
              nominalTotal: (p['total'] as num?)?.toInt() ?? 0,
            ),
          ),
        );
        return;
      }
      _snack('Status pembayaran: $s');
      _muat();
    } catch (e) {
      _snack(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _bukaMaps(Map p) async {
    final ruteData = DataRutePesanan.fromOrderMap(p);
    if (!ruteData.bolehBukaRute) {
      _snack(ruteData.alasanTidakBisaRute);
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => HalamanRuteToko(pesanan: ruteData),
      ),
    );
  }

  Future<void> _hubungi(Map p) async {
    var no = '${p['telp_toko'] ?? ''}'.replaceAll(RegExp(r'[^0-9]'), '');
    if (no.isEmpty) return _snack('Nomor telepon toko belum tersedia');
    if (no.startsWith('0')) no = '62${no.substring(1)}';
    await launchUrl(Uri.parse('https://wa.me/$no'),
        webOnlyWindowName: '_blank');
  }

  Future<void> _batal(Map p) async {
    final ya = await dialogKonfirmasiBatal(context, p['total'] as int);
    if (!ya) return;
    try {
      final res = await ApiService.batalPesanan('${p['kode']}');
      final msg = (res['message'] ?? '').toString().trim();
      _snack(msg.isNotEmpty
          ? msg
          : 'Pesanan berhasil dibatalkan. Dana dikembalikan penuh.');
      _muat();
    } catch (e) {
      _snack(e.toString().replaceFirst('Exception: ', ''));
      _muat();
    }
  }

   Future<void> _beriNilai(Map p) async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => HalamanBeriNilai.dariMap(p)),
    );
    if (ok == true) {
      _snack('Terima kasih atas ulasanmu!');
      _muat();
    }
  }
}