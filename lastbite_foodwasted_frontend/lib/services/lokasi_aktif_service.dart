import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LokasiAktif {
  final double latitude;
  final double longitude;
  final String nama;
  final String alamat;
  final String? label;
  final bool sudahDipilih;
  final int radiusMeter;

  const LokasiAktif({
    required this.latitude,
    required this.longitude,
    required this.nama,
    required this.alamat,
    this.label,
    this.sudahDipilih = false,
    this.radiusMeter = 1000,
  });

  static const LokasiAktif defaultBatam = LokasiAktif(
    latitude: 1.1300,
    longitude: 104.0500,
    nama: 'Batam Center',
    alamat: 'Jl. Ahmad Yani, Batam Center, Kota Batam',
    sudahDipilih: false,
    radiusMeter: 1000,
  );

  LatLng get latLng => LatLng(latitude, longitude);

  String get judulHeader {
    final l = (label ?? '').trim();
    if (l.isNotEmpty) return '$l • $nama';
    return nama.trim().isNotEmpty ? nama : 'Batam Center';
  }

  String get teksBarisBeranda {
    final n = nama.trim();
    final a = alamat.trim();
    if (n.isEmpty && a.isEmpty) return 'Batam Center';
    if (a.isEmpty || a.toLowerCase() == n.toLowerCase()) return n;
    return '$n • $a';
  }

  LokasiAktif copyWith({
    double? latitude,
    double? longitude,
    String? nama,
    String? alamat,
    String? label,
    bool? sudahDipilih,
    int? radiusMeter,
  }) {
    return LokasiAktif(
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      nama: nama ?? this.nama,
      alamat: alamat ?? this.alamat,
      label: label ?? this.label,
      sudahDipilih: sudahDipilih ?? this.sudahDipilih,
      radiusMeter: radiusMeter ?? this.radiusMeter,
    );
  }
}

/// Mengelola penyimpanan lokal lokasi aktif pembeli (SharedPreferences)
/// agar pengguna tidak ditanya ulang setiap membuka aplikasi.
class LokasiAktifService {
  LokasiAktifService._();

  static const _kLat = 'lb_lokasi_lat';
  static const _kLng = 'lb_lokasi_lng';
  static const _kNama = 'lb_lokasi_nama';
  static const _kAlamat = 'lb_lokasi_alamat';
  static const _kLabel = 'lb_lokasi_label';
  static const _kDipilih = 'lb_lokasi_sudah_dipilih';
  static const _kRadius = 'lb_lokasi_radius_m';

  static final ValueNotifier<LokasiAktif> notifier =
      ValueNotifier<LokasiAktif>(LokasiAktif.defaultBatam);

  static bool _loaded = false;

  static Future<LokasiAktif> muat() async {
    if (_loaded) return notifier.value;
    try {
      final prefs = await SharedPreferences.getInstance();
      final sudah = prefs.getBool(_kDipilih) ?? false;
      final lat = prefs.getDouble(_kLat);
      final lng = prefs.getDouble(_kLng);
      final nama = prefs.getString(_kNama);
      final alamat = prefs.getString(_kAlamat);
      final label = prefs.getString(_kLabel);
      final radius = prefs.getInt(_kRadius) ?? 1000;

      if (lat != null && lng != null && nama != null && nama.isNotEmpty) {
        notifier.value = LokasiAktif(
          latitude: lat,
          longitude: lng,
          nama: nama,
          alamat: alamat ?? nama,
          label: (label != null && label.isNotEmpty) ? label : null,
          sudahDipilih: sudah,
          radiusMeter: radius,
        );
      } else {
        notifier.value = LokasiAktif.defaultBatam.copyWith(radiusMeter: radius);
      }
      _loaded = true;
    } catch (_) {}
    return notifier.value;
  }

  static Future<void> simpan(LokasiAktif lokasi) async {
    final baru = lokasi.copyWith(sudahDipilih: true);
    notifier.value = baru;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_kLat, baru.latitude);
      await prefs.setDouble(_kLng, baru.longitude);
      await prefs.setString(_kNama, baru.nama);
      await prefs.setString(_kAlamat, baru.alamat);
      if (baru.label != null && baru.label!.isNotEmpty) {
        await prefs.setString(_kLabel, baru.label!);
      } else {
        await prefs.remove(_kLabel);
      }
      await prefs.setBool(_kDipilih, true);
      await prefs.setInt(_kRadius, baru.radiusMeter);
    } catch (_) {}
  }

  static Future<void> simpanRadius(int radiusMeter) async {
    notifier.value = notifier.value.copyWith(radiusMeter: radiusMeter);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kRadius, radiusMeter);
    } catch (_) {}
  }
}