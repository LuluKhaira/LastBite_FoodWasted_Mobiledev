import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import 'package:lastbite_foodwasted_mobiledev/core/theme/app_colors.dart';
import 'package:lastbite_foodwasted_mobiledev/services/api_service.dart';
import 'package:lastbite_foodwasted_mobiledev/services/osm_service.dart';

import 'widgets/profil_ui.dart';

class AturLokasiTokoScreen extends StatefulWidget {
  final String phoneNumber;
  final double? initialLat;
  final double? initialLng;
  final String? initialAlamat;

  const AturLokasiTokoScreen({
    super.key,
    required this.phoneNumber,
    this.initialLat,
    this.initialLng,
    this.initialAlamat,
  });

  @override
  State<AturLokasiTokoScreen> createState() => _AturLokasiTokoScreenState();
}

class _AturLokasiTokoScreenState extends State<AturLokasiTokoScreen> {
  final MapController _mapController = MapController();
  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _alamatCtrl = TextEditingController();

  late LatLng _pin;
  bool _sedangGeserPin = false;
  bool _loadingGps = false;
  bool _loadingCari = false;
  bool _loadingReverse = false;
  bool _saving = false;
  bool _tileError = false;
  String? _searchError;
  List<OsmSearchPlace> _hasilCari = const [];

  Timer? _searchDebounce;
  Timer? _reverseDebounce;

  @override
  void initState() {
    super.initState();
    final validLat = widget.initialLat != null && widget.initialLat != 0.0;
    final validLng = widget.initialLng != null && widget.initialLng != 0.0;
    _pin = (validLat && validLng)
        ? LatLng(widget.initialLat!, widget.initialLng!)
        : OsmService.batamCenter;

    if ((widget.initialAlamat ?? '').trim().isNotEmpty) {
      _alamatCtrl.text = widget.initialAlamat!.trim();
    }

    if (!validLat || !validLng) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _gunakanLokasiSaya(otomatis: true);
      });
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _reverseDebounce?.cancel();
    _searchCtrl.dispose();
    _alamatCtrl.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _pindahPin(LatLng titikBaru, {bool reverseGeo = true}) {
    setState(() {
      _pin = titikBaru;
      _hasilCari = const [];
    });
    if (reverseGeo) {
      _jadwalkanReverseGeocode(titikBaru);
    }
  }

  void _jadwalkanReverseGeocode(LatLng titik) {
    _reverseDebounce?.cancel();
    _reverseDebounce = Timer(const Duration(milliseconds: 550), () async {
      if (!mounted) return;
      setState(() => _loadingReverse = true);
      final alamat = await OsmService.reverseGeocode(titik);
      if (!mounted) return;
      setState(() {
        _loadingReverse = false;
        if (alamat != null && alamat.trim().isNotEmpty) {
          _alamatCtrl.text = alamat;
        }
      });
    });
  }

  Future<void> _gunakanLokasiSaya({bool otomatis = false}) async {
    if (_loadingGps) return;
    setState(() => _loadingGps = true);

    final res = await OsmService.getCurrentLocation(requestPermission: true);
    if (!mounted) return;
    setState(() => _loadingGps = false);

    if (res.isOk && res.position != null) {
      final pos = res.position!;
      _mapController.move(pos, 17.0);
      _pindahPin(pos, reverseGeo: true);
      if (!otomatis) {
        profilSnack(context, 'Pin dipindahkan ke lokasi GPS Anda');
      }
      return;
    }

    if (!otomatis && res.message != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            res.message!,
            style: AppColors.body(color: Colors.white),
          ),
          backgroundColor: AppColors.textDark,
          behavior: SnackBarBehavior.floating,
          action: (res.status == GpsStatus.serviceDisabled ||
                  res.status == GpsStatus.permissionDeniedForever)
              ? SnackBarAction(
                  label: 'Pengaturan',
                  textColor: AppColors.orange,
                  onPressed: () {
                    if (res.status == GpsStatus.serviceDisabled) {
                      Geolocator.openLocationSettings();
                    } else {
                      Geolocator.openAppSettings();
                    }
                  },
                )
              : null,
        ),
      );
    }
  }

  void _onCariChanged(String teks) {
    _searchDebounce?.cancel();
    final q = teks.trim();
    if (q.length < 3) {
      setState(() {
        _hasilCari = const [];
        _searchError = null;
        _loadingCari = false;
      });
      return;
    }

    // Debounce 500 ms sesuai usage policy Nominatim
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
          _searchError = list.isEmpty ? 'Alamat tidak ditemukan.' : null;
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

  void _pilihHasilCari(OsmSearchPlace tempat) {
    FocusScope.of(context).unfocus();
    _searchCtrl.text = tempat.shortName;
    _alamatCtrl.text = tempat.displayName;
    _mapController.move(tempat.latLng, 17.0);
    setState(() {
      _pin = tempat.latLng;
      _hasilCari = const [];
      _searchError = null;
    });
  }

  Future<void> _simpan() async {
    if (_saving) return;
    final alamat = _alamatCtrl.text.trim();
    if (alamat.isEmpty) {
      profilSnack(context, 'Alamat lengkap toko wajib diisi', error: true);
      return;
    }

    setState(() => _saving = true);
    final res = await ApiService.updateLokasiToko(
      phoneNumber: widget.phoneNumber,
      latitude: _pin.latitude,
      longitude: _pin.longitude,
      alamat: alamat,
    );
    if (!mounted) return;
    setState(() => _saving = false);

    if (res['ok'] == true) {
      profilSnack(context, 'Lokasi toko berhasil disimpan');
      Navigator.pop(context, true);
    } else {
      profilSnack(
        context,
        '${res['message'] ?? 'Gagal menyimpan lokasi toko.'}',
        error: true,
      );
    }
  }

  String get _koordinatTeks {
    final latDir = _pin.latitude >= 0 ? 'LU' : 'LS';
    final lngDir = _pin.longitude >= 0 ? 'BT' : 'BB';
    return '${_pin.latitude.abs().toStringAsFixed(5)}° $latDir, '
        '${_pin.longitude.abs().toStringAsFixed(5)}° $lngDir';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textDark),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Atur Lokasi Toko',
          style: AppColors.heading(fontSize: 18, color: AppColors.textDark),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: ProfilUI.border)),
          ),
          child: SizedBox(
            height: 50,
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _saving ? null : _simpan,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.textDark,
                      ),
                    )
                  : const Icon(Icons.check_circle_outline_rounded),
              label: Text(
                _saving ? 'Menyimpan...' : 'Simpan Lokasi Toko',
                style: AppColors.heading(fontSize: 15, color: AppColors.textDark),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.textDark,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          // Kolom Cari Alamat Nominatim
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: ProfilUI.border),
                  ),
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: _onCariChanged,
                    style: AppColors.body(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textDark,
                    ),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      prefixIcon: const Icon(Icons.search_rounded,
                          color: AppColors.textSoft),
                      hintText: 'Cari alamat atau jalan (Nominatim OSM)...',
                      hintStyle: AppColors.body(
                        fontSize: 13,
                        color: AppColors.textSoft,
                      ),
                      suffixIcon: _loadingCari
                          ? const Padding(
                              padding: EdgeInsets.all(12),
                              child: SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                            )
                          : (_searchCtrl.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.close, size: 18),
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
                if (_searchError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _searchError!,
                        style: AppColors.body(
                          fontSize: 12,
                          color: Colors.deepOrange,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                if (_hasilCari.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 6),
                    constraints: const BoxConstraints(maxHeight: 170),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: ProfilUI.border),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: _hasilCari.length,
                      separatorBuilder: (_, _) =>
                          Divider(height: 1, color: ProfilUI.border),
                      itemBuilder: (_, i) {
                        final p = _hasilCari[i];
                        return ListTile(
                          dense: true,
                          leading: const Icon(Icons.place_outlined,
                              color: AppColors.hijauTua, size: 20),
                          title: Text(
                            p.shortName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppColors.body(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: Text(
                            p.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppColors.body(
                              fontSize: 11.5,
                              color: AppColors.textSoft,
                            ),
                          ),
                          onTap: () => _pilihHasilCari(p),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),

          // Area Peta OSM dengan Draggable Marker + Tap to Pin
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Stack(
                  children: [
                    FlutterMap(
                      mapController: _mapController,
                      options: MapOptions(
                        initialCenter: _pin,
                        initialZoom: 16.5,
                        minZoom: 4,
                        maxZoom: 19,
                        interactionOptions: InteractionOptions(
                          flags: _sedangGeserPin
                              ? InteractiveFlag.none
                              : InteractiveFlag.all,
                        ),
                        onTap: (_, point) => _pindahPin(point, reverseGeo: true),
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName:
                              'com.example.lastbite_foodwasted_mobiledev',
                          maxZoom: 19,
                          errorTileCallback: (_, _, _) {
                            if (mounted && !_tileError) {
                              setState(() => _tileError = true);
                            }
                          },
                        ),
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: _pin,
                              width: 72,
                              height: 76,
                              alignment: Alignment.topCenter,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onPanStart: (_) =>
                                    setState(() => _sedangGeserPin = true),
                                onPanUpdate: (details) {
                                  final cam = _mapController.camera;
                                  final curScreen = cam.latLngToScreenOffset(_pin);
                                  final nextLatLng = cam.screenOffsetToLatLng(
                                    curScreen + details.delta,
                                  );
                                  setState(() => _pin = nextLatLng);
                                },
                                onPanEnd: (_) {
                                  setState(() => _sedangGeserPin = false);
                                  _jadwalkanReverseGeocode(_pin);
                                },
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.textDark,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        'Geser Pin',
                                        style: AppColors.body(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                    const Icon(
                                      Icons.location_on_rounded,
                                      size: 46,
                                      color: Color(0xFFE53935),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SimpleAttributionWidget(
                          source: Text(
                            '© OpenStreetMap contributors',
                            style: TextStyle(fontSize: 10),
                          ),
                          alignment: Alignment.bottomLeft,
                        ),
                      ],
                    ),

                    if (_tileError)
                      Positioned(
                        top: 12,
                        left: 12,
                        right: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.red.shade200),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.wifi_off_rounded,
                                  size: 16, color: Colors.redAccent),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Sebagian peta gagal dimuat. Periksa koneksi internet.',
                                  style: AppColors.body(
                                    fontSize: 11.5,
                                    color: Colors.red.shade900,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: () =>
                                    setState(() => _tileError = false),
                                child: const Text('Tutup'),
                              ),
                            ],
                          ),
                        ),
                      ),

                    // Tombol "Gunakan Lokasi Saya"
                    Positioned(
                      right: 12,
                      bottom: 12,
                      child: ElevatedButton.icon(
                        onPressed:
                            _loadingGps ? null : () => _gunakanLokasiSaya(),
                        icon: _loadingGps
                            ? const SizedBox(
                                width: 15,
                                height: 15,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.textDark,
                                ),
                              )
                            : const Icon(Icons.my_location_rounded, size: 17),
                        label: Text(
                          _loadingGps ? 'Mencari...' : 'Gunakan Lokasi Saya',
                          style: AppColors.body(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.textDark,
                          elevation: 3,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Info Koordinat & Input Alamat Teks
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.touch_app_outlined,
                        size: 15, color: AppColors.hijauTua),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Tap peta atau geser pin merah • $_koordinatTeks',
                        style: AppColors.body(
                          fontSize: 11.5,
                          color: ProfilUI.textSoft,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (_loadingReverse)
                      const SizedBox(
                        width: 12,
                        height: 12,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _alamatCtrl,
                  maxLines: 2,
                  style: AppColors.body(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                  decoration: profilInput(
                    label: 'Alamat Lengkap Toko (sesuaikan patokan bila perlu)',
                    icon: Icons.location_on_outlined,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
