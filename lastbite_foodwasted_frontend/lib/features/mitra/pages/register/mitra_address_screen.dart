// ============================================================
// LastBite - Daftar Mitra, Langkah 4 dari 6 (Nama & Alamat Usaha)
// ============================================================

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/theme/app_colors.dart';
import 'package:lastbite_foodwasted_mobiledev/services/api_service.dart';

import 'mitra_documents_screen.dart';
import 'widgets/mitra_map_picker.dart';

const Color _kBorder = Color(0xFFE9E6E0);
const Color _kTrack = Color(0xFFECE9E4);

class MitraAddressScreen extends StatefulWidget {
  final String phoneNumber;

  const MitraAddressScreen({super.key, required this.phoneNumber});

  @override
  State<MitraAddressScreen> createState() => _MitraAddressScreenState();
}

class _MitraAddressScreenState extends State<MitraAddressScreen> {
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();

  bool _isLoading = false;
  bool _isEditingPin = false;
  bool _isGpsAkurat = false;

  double _lat = 1.1301;
  double _lng = 104.0529;
  String _namaTempat = 'Batam Center, Batam';

  Timer? _debounceTimer;

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _nameController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  void _toggleEditPin() {
    setState(() {
      _isEditingPin = !_isEditingPin;
    });
  }

  void _onPositionChanged(LatLng newCenter) {
    setState(() {
      _lat = newCenter.latitude;
      _lng = newCenter.longitude;
      _namaTempat = 'Mencari alamat...';
    });

    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 600), () {
      _resolveAddressFromCoordinates(_lat, _lng);
    });
  }

  Future<void> _resolveAddressFromCoordinates(double lat, double lng) async {
    try {
      final placemarks = await Geocoding().placemarkFromCoordinates(lat, lng);
      if (!mounted) return;
      if (placemarks.isNotEmpty) {
        final p = placemarks.first;
        final parts = <String>[];
        if (p.subLocality != null && p.subLocality!.trim().isNotEmpty) {
          parts.add(p.subLocality!.trim());
        }
        if (p.locality != null &&
            p.locality!.trim().isNotEmpty &&
            !parts.contains(p.locality!.trim())) {
          parts.add(p.locality!.trim());
        } else if (p.subAdministrativeArea != null &&
            p.subAdministrativeArea!.trim().isNotEmpty &&
            !parts.contains(p.subAdministrativeArea!.trim())) {
          parts.add(p.subAdministrativeArea!.trim());
        }

        final tempat = parts.isNotEmpty
            ? parts.join(', ')
            : (p.street ?? p.name ?? 'Lokasi dipilih');

        setState(() {
          _namaTempat = tempat;
          if (_addressController.text.trim().isEmpty) {
            final detail = [
              p.street,
              p.subLocality,
              p.locality ?? p.subAdministrativeArea,
            ].where((s) => s != null && s.trim().isNotEmpty).join(', ');
            if (detail.isNotEmpty) {
              _addressController.text = detail;
            }
          }
        });
      } else {
        if (!mounted) return;
        setState(() => _namaTempat = 'Lokasi dipilih');
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _namaTempat = 'Lokasi dipilih');
    }
  }

  void _tampilkanPesanGpsNonaktif() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'GPS tidak aktif atau izin lokasi belum diberikan.',
          style: GoogleFonts.nunito(color: Colors.white),
        ),
        backgroundColor: Colors.deepOrange,
        action: SnackBarAction(
          label: 'Pengaturan',
          textColor: Colors.white,
          onPressed: () {
            Geolocator.openLocationSettings();
          },
        ),
      ),
    );
  }

  String get _koordinatText {
    final latDir = _lat >= 0 ? 'N' : 'S';
    final lngDir = _lng >= 0 ? 'E' : 'W';
    return '${_lat.abs().toStringAsFixed(4)}° $latDir, ${_lng.abs().toStringAsFixed(4)}° $lngDir';
  }

  Future<void> _lanjutkan() async {
    final namaUsaha = _nameController.text.trim();
    final alamat = _addressController.text.trim();

    if (namaUsaha.isEmpty) {
      _showError('Nama usaha wajib diisi.');
      return;
    }
    if (alamat.isEmpty) {
      _showError('Alamat lengkap usaha wajib diisi.');
      return;
    }

    setState(() => _isLoading = true);

    bool sukses = await ApiService.setAddress(
      widget.phoneNumber,
      namaUsaha,
      alamat,
      latitude: _lat,
      longitude: _lng,
    );

    setState(() => _isLoading = false);

    if (sukses) {
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MitraDocumentsScreen(
              phoneNumber:
                  widget.phoneNumber, // <-- Kirim nomor HP ke langkah dokumen
            ),
          ),
        );
      }
    } else {
      if (mounted) {
        _showError('Gagal menyimpan nama usaha & alamat ke server.');
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.nunito(color: Colors.white)),
        backgroundColor: Colors.red,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          children: [
            const _Header(title: 'Daftar Mitra', subtitle: 'Alamat Usaha'),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _ProgressBar(
                      step: 4,
                      total: 6,
                      label: 'Nama & Alamat Usaha',
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Nama & Alamat Usaha',
                      style: GoogleFonts.poppins(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Informasikan nama toko dan lokasi penjemputan surplus makanan oleh pelanggan.',
                      style: GoogleFonts.nunito(
                        fontSize: 14.5,
                        height: 1.6,
                        color: AppColors.textSoft,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // ---- Field 1: Nama Usaha ----
                    const _FieldLabel(
                      label: 'Nama Usaha / Toko',
                      required: true,
                    ),
                    const SizedBox(height: 8),
                    _WhiteField(
                      controller: _nameController,
                      hint: 'Dapur Roti Manis Batam',
                      icon: Icons.storefront_outlined,
                    ),
                    const SizedBox(height: 8),
                    const _HintRow(
                      text:
                          'Gunakan nama yang tertera jelas pada plang atau spanduk tokomu.',
                    ),
                    const SizedBox(height: 24),

                    // ---- Field 2: Alamat Lengkap ----
                    const _FieldLabel(
                      label: 'Alamat Lengkap Usaha',
                      required: true,
                    ),
                    const SizedBox(height: 8),
                    _WhiteField(
                      controller: _addressController,
                      hint: 'Komp. Mahkota Raya Blok C No. 12, Teluk Tering',
                      maxLines: 3,
                    ),
                    const SizedBox(height: 8),
                    const _HintRow(
                      text:
                          'Cantumkan nomor ruko dan patokan yang mudah ditemukan.',
                    ),
                    const SizedBox(height: 24),

                    // ---- Baris Judul & Chip GPS ----
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Titik Penjemputan (Peta GPS)',
                          style: GoogleFonts.poppins(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark,
                          ),
                        ),
                        InkWell(
                          onTap: _isGpsAkurat
                              ? null
                              : _tampilkanPesanGpsNonaktif,
                          borderRadius: BorderRadius.circular(20),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 2,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  _isGpsAkurat
                                      ? Icons.my_location
                                      : Icons.location_off_rounded,
                                  size: 14,
                                  color: _isGpsAkurat
                                      ? AppColors.primary
                                      : Colors.deepOrange,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _isGpsAkurat
                                      ? 'GPS Akurat'
                                      : 'GPS Tidak Aktif',
                                  style: GoogleFonts.nunito(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: _isGpsAkurat
                                        ? AppColors.primary
                                        : Colors.deepOrange,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // ---- Peta OpenStreetMap (flutter_map) ----
                    MitraMapPicker(
                      initialCenter: LatLng(_lat, _lng),
                      isEditing: _isEditingPin,
                      onPositionChanged: _onPositionChanged,
                      onGpsStatusChanged: (isAkurat) {
                        if (mounted) setState(() => _isGpsAkurat = isAkurat);
                      },
                      onToggleEdit: _toggleEditPin,
                    ),
                    const SizedBox(height: 10),

                    // ---- Kartu Alamat & Tombol Ubah Pin ----
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _kBorder, width: 1),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.location_on,
                            size: 18,
                            color: AppColors.orange,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _namaTempat,
                                  style: GoogleFonts.poppins(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textDark,
                                  ),
                                ),
                                Text(
                                  _koordinatText,
                                  style: GoogleFonts.nunito(
                                    fontSize: 13,
                                    color: AppColors.textSoft,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          GestureDetector(
                            onTap: _toggleEditPin,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.orange.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(50),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _isEditingPin
                                        ? Icons.check_circle_outline
                                        : Icons.edit_location_alt,
                                    size: 16,
                                    color: AppColors.orange,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    _isEditingPin ? 'Selesai' : 'Ubah Pin Peta',
                                    style: GoogleFonts.nunito(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.orange,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _lanjutkan,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.orange,
                        foregroundColor: AppColors.textDark,
                        disabledBackgroundColor: AppColors.orange.withOpacity(
                          0.6,
                        ),
                        elevation: 3,
                        shadowColor: AppColors.orange.withOpacity(0.4),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                color: AppColors.textDark,
                                strokeWidth: 2.5,
                              ),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'Lanjutkan',
                                  style: GoogleFonts.poppins(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textDark,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 22,
                                  color: AppColors.textDark,
                                ),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.chevron_left,
                          size: 18,
                          color: AppColors.orange,
                        ),
                        Text(
                          'Kembali ke Buat Kata Sandi',
                          style: GoogleFonts.nunito(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppColors.orange,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String label;
  final bool required;

  const _FieldLabel({required this.label, this.required = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
        if (required)
          Text(
            'Wajib',
            style: GoogleFonts.nunito(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.orange,
            ),
          ),
      ],
    );
  }
}

class _WhiteField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData? icon;
  final int maxLines;

  const _WhiteField({
    required this.controller,
    required this.hint,
    this.icon,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      style: GoogleFonts.nunito(fontSize: 15, color: AppColors.textDark),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.nunito(
          fontSize: 14,
          color: AppColors.textSoft.withOpacity(0.6),
        ),
        prefixIcon: icon != null ? Icon(icon, color: AppColors.textSoft) : null,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _kBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _kBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.orange, width: 1.5),
        ),
      ),
    );
  }
}

class _HintRow extends StatelessWidget {
  final String text;
  const _HintRow({required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.info_outline, size: 16, color: AppColors.textSoft),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: GoogleFonts.nunito(
              fontSize: 13.5,
              height: 1.4,
              color: AppColors.textSoft,
            ),
          ),
        ),
      ],
    );
  }
}

class _ProgressBar extends StatelessWidget {
  final int step;
  final int total;
  final String label;

  const _ProgressBar({
    required this.step,
    required this.total,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Langkah $step dari $total',
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.orange,
              ),
            ),
            Text(
              label,
              style: GoogleFonts.nunito(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textSoft,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(50),
          child: LinearProgressIndicator(
            value: step / total,
            minHeight: 8,
            color: AppColors.primary,
            backgroundColor: _kTrack,
          ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  final String title;
  final String subtitle;

  const _Header({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
      color: AppColors.bg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          Text(
            subtitle,
            style: GoogleFonts.nunito(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textSoft,
            ),
          ),
        ],
      ),
    );
  }
}
