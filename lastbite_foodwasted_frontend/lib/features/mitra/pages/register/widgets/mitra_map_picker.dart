import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';

import '../../../../../core/theme/app_colors.dart';

/// Widget Peta Interaktif OpenStreetMap menggunakan flutter_map untuk penentuan
/// Titik Penjemputan Mitra.
class MitraMapPicker extends StatefulWidget {
  final LatLng initialCenter;
  final bool isEditing;
  final ValueChanged<LatLng> onPositionChanged;
  final ValueChanged<bool>? onGpsStatusChanged;
  final VoidCallback? onToggleEdit;

  const MitraMapPicker({
    super.key,
    required this.initialCenter,
    required this.isEditing,
    required this.onPositionChanged,
    this.onGpsStatusChanged,
    this.onToggleEdit,
  });

  @override
  State<MitraMapPicker> createState() => _MitraMapPickerState();
}

class _MitraMapPickerState extends State<MitraMapPicker> {
  late final MapController _mapController;
  bool _isGpsActive = false;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _initGpsLocation();
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _initGpsLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _setGpsInactive();
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          _setGpsInactive();
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        _setGpsInactive();
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 8),
        ),
      );

      if (!mounted) return;

      final userLocation = LatLng(position.latitude, position.longitude);
      _mapController.move(userLocation, 16.0);
      setState(() => _isGpsActive = true);
      widget.onGpsStatusChanged?.call(true);
      widget.onPositionChanged(userLocation);
    } catch (_) {
      _setGpsInactive();
    }
  }

  void _setGpsInactive() {
    if (!mounted) return;
    setState(() => _isGpsActive = false);
    widget.onGpsStatusChanged?.call(false);
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: 230,
        width: double.infinity,
        child: Stack(
          children: [
            // Layer Peta OpenStreetMap
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: widget.initialCenter,
                initialZoom: 16.0,
                minZoom: 4.0,
                maxZoom: 19.0,
                interactionOptions: InteractionOptions(
                  flags: widget.isEditing
                      ? InteractiveFlag.all
                      : InteractiveFlag.none,
                ),
                onPositionChanged: (MapCamera camera, bool hasGesture) {
                  if (hasGesture && widget.isEditing) {
                    widget.onPositionChanged(camera.center);
                  }
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName:
                      'com.example.lastbite_foodwasted_mobiledev',
                  maxZoom: 19,
                ),
                const SimpleAttributionWidget(
                  source: Text(
                    '© OpenStreetMap contributors',
                    style: TextStyle(
                      fontSize: 9,
                      color: Color(0xFF555555),
                      backgroundColor: Color(0xCCFFFFFF),
                    ),
                  ),
                  alignment: Alignment.bottomLeft,
                ),
              ],
            ),

            // Pin Merah Tetap di Tengah Peta (Stack + Center)
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(50),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.18),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.storefront,
                          size: 14,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Titik Ambil',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Icon(
                    Icons.location_on,
                    size: 40,
                    color: Color(0xFFE23D28),
                  ),
                ],
              ),
            ),

            // Chip Status Sinyal di Pojok Kanan Atas
            Positioned(
              top: 12,
              right: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(50),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: _isGpsActive ? Colors.green : Colors.orange,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _isGpsActive ? 'Sinyal Stabil' : 'Sinyal Lemah',
                      style: GoogleFonts.nunito(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Hint Geser saat mode edit aktif
            if (widget.isEditing)
              Positioned(
                bottom: 10,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.textDark.withOpacity(0.85),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Geser peta untuk menyesuaikan pin',
                      style: GoogleFonts.nunito(
                        fontSize: 11.5,
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),

            // Gesture detector bila mode normal (klik peta untuk mengaktifkan mode ubah)
            if (!widget.isEditing)
              Positioned.fill(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: widget.onToggleEdit,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
