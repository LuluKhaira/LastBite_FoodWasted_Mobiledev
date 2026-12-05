import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/tema/tema_lb.dart';
import '../../../core/widgets/peta_pilih_titik_screen.dart';
import '../../../services/lokasi_aktif_service.dart';
import '../../../services/osm_service.dart';

/// Halaman "Pilih Lokasi" layar penuh. Pembeli datang sendiri ke toko,
/// jadi cukup menentukan posisi saat ini (tanpa daftar alamat tersimpan).
class HalamanPilihLokasi extends StatefulWidget {
  final String? userInisial;
  final String? userPhotoUrl;

  const HalamanPilihLokasi({
    super.key,
    this.userInisial,
    this.userPhotoUrl,
  });

  @override
  State<HalamanPilihLokasi> createState() => _HalamanPilihLokasiState();
}

class _HalamanPilihLokasiState extends State<HalamanPilihLokasi> {
  final TextEditingController _searchCtrl = TextEditingController();
  final MapController _miniMapCtrl = MapController();

  late LokasiAktif _aktif;
  List<OsmNearbySuggestion> _saranTerdekat = const [];
  List<OsmSearchPlace> _hasilCari = const [];

  bool _loadingSaran = true;
  bool _loadingGps = false;
  bool _loadingCari = false;
  String? _searchError;

  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _aktif = LokasiAktifService.notifier.value;
    _muatDataAwal();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchCtrl.dispose();
    _miniMapCtrl.dispose();
    super.dispose();
  }

  Future<void> _muatDataAwal() async {
    final loaded = await LokasiAktifService.muat();
    if (!mounted) return;
    setState(() => _aktif = loaded);
    _muatSaranTerdekat(loaded.latLng);
  }

  Future<void> _muatSaranTerdekat(LatLng point) async {
    setState(() => _loadingSaran = true);
    final list = await OsmService.reverseSuggestions(point);
    if (!mounted) return;
    setState(() {
      _saranTerdekat = list;
      _loadingSaran = false;
    });
  }

  void _onSearchChanged(String raw) {
    _searchDebounce?.cancel();
    final q = raw.trim();
    if (q.length < 3) {
      setState(() {
        _hasilCari = const [];
        _searchError = null;
        _loadingCari = false;
      });
      return;
    }

    // Debounce 500 ms sesuai Nominatim usage policy
    _searchDebounce = Timer(const Duration(milliseconds: 500), () async {
      if (!mounted) return;
      setState(() {
        _loadingCari = true;
        _searchError = null;
      });
      try {
        final list = await OsmService.searchAddress(q);
        if (!mounted) return;
        setState(() {
          _hasilCari = list;
          _loadingCari = false;
          _searchError = list.isEmpty ? 'Lokasi tidak ditemukan.' : null;
        });
      } catch (e) {
        if (!mounted) return;
        setState(() {
          _loadingCari = false;
          _hasilCari = const [];
          _searchError = e.toString().replaceFirst('Exception: ', '');
        });
      }
    });
  }

  Future<void> _pilihDanKembali(LokasiAktif lokasi) async {
    await LokasiAktifService.simpan(lokasi);
    if (mounted) {
      Navigator.pop(context, lokasi);
    }
  }

  Future<void> _pakaiLokasiSaatIni() async {
    if (_loadingGps) return;
    setState(() => _loadingGps = true);

    final res = await OsmService.getCurrentLocation(requestPermission: true);
    if (!mounted) return;
    setState(() => _loadingGps = false);

    if (res.isOk && res.position != null) {
      await _bukaPetaPilihTitik(centerOverride: res.position);
      return;
    }

    if (mounted && res.message != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: LbColors.forest,
          content: Text(res.message!, style: LbText.body(12.5, color: Colors.white)),
          action: (res.status == GpsStatus.serviceDisabled ||
                  res.status == GpsStatus.permissionDeniedForever)
              ? SnackBarAction(
                  label: 'Pengaturan',
                  textColor: LbColors.peach,
                  onPressed: () {
                    if (res.status == GpsStatus.serviceDisabled) {
                      Geolocator.openLocationSettings();
                    } else {
                      Geolocator.openAppSettings();
                    }
                  },
                )
              : SnackBarAction(
                  label: 'Buka Peta',
                  textColor: LbColors.peach,
                  onPressed: () => _bukaPetaPilihTitik(),
                ),
        ),
      );
    }
  }

  Future<void> _bukaPetaPilihTitik({LatLng? centerOverride}) async {
    final hasil = await Navigator.push<HasilPilihTitik>(
      context,
      MaterialPageRoute(
        builder: (_) => PetaPilihTitikScreen(
          initialCenter: centerOverride ?? _aktif.latLng,
          hintPencarian: 'Pilih Alamat',
          labelTombolKonfirmasi: 'Konfirmasi Lokasi Peta',
          userInisial: widget.userInisial,
          userPhotoUrl: widget.userPhotoUrl,
        ),
      ),
    );
    if (hasil == null || !mounted) return;

    await _pilihDanKembali(
      LokasiAktif(
        latitude: hasil.latitude,
        longitude: hasil.longitude,
        nama: hasil.namaTempat,
        alamat: hasil.alamat,
        sudahDipilih: true,
        radiusMeter: _aktif.radiusMeter,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sedangCari = _searchCtrl.text.trim().length >= 3;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F5),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: LbColors.forest),
          onPressed: () => Navigator.pop(context),
        ),
        titleSpacing: 0,
        title: Container(
          height: 40,
          decoration: BoxDecoration(
            color: const Color(0xFFF3F4F2),
            borderRadius: BorderRadius.circular(10),
          ),
          child: TextField(
            controller: _searchCtrl,
            onChanged: _onSearchChanged,
            style: LbText.body(
              13.5,
              weight: FontWeight.w600,
              color: LbColors.forest,
            ),
            decoration: InputDecoration(
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              prefixIcon: const Icon(Icons.search_rounded,
                  size: 20, color: LbColors.textGrey),
              hintText: 'Cari lokasi',
              hintStyle: LbText.body(13),
              suffixIcon: _loadingCari
                  ? const Padding(
                      padding: EdgeInsets.all(10),
                      child: SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : (_searchCtrl.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close, size: 17),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() {
                              _hasilCari = const [];
                              _searchError = null;
                            });
                          },
                        )
                      : null),
            ),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Pilih lewat peta',
            icon: const Icon(
              Icons.map_outlined,
              color: Color(0xFFE65100),
              size: 24,
            ),
            onPressed: _bukaPetaPilihTitik,
          ),
        ],
      ),
      body: sedangCari
          ? _buildHasilPencarian()
          : ListView(
              physics: const BouncingScrollPhysics(),
              children: [
                // 1. MINI PREVIEW PETA + LOKASI AKTIF + "LOKASI SAAT INI"
                Container(
                  color: Colors.white,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GestureDetector(
                        onTap: _bukaPetaPilihTitik,
                        child: SizedBox(
                          height: 132,
                          width: double.infinity,
                          child: Stack(
                            children: [
                              AbsorbPointer(
                                child: FlutterMap(
                                  mapController: _miniMapCtrl,
                                  options: MapOptions(
                                    initialCenter: _aktif.latLng,
                                    initialZoom: 16.2,
                                    interactionOptions: const InteractionOptions(
                                      flags: InteractiveFlag.none,
                                    ),
                                  ),
                                  children: [
                                    TileLayer(
                                      urlTemplate:
                                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                      userAgentPackageName:
                                          'com.example.lastbite_foodwasted_mobiledev',
                                    ),
                                    MarkerLayer(
                                      markers: [
                                        Marker(
                                          point: _aktif.latLng,
                                          width: 40,
                                          height: 44,
                                          alignment: Alignment.topCenter,
                                          child: const Icon(
                                            Icons.location_on_rounded,
                                            size: 38,
                                            color: Color(0xFFE65100),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              Positioned(
                                left: 10,
                                bottom: 8,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.9),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'Peta • © OpenStreetMap',
                                    style: LbText.body(
                                      10,
                                      weight: FontWeight.w700,
                                      color: LbColors.forest,
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                right: 10,
                                bottom: 8,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: LbColors.forest,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Text(
                                    'Geser di Peta ›',
                                    style: LbText.body(
                                      10.5,
                                      weight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 14, 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.location_on_rounded,
                                  color: Color(0xFFE65100),
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Lokasimu: ${_aktif.nama}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: LbText.heading(
                                      14,
                                      weight: FontWeight.w700,
                                      color: LbColors.forest,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                InkWell(
                                  onTap: _loadingGps
                                      ? null
                                      : _pakaiLokasiSaatIni,
                                  borderRadius: BorderRadius.circular(12),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 4,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (_loadingGps)
                                          const SizedBox(
                                            width: 14,
                                            height: 14,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Color(0xFFE65100),
                                            ),
                                          )
                                        else
                                          const Icon(
                                            Icons.my_location_rounded,
                                            size: 16,
                                            color: Color(0xFFE65100),
                                          ),
                                        const SizedBox(width: 4),
                                        Text(
                                          'Lokasi Saat Ini',
                                          style: LbText.heading(
                                            12,
                                            weight: FontWeight.w700,
                                            color: const Color(0xFFE65100),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Padding(
                              padding: const EdgeInsets.only(left: 28, top: 3),
                              child: Text(
                                _aktif.alamat,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: LbText.body(12.5),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 10),

                // 2. BAGIAN "SARAN LOKASI TERDEKAT"
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Saran Lokasi Terdekat',
                            style: LbText.body(
                              13,
                              weight: FontWeight.w700,
                              color: LbColors.textGrey,
                            ),
                          ),
                          if (_loadingSaran)
                            const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: LbColors.sageDeep,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (_saranTerdekat.isEmpty && !_loadingSaran)
                        Text(
                          'Geser peta untuk melihat saran titik terdekat.',
                          style: LbText.body(12.5),
                        )
                      else
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _saranTerdekat.length,
                          separatorBuilder: (_, _) =>
                              const Divider(height: 1, color: LbColors.border),
                          itemBuilder: (_, i) {
                            final s = _saranTerdekat[i];
                            return InkWell(
                              onTap: () => _pilihDanKembali(
                                LokasiAktif(
                                  latitude: s.latLng.latitude,
                                  longitude: s.latLng.longitude,
                                  nama: s.nama,
                                  alamat: s.alamat,
                                  sudahDipilih: true,
                                  radiusMeter: _aktif.radiusMeter,
                                ),
                              ),
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 11),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    SizedBox(
                                      width: 34,
                                      child: Column(
                                        children: [
                                          const Icon(
                                            Icons.location_on_outlined,
                                            size: 20,
                                            color: LbColors.textGrey,
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            s.jarakLabel,
                                            style: LbText.body(
                                              10,
                                              weight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            s.nama,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: LbText.heading(
                                              14,
                                              weight: FontWeight.w700,
                                              color: LbColors.forest,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            s.alamat,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: LbText.body(12),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildHasilPencarian() {
    if (_loadingCari) {
      return const Center(
        child: CircularProgressIndicator(color: LbColors.sageDeep),
      );
    }
    if (_searchError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(_searchError!, style: LbText.body(13)),
        ),
      );
    }
    return Container(
      color: Colors.white,
      child: ListView.separated(
        itemCount: _hasilCari.length,
        separatorBuilder: (_, _) =>
            const Divider(height: 1, color: LbColors.border),
        itemBuilder: (_, i) {
          final p = _hasilCari[i];
          final meter = OsmService.haversineMeter(_aktif.latLng, p.latLng);
          return ListTile(
            leading: const Icon(Icons.place_outlined, color: LbColors.sageDeep),
            title: Text(
              p.shortName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: LbText.heading(13.5, weight: FontWeight.w700),
            ),
            subtitle: Text(
              p.displayName,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: LbText.body(12),
            ),
            trailing: Text(
              OsmService.formatJarak(meter),
              style: LbText.body(11, weight: FontWeight.w700),
            ),
            onTap: () => _pilihDanKembali(
              LokasiAktif(
                latitude: p.lat,
                longitude: p.lng,
                nama: p.shortName,
                alamat: p.displayName,
                sudahDipilih: true,
                radiusMeter: _aktif.radiusMeter,
              ),
            ),
          );
        },
      ),
    );
  }
}