import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:lastbite_foodwasted_mobiledev/core/theme/app_colors.dart';
import 'package:lastbite_foodwasted_mobiledev/services/osm_service.dart';

import '../mitra_pesanan_api.dart';

/// Kartu peta kecil posisi pembeli di Detail Pesanan Mitra saat status = siap diambil.
/// Melakukan polling lokasi pembeli tiap 12 detik hanya saat layar terbuka.
class PetaLokasiPembeliCard extends StatefulWidget {
  final String phoneNumber;
  final String kodePesanan;

  const PetaLokasiPembeliCard({
    super.key,
    required this.phoneNumber,
    required this.kodePesanan,
  });

  @override
  State<PetaLokasiPembeliCard> createState() => _PetaLokasiPembeliCardState();
}

class _PetaLokasiPembeliCardState extends State<PetaLokasiPembeliCard> {
  Timer? _pollingTimer;
  Timer? _detikTimer;
  bool _loading = true;
  String? _error;

  bool _berbagiLokasi = false;
  LatLng? _lokasiPembeli;
  LatLng? _lokasiToko;
  int? _jarakMeter;
  DateTime? _diperbaruiPada;
  int _detikLalu = 0;

  @override
  void initState() {
    super.initState();
    _muatLokasi();
    _pollingTimer = Timer.periodic(
      const Duration(seconds: 12),
      (_) => _muatLokasi(diam: true),
    );
    _detikTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !_berbagiLokasi || _diperbaruiPada == null) return;
      setState(() {
        _detikLalu = DateTime.now()
            .difference(_diperbaruiPada!)
            .inSeconds
            .clamp(0, 86400);
      });
    });
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _detikTimer?.cancel();
    super.dispose();
  }

  Future<void> _muatLokasi({bool diam = false}) async {
    if (!diam && mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final res = await MitraPesananApi.lokasiPembeli(
        widget.phoneNumber,
        widget.kodePesanan,
      );
      if (!mounted) return;

      final berbagi = res['berbagi_lokasi'] == true;
      final lat = (res['latitude'] as num?)?.toDouble();
      final lng = (res['longitude'] as num?)?.toDouble();
      final tLat = (res['toko_lat'] as num?)?.toDouble();
      final tLng = (res['toko_lng'] as num?)?.toDouble();
      final updatedRaw = res['diperbarui_pada']?.toString();
      final updatedAt =
          updatedRaw != null ? DateTime.tryParse(updatedRaw)?.toLocal() : null;
      final detikApi = (res['detik_lalu'] as num?)?.toInt();

      setState(() {
        _loading = false;
        _error = null;
        _berbagiLokasi = berbagi && lat != null && lng != null;
        _lokasiPembeli =
            (lat != null && lng != null) ? LatLng(lat, lng) : null;
        _lokasiToko =
            (tLat != null && tLng != null) ? LatLng(tLat, tLng) : null;
        _jarakMeter = (res['jarak_meter'] as num?)?.toInt();
        _diperbaruiPada = updatedAt;
        _detikLalu = detikApi ??
            (updatedAt != null
                ? DateTime.now()
                    .difference(updatedAt)
                    .inSeconds
                    .clamp(0, 86400)
                : 0);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        if (!diam) _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  String _teksPembaruan() {
    if (_detikLalu < 60) return 'diperbarui $_detikLalu detik lalu';
    final menit = _detikLalu ~/ 60;
    return 'diperbarui $menit menit lalu';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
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
              const Icon(
                Icons.share_location_rounded,
                size: 18,
                color: AppColors.hijauTua,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'LOKASI PEMBELI',
                  style: AppColors.body(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: AppColors.textSoft,
                  ),
                ),
              ),
              if (_berbagiLokasi)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.hijauMuda,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Aktif',
                    style: AppColors.body(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppColors.hijauTua,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.primary,
                  ),
                ),
              ),
            )
          else if (_error != null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF4F2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline,
                      size: 18, color: AppColors.merah),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _error!,
                      style: AppColors.body(
                        fontSize: 12.5,
                        color: AppColors.merah,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _muatLokasi(),
                    child: const Text('Muat Ulang'),
                  ),
                ],
              ),
            )
          else if (!_berbagiLokasi || _lokasiPembeli == null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF6F5F0),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.location_off_outlined,
                    size: 20,
                    color: AppColors.textSoft,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Pembeli belum membagikan lokasi',
                      style: AppColors.body(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSoft,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                height: 170,
                width: double.infinity,
                child: FlutterMap(
                  options: MapOptions(
                    initialCenter: _lokasiPembeli!,
                    initialZoom: 15.0,
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.pinchZoom | InteractiveFlag.drag,
                    ),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName:
                          'com.example.lastbite_foodwasted_mobiledev',
                      maxZoom: 19,
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: _lokasiPembeli!,
                          width: 40,
                          height: 40,
                          child: Container(
                            decoration: BoxDecoration(
                              color: const Color(0xFF1976D2)
                                  .withValues(alpha: 0.22),
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Container(
                              width: 18,
                              height: 18,
                              decoration: BoxDecoration(
                                color: const Color(0xFF1976D2),
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: Colors.white, width: 2.5),
                              ),
                            ),
                          ),
                        ),
                        if (_lokasiToko != null)
                          Marker(
                            point: _lokasiToko!,
                            width: 36,
                            height: 36,
                            child: Container(
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                color: AppColors.hijauTua,
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: Colors.white, width: 2),
                              ),
                              child: const Icon(
                                Icons.storefront_rounded,
                                size: 16,
                                color: Colors.white,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.directions_walk_rounded,
                      size: 16,
                      color: AppColors.hijauTua,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      _jarakMeter != null
                          ? 'Jarak ke toko: ${OsmService.formatJarak(_jarakMeter!)}'
                          : 'Pembeli menuju toko',
                      style: AppColors.body(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                  ],
                ),
                Text(
                  _teksPembaruan(),
                  style: AppColors.body(
                    fontSize: 11.5,
                    color: AppColors.textSoft,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
