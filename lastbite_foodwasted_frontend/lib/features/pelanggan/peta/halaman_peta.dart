import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/komponen/navbar_bawah.dart';
import '../../../core/tema/tema_lb.dart';
import '../../../services/osm_service.dart';
import '../beranda/api_service.dart';
import '../beranda/detail_paket.dart';
import '../beranda/halaman_toko.dart';
import '../beranda/lb_nav.dart';
import '../beranda/widgets/gambar_jaringan.dart';
import 'model_toko_peta.dart';

class _ClusterMarkerItem {
  final LatLng center;
  final List<TokoPeta> stores;
  final bool hasCepatHabis;

  const _ClusterMarkerItem({
    required this.center,
    required this.stores,
    required this.hasCepatHabis,
  });

  bool get isCluster => stores.length > 1;
}

class HalamanPeta extends StatefulWidget {
  final bool denganNavbar;

  const HalamanPeta({
    super.key,
    this.denganNavbar = true,
  });

  @override
  State<HalamanPeta> createState() => _HalamanPetaState();
}

class _HalamanPetaState extends State<HalamanPeta> {
  static const List<int> _opsiRadius = [500, 1000, 2000, 5000];

  final MapController _mapController = MapController();
  final TextEditingController _alamatCtrl = TextEditingController();

  LatLng _posisiPembeli = OsmService.batamCenter;
  bool _pakaiGps = false;
  bool _loadingLokasi = true;
  bool _loadingToko = true;
  bool _loadingRute = false;
  bool _tileError = false;
  String? _pesanLokasi;
  String? _errorToko;
  bool _lokasiDitolakPermanen = false;
  bool _gpsMati = false;

  int _radiusMeter = 1000; // Default 1 km (ramah pejalan kaki)
  double _quantizedZoom = 14.5;

  List<TokoPeta> _semuaToko = const [];
  TokoPeta? _tokoTerpilih;
  TokoPeta? _tokoTujuanRute;
  OsmRouteResult? _ruteAktif;

  // Pencarian alamat manual jika GPS ditolak / mati
  bool _bukaCariManual = false;
  bool _loadingCariAlamat = false;
  List<OsmSearchPlace> _hasilAlamat = const [];
  Timer? _searchDebounce;
  String _labelLokasiPembeli = 'Batam Center (Default)';

  // Cache cluster agar tidak hitung ulang selama zoom & data sama
  double? _cachedClusterZoom;
  int? _cachedClusterRadius;
  int _cachedStoreSig = 0;
  List<_ClusterMarkerItem> _cachedClusters = const [];

  @override
  void initState() {
    super.initState();
    _inisialisasiPeta();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _alamatCtrl.dispose();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _inisialisasiPeta() async {
    await _perbaruiLokasiPembeli(mintaIzinJikaPerlu: true);
    await _muatTokoPeta();
  }

  Future<void> _perbaruiLokasiPembeli({bool mintaIzinJikaPerlu = true}) async {
    setState(() {
      _loadingLokasi = true;
      _pesanLokasi = null;
    });

    // Cek apakah izin belum diberikan untuk menampilkan dialog ramah terlebih dahulu
    if (mintaIzinJikaPerlu) {
      final perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied && mounted) {
        final setuju = await _tampilkanDialogIzinLokasi();
        if (!setuju) {
          if (!mounted) return;
          setState(() {
            _loadingLokasi = false;
            _pakaiGps = false;
            _pesanLokasi =
                'Menampilkan area default Batam Center. Aktifkan lokasi atau cari alamatmu.';
          });
          return;
        }
      }
    }

    final res = await OsmService.getCurrentLocation(
      requestPermission: mintaIzinJikaPerlu,
    );
    if (!mounted) return;

    if (res.isOk && res.position != null) {
      final pos = res.position!;
      setState(() {
        _posisiPembeli = pos;
        _pakaiGps = true;
        _loadingLokasi = false;
        _pesanLokasi = null;
        _lokasiDitolakPermanen = false;
        _gpsMati = false;
        _labelLokasiPembeli = 'Lokasimu Saat Ini';
      });
      _mapController.move(pos, _zoomUntukRadius(_radiusMeter));
      _hitungUlangJarakLokal();
    } else {
      setState(() {
        _loadingLokasi = false;
        _pakaiGps = false;
        _lokasiDitolakPermanen = res.status == GpsStatus.permissionDeniedForever;
        _gpsMati = res.status == GpsStatus.serviceDisabled;
        _pesanLokasi = res.message ??
            'Izin lokasi belum aktif. Menampilkan pusat Batam.';
      });
    }
  }

  Future<bool> _tampilkanDialogIzinLokasi() async {
    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        backgroundColor: Colors.white,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                color: LbColors.sageLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.directions_walk_rounded,
                color: LbColors.forest,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Temukan Makanan Terdekat',
                style: LbText.heading(16, weight: FontWeight.w700),
              ),
            ),
          ],
        ),
        content: Text(
          'LastBite membutuhkan akses lokasi untuk menampilkan toko makanan surplus yang bisa kamu jangkau dengan jalan kaki dari posisimu.',
          style: LbText.body(13.5, color: LbColors.forest, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Nanti Saja',
              style: LbText.body(13, weight: FontWeight.w700),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: LbColors.sage,
              foregroundColor: LbColors.forest,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              'Aktifkan Lokasi',
              style: LbText.heading(13, weight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    return res ?? false;
  }

  Future<void> _muatTokoPeta() async {
    setState(() {
      _loadingToko = true;
      _errorToko = null;
    });

    try {
      final raw = await ApiService.getPetaToko(
        lat: _posisiPembeli.latitude,
        lng: _posisiPembeli.longitude,
      );
      if (!mounted) return;
      final parsed = raw.map(TokoPeta.fromJson).toList();
      _urutkanToko(parsed);
      setState(() {
        _semuaToko = parsed;
        _loadingToko = false;
        _invalidateClusterCache();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingToko = false;
        _errorToko = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  void _hitungUlangJarakLokal() {
    if (_semuaToko.isEmpty) return;
    final updated = _semuaToko.map((t) {
      final meter = OsmService.haversineMeter(_posisiPembeli, t.latLng);
      final walkMin = OsmService.estimasiJalanMenit(meter);
      return t.copyWithDistance(meter, walkMin);
    }).toList();
    _urutkanToko(updated);
    setState(() {
      _semuaToko = updated;
      _invalidateClusterCache();
    });
  }

  void _urutkanToko(List<TokoPeta> list) {
    list.sort((a, b) {
      if (a.cepatHabis != b.cepatHabis) {
        return a.cepatHabis ? -1 : 1;
      }
      return a.jarakMeter.compareTo(b.jarakMeter);
    });
  }

  List<TokoPeta> get _tokoDalamRadius =>
      _semuaToko.where((t) => t.jarakMeter <= _radiusMeter).toList();

  double _zoomUntukRadius(int radiusMeter) {
    switch (radiusMeter) {
      case 500:
        return 15.8;
      case 1000:
        return 14.8;
      case 2000:
        return 13.7;
      case 5000:
        return 12.4;
      default:
        return 14.5;
    }
  }

  void _pilihRadius(int radiusBaru) {
    setState(() {
      _radiusMeter = radiusBaru;
      _invalidateClusterCache();
    });
    final targetZoom = _zoomUntukRadius(radiusBaru);
    _mapController.move(_posisiPembeli, targetZoom);
  }

  void _invalidateClusterCache() {
    _cachedClusterZoom = null;
    _cachedClusterRadius = null;
  }

  /// Spatial pixel clustering berbasis proyeksi Mercator pada zoom terkuantisasi.
  /// Menghindari spam render di perangkat kelas menengah saat user menggeser peta.
  List<_ClusterMarkerItem> _dapatkanClusters(List<TokoPeta> stores) {
    final sig = stores.fold<int>(0, (p, e) => p ^ e.idMitra ^ e.jarakMeter);
    if (_cachedClusterZoom == _quantizedZoom &&
        _cachedClusterRadius == _radiusMeter &&
        _cachedStoreSig == sig) {
      return _cachedClusters;
    }

    const double thresholdPx = 48.0;
    const crs = Epsg3857();
    final zoom = _quantizedZoom;

    final pixelPoints = <Offset>[
      for (final s in stores) crs.latLngToOffset(s.latLng, zoom),
    ];

    final visited = List<bool>.filled(stores.length, false);
    final result = <_ClusterMarkerItem>[];

    for (var i = 0; i < stores.length; i++) {
      if (visited[i]) continue;
      visited[i] = true;

      final group = <TokoPeta>[stores[i]];
      double sumLat = stores[i].latitude;
      double sumLng = stores[i].longitude;
      bool adaCepatHabis = stores[i].cepatHabis;

      for (var j = i + 1; j < stores.length; j++) {
        if (visited[j]) continue;
        final dx = pixelPoints[i].dx - pixelPoints[j].dx;
        final dy = pixelPoints[i].dy - pixelPoints[j].dy;
        if (math.sqrt(dx * dx + dy * dy) <= thresholdPx) {
          visited[j] = true;
          group.add(stores[j]);
          sumLat += stores[j].latitude;
          sumLng += stores[j].longitude;
          adaCepatHabis = adaCepatHabis || stores[j].cepatHabis;
        }
      }

      result.add(
        _ClusterMarkerItem(
          center: LatLng(sumLat / group.length, sumLng / group.length),
          stores: group,
          hasCepatHabis: adaCepatHabis,
        ),
      );
    }

    _cachedClusterZoom = zoom;
    _cachedClusterRadius = _radiusMeter;
    _cachedStoreSig = sig;
    _cachedClusters = result;
    return result;
  }

  Future<void> _tampilkanRuteJalanKaki(TokoPeta toko) async {
    setState(() {
      _loadingRute = true;
      _tokoTujuanRute = toko;
      _tokoTerpilih = toko;
    });

    final route = await OsmService.getWalkingRoute(_posisiPembeli, toko.latLng);
    if (!mounted) return;

    setState(() {
      _ruteAktif = route;
      _loadingRute = false;
    });

    final bounds = LatLngBounds.fromPoints([_posisiPembeli, toko.latLng, ...route.points]);
    _mapController.fitCamera(
      CameraFit.bounds(
        bounds: bounds,
        padding: const EdgeInsets.fromLTRB(48, 130, 48, 280),
      ),
    );

    if (route.isFallbackStraightLine && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: LbColors.forest,
          content: Text(
            'Server rute sedang sibuk. Menampilkan garis estimasi jarak langsung.',
            style: LbText.body(12.5, color: Colors.white),
          ),
        ),
      );
    }
  }

  void _tutupRute() {
    setState(() {
      _ruteAktif = null;
      _tokoTujuanRute = null;
    });
  }

  void _onCariAlamatManual(String teks) {
    _searchDebounce?.cancel();
    final q = teks.trim();
    if (q.length < 3) {
      setState(() {
        _hasilAlamat = const [];
        _loadingCariAlamat = false;
      });
      return;
    }

    _searchDebounce = Timer(const Duration(milliseconds: 500), () async {
      if (!mounted) return;
      setState(() => _loadingCariAlamat = true);
      try {
        final list = await OsmService.searchAddress(q);
        if (!mounted) return;
        setState(() {
          _hasilAlamat = list;
          _loadingCariAlamat = false;
        });
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _loadingCariAlamat = false;
          _hasilAlamat = const [];
        });
      }
    });
  }

  void _pilihAlamatManual(OsmSearchPlace place) {
    FocusScope.of(context).unfocus();
    setState(() {
      _posisiPembeli = place.latLng;
      _pakaiGps = false;
      _bukaCariManual = false;
      _hasilAlamat = const [];
      _labelLokasiPembeli = place.shortName;
      _pesanLokasi = null;
    });
    _mapController.move(place.latLng, _zoomUntukRadius(_radiusMeter));
    _hitungUlangJarakLokal();
    _muatTokoPeta();
  }

  void _bukaDetailTokoSheet(TokoPeta toko) {
    setState(() => _tokoTerpilih = toko);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: LbColors.sageLight,
                    child: Text(
                      toko.inisial,
                      style: LbText.heading(16, weight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                toko.namaUsaha,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: LbText.heading(16, weight: FontWeight.w700),
                              ),
                            ),
                            if (toko.cepatHabis) ...[
                              const SizedBox(width: 6),
                              _badgeCepatHabis(),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          toko.alamat,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: LbText.body(12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _infoChip(
                    Icons.directions_walk_rounded,
                    '${OsmService.formatJarak(toko.jarakMeter)} • '
                    '${toko.estimasiJalanMenit} mnt jalan kaki',
                  ),
                  const SizedBox(width: 8),
                  _infoChip(
                    Icons.star_rounded,
                    toko.rating > 0 ? toko.rating.toStringAsFixed(1) : 'Baru',
                    iconColor: Colors.amber.shade700,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'Paket Surplus Tersedia (${toko.jumlahProdukAktif})',
                style: LbText.heading(13.5, weight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 220),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: toko.produkAktif.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final p = toko.produkAktif[i];
                    return InkWell(
                      onTap: () {
                        Navigator.pop(ctx);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => DetailPaketScreen(
                              item: p.toBahanItem(
                                namaToko: toko.namaUsaha,
                                inisialToko: toko.inisial,
                                alamatToko: toko.alamat,
                                jarakKm: toko.jarakKm,
                              ),
                            ),
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: LbColors.offWhite,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: LbColors.border),
                        ),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: SizedBox(
                                width: 52,
                                height: 52,
                                child: LbNetImage(url: p.gambar),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          p.nama,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: LbText.heading(13,
                                              weight: FontWeight.w700),
                                        ),
                                      ),
                                      if (p.cepatHabis) _badgeCepatHabis(),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Row(
                                    children: [
                                      Text(
                                        p.isSedekah ? 'Sedekah • Rp0' : _rp(p.harga),
                                        style: LbText.heading(
                                          13,
                                          weight: FontWeight.w800,
                                          color: p.isSedekah
                                              ? const Color(0xFF059669)
                                              : LbColors.sageDeep,
                                        ),
                                      ),
                                      if (p.adaDiskon) ...[
                                        const SizedBox(width: 6),
                                        Text(
                                          _rp(p.hargaAsli),
                                          style: LbText.body(11).copyWith(
                                            decoration:
                                                TextDecoration.lineThrough,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Sisa ${p.stok} paket • ${p.batasAmbil}',
                                    style: LbText.body(11),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right_rounded,
                                color: LbColors.textGrey),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => TokoScreen(toko: toko.toTokoGroup()),
                          ),
                        );
                      },
                      icon: const Icon(Icons.storefront_outlined, size: 18),
                      label: Text(
                        'Lihat Toko',
                        style: LbText.heading(12.5, weight: FontWeight.w700),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: LbColors.forest,
                        side: const BorderSide(color: LbColors.border),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _tampilkanRuteJalanKaki(toko);
                      },
                      icon: const Icon(Icons.directions_walk_rounded, size: 18),
                      label: Text(
                        'Petunjuk Arah',
                        style: LbText.heading(
                          13,
                          weight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: LbColors.forest,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _rp(int v) {
    if (v == 0) return 'Gratis';
    final s = v.abs().toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return 'Rp$buf';
  }

  Widget _badgeCepatHabis() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: LbColors.peachLight,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: LbColors.peach.withValues(alpha: 0.7)),
      ),
      child: Text(
        '⚡ Cepat Habis',
        style: LbText.body(
          10.5,
          weight: FontWeight.w800,
          color: LbColors.peachDeep,
        ),
      ),
    );
  }

  Widget _infoChip(IconData icon, String text, {Color? iconColor}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: LbColors.sageLight,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: iconColor ?? LbColors.sageDeep),
          const SizedBox(width: 5),
          Text(
            text,
            style: LbText.body(
              11.5,
              weight: FontWeight.w700,
              color: LbColors.forest,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokoTampil = _tokoDalamRadius;
    final clusters = _dapatkanClusters(tokoTampil);

    return Scaffold(
      backgroundColor: LbColors.offWhite,
      bottomNavigationBar: widget.denganNavbar
          ? LbBottomNav(
              currentIndex: 1,
              onTap: (i) => LbNav.go(context, from: 1, to: i),
            )
          : null,
      body: Stack(
        children: [
          // 1. PETA OPENSTREETMAP FULLSCREEN
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _posisiPembeli,
              initialZoom: _zoomUntukRadius(_radiusMeter),
              minZoom: 4,
              maxZoom: 19,
              onPositionChanged: (camera, _) {
                final qz = (camera.zoom * 2).round() / 2.0;
                if (qz != _quantizedZoom) {
                  setState(() => _quantizedZoom = qz);
                }
              },
              onTap: (_, _) {
                if (_tokoTerpilih != null) {
                  setState(() => _tokoTerpilih = null);
                }
              },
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
              CircleLayer(
                circles: [
                  CircleMarker(
                    point: _posisiPembeli,
                    radius: _radiusMeter.toDouble(),
                    useRadiusInMeter: true,
                    color: LbColors.sage.withValues(alpha: 0.12),
                    borderColor: LbColors.sageDeep.withValues(alpha: 0.55),
                    borderStrokeWidth: 1.8,
                  ),
                ],
              ),
              if (_ruteAktif != null)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _ruteAktif!.points,
                      strokeWidth: 5.5,
                      borderStrokeWidth: 2,
                      borderColor: Colors.white,
                      color: const Color(0xFF2E7D32),
                      pattern: _ruteAktif!.isFallbackStraightLine
                          ? StrokePattern.dashed(segments: const [8, 6])
                          : const StrokePattern.solid(),
                    ),
                  ],
                ),
              MarkerLayer(
                markers: [
                  // Marker posisi pembeli
                  Marker(
                    point: _posisiPembeli,
                    width: 46,
                    height: 46,
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF1976D2).withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: const Color(0xFF1976D2),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.25),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Marker cluster & toko
                  ...clusters.map((item) {
                    if (item.isCluster) {
                      return Marker(
                        point: item.center,
                        width: 48,
                        height: 48,
                        child: GestureDetector(
                          onTap: () {
                            final nextZoom =
                                (_mapController.camera.zoom + 2.0).clamp(4.0, 18.0);
                            _mapController.move(item.center, nextZoom);
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              color: LbColors.forest,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: item.hasCepatHabis
                                    ? LbColors.peach
                                    : Colors.white,
                                width: 3,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.2),
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '${item.stores.length}',
                              style: LbText.heading(
                                14,
                                weight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      );
                    }

                    final toko = item.stores.first;
                    final dipilih = _tokoTerpilih?.idMitra == toko.idMitra;
                    final pinColor = toko.cepatHabis
                        ? const Color(0xFFE65100)
                        : LbColors.sageDeep;

                    return Marker(
                      point: toko.latLng,
                      width: 120,
                      height: 60,
                      alignment: Alignment.bottomCenter,
                      child: GestureDetector(
                        onTap: () => _bukaDetailTokoSheet(toko),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: dipilih ? LbColors.forest : Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: pinColor, width: 1.5),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.14),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (toko.cepatHabis) ...[
                                    Icon(
                                      Icons.bolt_rounded,
                                      size: 13,
                                      color: dipilih
                                          ? LbColors.peach
                                          : const Color(0xFFE65100),
                                    ),
                                    const SizedBox(width: 2),
                                  ],
                                  Flexible(
                                    child: Text(
                                      toko.namaUsaha,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: LbText.body(
                                        10.5,
                                        weight: FontWeight.w800,
                                        color: dipilih
                                            ? Colors.white
                                            : LbColors.forest,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.location_on_rounded,
                              size: dipilih ? 34 : 28,
                              color: pinColor,
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
              const SimpleAttributionWidget(
                source: Text(
                  '© OpenStreetMap contributors',
                  style: TextStyle(fontSize: 10),
                ),
                alignment: Alignment.topRight,
              ),
            ],
          ),

          // 2. PANEL KONTROL ATAS (RADIUS FILTER + STATUS LOKASI + CARI ALAMAT)
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header bar peta
                  Container(
                    padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 14,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              _pakaiGps
                                  ? Icons.my_location_rounded
                                  : Icons.location_on_rounded,
                              size: 18,
                              color: _pakaiGps
                                  ? const Color(0xFF1976D2)
                                  : LbColors.sageDeep,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Peta Makanan Terdekat',
                                    style: LbText.heading(
                                      14,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    _loadingLokasi
                                        ? 'Mencari sinyal GPS...'
                                        : _labelLokasiPembeli,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: LbText.body(11.5),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Cari alamat manual',
                              icon: Icon(
                                _bukaCariManual
                                    ? Icons.close_rounded
                                    : Icons.search_rounded,
                                color: LbColors.forest,
                              ),
                              onPressed: () {
                                setState(() {
                                  _bukaCariManual = !_bukaCariManual;
                                  if (!_bukaCariManual) {
                                    _hasilAlamat = const [];
                                  }
                                });
                              },
                            ),
                            IconButton(
                              tooltip: 'Pusatkan ke lokasiku',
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
                                      Icons.gps_fixed_rounded,
                                      color: LbColors.sageDeep,
                                    ),
                              onPressed: _muatUlangGpsDanToko,
                            ),
                          ],
                        ),

                        // Filter Radius: 500 m, 1 km, 2 km, 5 km
                        const SizedBox(height: 6),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: _opsiRadius.map((r) {
                              final aktif = r == _radiusMeter;
                              final label = r < 1000
                                  ? '$r m'
                                  : '${(r / 1000).toStringAsFixed(0)} km';
                              return Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: GestureDetector(
                                  onTap: () => _pilihRadius(r),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 180),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: aktif
                                          ? LbColors.forest
                                          : LbColors.sageLight,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      label,
                                      style: LbText.body(
                                        12,
                                        weight: FontWeight.w800,
                                        color: aktif
                                            ? Colors.white
                                            : LbColors.forest,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Pencarian alamat manual (Nominatim, debounce 500ms)
                  if (_bukaCariManual) ...[
                    const SizedBox(height: 8),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 10,
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          TextField(
                            controller: _alamatCtrl,
                            onChanged: _onCariAlamatManual,
                            autofocus: true,
                            style: LbText.body(
                              13,
                              color: LbColors.forest,
                              weight: FontWeight.w600,
                            ),
                            decoration: InputDecoration(
                              border: InputBorder.none,
                              prefixIcon: const Icon(Icons.search_rounded,
                                  color: LbColors.textGrey),
                              hintText: 'Ketik area/jalan (contoh: Nagoya Batam)...',
                              hintStyle: LbText.body(12.5),
                              suffixIcon: _loadingCariAlamat
                                  ? const Padding(
                                      padding: EdgeInsets.all(12),
                                      child: SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                            strokeWidth: 2),
                                      ),
                                    )
                                  : null,
                            ),
                          ),
                          if (_hasilAlamat.isNotEmpty)
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxHeight: 160),
                              child: ListView.separated(
                                shrinkWrap: true,
                                itemCount: _hasilAlamat.length,
                                separatorBuilder: (_, _) =>
                                    const Divider(height: 1),
                                itemBuilder: (_, i) {
                                  final place = _hasilAlamat[i];
                                  return ListTile(
                                    dense: true,
                                    leading: const Icon(
                                      Icons.place_outlined,
                                      size: 18,
                                      color: LbColors.sageDeep,
                                    ),
                                    title: Text(
                                      place.shortName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: LbText.body(
                                        12.5,
                                        weight: FontWeight.w700,
                                        color: LbColors.forest,
                                      ),
                                    ),
                                    onTap: () => _pilihAlamatManual(place),
                                  );
                                },
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],

                  // Banner GPS Ditolak / Mati
                  if (_pesanLokasi != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: LbColors.peachLight,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: LbColors.peach),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.location_off_rounded,
                              size: 18, color: LbColors.peachDeep),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _pesanLokasi!,
                              style: LbText.body(
                                11.5,
                                color: LbColors.forest,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              if (_lokasiDitolakPermanen) {
                                Geolocator.openAppSettings();
                              } else if (_gpsMati) {
                                Geolocator.openLocationSettings();
                              } else {
                                setState(() => _bukaCariManual = true);
                              }
                            },
                            child: Text(
                              (_lokasiDitolakPermanen || _gpsMati)
                                  ? 'Buka Pengaturan'
                                  : 'Cari Alamat',
                              style: LbText.heading(
                                11.5,
                                weight: FontWeight.w700,
                                color: LbColors.peachDeep,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // Banner Error Tile Offline
                  if (_tileError) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.red.shade200),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.wifi_off_rounded,
                              size: 17, color: Colors.redAccent),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Gagal memuat ubin peta. Periksa koneksi internet Anda.',
                              style: LbText.body(
                                11.5,
                                color: Colors.red.shade900,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () => setState(() => _tileError = false),
                            child: const Text('Tutup'),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // Banner Rute Jalan Kaki Aktif (OSRM)
                  if (_loadingRute || _ruteAktif != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: LbColors.forest,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.14),
                            blurRadius: 10,
                          ),
                        ],
                      ),
                      child: _loadingRute
                          ? Row(
                              children: [
                                const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  'Menghitung rute jalan kaki OSRM...',
                                  style: LbText.body(12.5,
                                      color: Colors.white,
                                      weight: FontWeight.w700),
                                ),
                              ],
                            )
                          : Row(
                              children: [
                                const Icon(Icons.directions_walk_rounded,
                                    color: LbColors.peach, size: 22),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _tokoTujuanRute?.namaUsaha ?? 'Tujuan',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: LbText.heading(
                                          13,
                                          color: Colors.white,
                                          weight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        '${OsmService.formatJarak(_ruteAktif!.distanceMeters.round())} • '
                                        '${OsmService.formatDurasiJalan(_ruteAktif!.durationSeconds.round())}',
                                        style: LbText.body(
                                          12,
                                          color: LbColors.sageLight,
                                          weight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                TextButton(
                                  onPressed: () {
                                    if (_tokoTujuanRute != null) {
                                      OsmService.openExternalMaps(
                                        _tokoTujuanRute!.latLng,
                                        label: _tokoTujuanRute!.namaUsaha,
                                      );
                                    }
                                  },
                                  style: TextButton.styleFrom(
                                    backgroundColor: LbColors.sage,
                                    foregroundColor: LbColors.forest,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  child: Text(
                                    'Buka Maps',
                                    style: LbText.heading(11,
                                        weight: FontWeight.w700),
                                  ),
                                ),
                                IconButton(
                                  onPressed: _tutupRute,
                                  icon: const Icon(Icons.close_rounded,
                                      color: Colors.white, size: 18),
                                ),
                              ],
                            ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // 3. BOTTOM SHEET "REKOMENDASI TERDEKAT"
          DraggableScrollableSheet(
            initialChildSize: 0.34,
            minChildSize: 0.16,
            maxChildSize: 0.78,
            builder: (ctx, scrollCtrl) {
              return Container(
                decoration: BoxDecoration(
                  color: LbColors.offWhite,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(26),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 18,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                      child: Column(
                        children: [
                          Container(
                            width: 44,
                            height: 4,
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade300,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Rekomendasi Terdekat',
                                    style: LbText.heading(15.5,
                                        weight: FontWeight.w700),
                                  ),
                                  Text(
                                    'Diurutkan terdekat • Cepat habis diprioritaskan',
                                    style: LbText.body(11),
                                  ),
                                ],
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: LbColors.sageLight,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '${tokoTampil.length} toko • ${OsmService.formatJarak(_radiusMeter)}',
                                  style: LbText.body(
                                    11.5,
                                    weight: FontWeight.w800,
                                    color: LbColors.forest,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: LbColors.border),
                    Expanded(
                      child: _buildDaftarRekomendasi(scrollCtrl, tokoTampil),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _muatUlangGpsDanToko() async {
    await _perbaruiLokasiPembeli(mintaIzinJikaPerlu: true);
    await _muatTokoPeta();
  }

  Widget _buildDaftarRekomendasi(
    ScrollController scrollCtrl,
    List<TokoPeta> tokoTampil,
  ) {
    if (_loadingToko) {
      return ListView(
        controller: scrollCtrl,
        padding: const EdgeInsets.all(24),
        children: const [
          Center(child: CircularProgressIndicator(color: LbColors.sageDeep)),
        ],
      );
    }

    if (_errorToko != null) {
      return ListView(
        controller: scrollCtrl,
        padding: const EdgeInsets.all(24),
        children: [
          Column(
            children: [
              const Icon(Icons.cloud_off_rounded,
                  size: 40, color: LbColors.sageDeep),
              const SizedBox(height: 10),
              Text(
                _errorToko!,
                textAlign: TextAlign.center,
                style: LbText.body(13),
              ),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                onPressed: _muatTokoPeta,
                icon: const Icon(Icons.refresh_rounded, size: 17),
                label: const Text('Coba Lagi'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: LbColors.sage,
                  foregroundColor: LbColors.forest,
                  elevation: 0,
                ),
              ),
            ],
          ),
        ],
      );
    }

    if (tokoTampil.isEmpty) {
      final idxSekarang = _opsiRadius.indexOf(_radiusMeter);
      final adaLebihBesar =
          idxSekarang != -1 && idxSekarang < _opsiRadius.length - 1;
      final radiusBerikut =
          adaLebihBesar ? _opsiRadius[idxSekarang + 1] : null;

      return ListView(
        controller: scrollCtrl,
        padding: const EdgeInsets.all(24),
        children: [
          Column(
            children: [
              const Icon(Icons.explore_off_rounded,
                  size: 42, color: LbColors.sageDeep),
              const SizedBox(height: 10),
              Text(
                'Belum ada toko dalam radius ${OsmService.formatJarak(_radiusMeter)}',
                textAlign: TextAlign.center,
                style: LbText.heading(14, weight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                'Coba perbesar radius pencarian atau geser titik lokasi ke area lain.',
                textAlign: TextAlign.center,
                style: LbText.body(12.5),
              ),
              if (radiusBerikut != null) ...[
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: () => _pilihRadius(radiusBerikut),
                  icon: const Icon(Icons.zoom_out_map_rounded, size: 17),
                  label: Text(
                    'Perbesar ke ${OsmService.formatJarak(radiusBerikut)}',
                    style: LbText.heading(12.5, weight: FontWeight.w700),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: LbColors.sage,
                    foregroundColor: LbColors.forest,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      );
    }

    return ListView.separated(
      controller: scrollCtrl,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: tokoTampil.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, i) {
        final t = tokoTampil[i];
        final unggulan = t.produkUnggulan;

        return InkWell(
          onTap: () => _bukaDetailTokoSheet(t),
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: t.cepatHabis
                    ? LbColors.peach.withValues(alpha: 0.7)
                    : LbColors.border,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 17,
                      backgroundColor: LbColors.sageLight,
                      child: Text(
                        t.inisial,
                        style: LbText.heading(13, weight: FontWeight.w800),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.namaUsaha,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: LbText.heading(14, weight: FontWeight.w700),
                          ),
                          Text(
                            '${OsmService.formatJarak(t.jarakMeter)} • ${t.estimasiJalanMenit} mnt jalan kaki',
                            style: LbText.body(
                              11.5,
                              weight: FontWeight.w700,
                              color: LbColors.sageDeep,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (t.cepatHabis) _badgeCepatHabis(),
                  ],
                ),
                if (unggulan != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: LbColors.offWhite,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: SizedBox(
                            width: 50,
                            height: 50,
                            child: LbNetImage(url: unggulan.gambar),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                unggulan.nama,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style:
                                    LbText.heading(13, weight: FontWeight.w700),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  Text(
                                    unggulan.isSedekah
                                        ? 'Sedekah • Rp0'
                                        : _rp(unggulan.harga),
                                    style: LbText.heading(
                                      13,
                                      weight: FontWeight.w800,
                                      color: unggulan.isSedekah
                                          ? const Color(0xFF059669)
                                          : LbColors.sageDeep,
                                    ),
                                  ),
                                  if (unggulan.adaDiskon) ...[
                                    const SizedBox(width: 6),
                                    Text(
                                      _rp(unggulan.hargaAsli),
                                      style: LbText.body(11).copyWith(
                                        decoration: TextDecoration.lineThrough,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Sisa ${unggulan.stok} paket • ${unggulan.batasAmbil}',
                                style: LbText.body(11),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _bukaDetailTokoSheet(t),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: LbColors.forest,
                          side: const BorderSide(color: LbColors.border),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          'Detail Paket',
                          style: LbText.heading(12, weight: FontWeight.w700),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _tampilkanRuteJalanKaki(t),
                        icon: const Icon(Icons.directions_walk_rounded,
                            size: 16),
                        label: Text(
                          'Petunjuk Arah',
                          style: LbText.heading(
                            12,
                            weight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: LbColors.forest,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
