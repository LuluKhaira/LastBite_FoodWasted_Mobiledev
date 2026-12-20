import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/tema/tema_lb.dart';
import '../../../services/osm_service.dart';
import 'model_rute_pesanan.dart';
import 'widgets/kartu_info_rute_toko.dart';

/// Halaman peta pengarah ke toko khusus setelah pelanggan menyelesaikan pemesanan.
/// Menampilkan posisi pelanggan, marker toko pesanan, rute jalan kaki OSRM,
/// estimasi jarak & waktu, nama toko, serta batas waktu ambil.
class HalamanRuteToko extends StatefulWidget {
  final DataRutePesanan pesanan;

  const HalamanRuteToko({
    super.key,
    required this.pesanan,
  });

  @override
  State<HalamanRuteToko> createState() => _HalamanRuteTokoState();
}

class _HalamanRuteTokoState extends State<HalamanRuteToko> {
  final MapController _mapController = MapController();

  LatLng _posisiPembeli = OsmService.batamCenter;
  bool _loadingLokasi = true;
  bool _loadingRute = false;
  bool _tileError = false;
  bool _gpsMati = false;
  bool _izinDitolakPermanen = false;
  String? _pesanLokasi;
  String? _pesanErrorRute;
  OsmRouteResult? _rute;

  @override
  void initState() {
    super.initState();
    if (widget.pesanan.punyaKoordinat && widget.pesanan.bolehBukaRute) {
      _muatLokasiDanRute();
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _muatLokasiDanRute() async {
    await _ambilLokasiPembeli(mintaIzinJikaPerlu: true);
    await _muatRute();
  }

  Future<void> _ambilLokasiPembeli({bool mintaIzinJikaPerlu = true}) async {
    setState(() {
      _loadingLokasi = true;
      _pesanLokasi = null;
    });

    final res = await OsmService.getCurrentLocation(
      requestPermission: mintaIzinJikaPerlu,
    );
    if (!mounted) return;

    if (res.isOk && res.position != null) {
      setState(() {
        _posisiPembeli = res.position!;
        _loadingLokasi = false;
        _gpsMati = false;
        _izinDitolakPermanen = false;
        _pesanLokasi = null;
      });
    } else {
      setState(() {
        _loadingLokasi = false;
        _gpsMati = res.status == GpsStatus.serviceDisabled;
        _izinDitolakPermanen =
            res.status == GpsStatus.permissionDeniedForever;
        _pesanLokasi = res.message ??
            'Izin lokasi belum aktif. Menghitung estimasi dari pusat Batam.';
      });
    }
  }

  Future<void> _muatRute() async {
    final tujuan = widget.pesanan.tujuanLatLng;
    if (tujuan == null) return;

    setState(() {
      _loadingRute = true;
      _pesanErrorRute = null;
    });

    try {
      final hasil = await OsmService.getWalkingRoute(_posisiPembeli, tujuan);
      if (!mounted) return;

      setState(() {
        _rute = hasil;
        _loadingRute = false;
        _pesanErrorRute = hasil.isFallbackStraightLine
            ? 'Gagal memuat rute OSRM. Menampilkan garis estimasi jarak langsung.'
            : null;
      });

      final bounds = LatLngBounds.fromPoints([
        _posisiPembeli,
        tujuan,
        ...hasil.points,
      ]);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        try {
          _mapController.fitCamera(
            CameraFit.bounds(
              bounds: bounds,
              padding: const EdgeInsets.fromLTRB(48, 120, 48, 250),
            ),
          );
        } catch (_) {}
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingRute = false;
        _pesanErrorRute = 'Gagal memuat rute ke toko. Periksa koneksi internetmu.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final pesanan = widget.pesanan;

    if (!pesanan.bolehBukaRute) {
      return Scaffold(
        backgroundColor: LbColors.offWhite,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          foregroundColor: LbColors.forest,
          title: Text(
            'Petunjuk Arah Toko',
            style: LbText.heading(16, weight: FontWeight.w700),
          ),
        ),
        body: _statusKosong(
          ikon: Icons.lock_clock_outlined,
          judul: 'Petunjuk Arah Tidak Tersedia',
          pesan: pesanan.alasanTidakBisaRute,
        ),
      );
    }

    final tujuan = pesanan.tujuanLatLng;
    if (tujuan == null) {
      return Scaffold(
        backgroundColor: LbColors.offWhite,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          foregroundColor: LbColors.forest,
          title: Text(
            'Petunjuk Arah Toko',
            style: LbText.heading(16, weight: FontWeight.w700),
          ),
        ),
        body: _statusKosong(
          ikon: Icons.location_off_outlined,
          judul: 'Koordinat Toko Belum Tersedia',
          pesan:
              'Toko ${pesanan.namaToko} belum mengatur pin lokasi di peta. '
              'Kamu tetap dapat menuju alamat berikut:\n${pesanan.alamat}',
        ),
      );
    }

    return Scaffold(
      backgroundColor: LbColors.offWhite,
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: tujuan,
              initialZoom: 15.0,
              minZoom: 5,
              maxZoom: 19,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName:
                    'com.example.lastbite_foodwasted_mobiledev',
                maxZoom: 19,
                errorTileCallback: (_, _, _) {
                  if (mounted && !_tileError) {
                    setState(() => _tileError = true);
                  }
                },
              ),
              if (_rute != null)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _rute!.points,
                      strokeWidth: 5.5,
                      borderStrokeWidth: 2,
                      borderColor: Colors.white,
                      color: const Color(0xFF2E7D32),
                      pattern: _rute!.isFallbackStraightLine
                          ? StrokePattern.dashed(segments: const [8, 6])
                          : const StrokePattern.solid(),
                    ),
                  ],
                ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: _posisiPembeli,
                    width: 44,
                    height: 44,
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF1976D2).withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          color: const Color(0xFF1976D2),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                        ),
                      ),
                    ),
                  ),
                  Marker(
                    point: tujuan,
                    width: 48,
                    height: 48,
                    alignment: Alignment.topCenter,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: LbColors.forest,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2.5),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.25),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.storefront_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
              RichAttributionWidget(
                attributions: [
                  TextSourceAttribution(
                    '© OpenStreetMap contributors',
                    onTap: () {},
                  ),
                ],
              ),
            ],
          ),

          // Header + Banner Izin/GPS/Tile Error
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.10),
                          blurRadius: 12,
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(
                            Icons.arrow_back_rounded,
                            color: LbColors.forest,
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Petunjuk Arah ke Toko',
                                style: LbText.heading(
                                  14.5,
                                  weight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                _loadingLokasi
                                    ? 'Mencari lokasimu...'
                                    : 'Menuju ${pesanan.namaToko}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: LbText.body(11.5),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Muat ulang lokasi & rute',
                          onPressed: _muatLokasiDanRute,
                          icon: _loadingLokasi
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: LbColors.sageDeep,
                                  ),
                                )
                              : const Icon(
                                  Icons.my_location_rounded,
                                  color: LbColors.sageDeep,
                                ),
                        ),
                      ],
                    ),
                  ),

                  if (_pesanLokasi != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF8E1),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: LbColors.peach.withValues(alpha: 0.6),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.location_off_outlined,
                            size: 18,
                            color: LbColors.peachDeep,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _pesanLokasi!,
                              style: LbText.body(
                                11.5,
                                color: LbColors.forest,
                                weight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (_gpsMati || _izinDitolakPermanen)
                            TextButton(
                              onPressed: () {
                                if (_gpsMati) {
                                  Geolocator.openLocationSettings();
                                } else {
                                  Geolocator.openAppSettings();
                                }
                              },
                              child: const Text('Pengaturan'),
                            )
                          else
                            TextButton(
                              onPressed: _muatLokasiDanRute,
                              child: const Text('Coba Lagi'),
                            ),
                        ],
                      ),
                    ),
                  ],

                  if (_tileError) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFEBEE),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.red.shade200),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.wifi_off_rounded,
                            size: 18,
                            color: Colors.red,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Sebagian ubin peta gagal dimuat. Periksa koneksi internetmu.',
                              style: LbText.body(
                                11.5,
                                color: Colors.red.shade900,
                                weight: FontWeight.w600,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              setState(() => _tileError = false);
                              _muatRute();
                            },
                            child: const Text('Coba Lagi'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // Kartu info rute toko di bagian bawah
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: KartuInfoRuteToko(
              pesanan: pesanan,
              rute: _rute,
              loadingRute: _loadingRute,
              pesanErrorRute: _pesanErrorRute,
              onCobaLagiRute: _muatRute,
              onBukaMapsEksternal: () {
                OsmService.openExternalMaps(
                  tujuan,
                  label: pesanan.namaToko,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusKosong({
    required IconData ikon,
    required String judul,
    required String pesan,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: LbColors.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(ikon, size: 46, color: LbColors.peachDeep),
              const SizedBox(height: 12),
              Text(
                judul,
                textAlign: TextAlign.center,
                style: LbText.heading(16, weight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                pesan,
                textAlign: TextAlign.center,
                style: LbText.body(13, height: 1.45),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: LbColors.forest,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text('Kembali'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
