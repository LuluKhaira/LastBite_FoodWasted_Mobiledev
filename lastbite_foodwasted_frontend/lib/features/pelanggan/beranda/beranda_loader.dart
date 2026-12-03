import 'dart:async';
import 'package:flutter/material.dart';
import 'api_service.dart';
import 'beranda_widgets.dart';

/// Lokasi pembeli sementara (Batam Center) sampai fitur GPS dibuat.
const double kLatPembeli = 1.1300;
const double kLngPembeli = 104.0500;

/// Dipakai BerandaScreen & BerandaUntukTernakScreen:
/// ambil data dari API dan cari (debounce).
///
/// ATURAN KATEGORI UTAMA TOKO:
/// Toko tampil di beranda sesuai jenis produk yang PALING BANYAK ia unggah
/// ('dimakan' atau 'ternak'). Kalau jumlahnya sama, toko masuk 'dimakan'.
/// Toko tetap boleh menjual jenis lain; produk itu ikut tampil di halaman
/// toko, tetapi tokonya tidak pindah beranda.
/// Jumlah dihitung dari SEMUA produk toko (tanpa terpengaruh pencarian).
mixin BerandaLoader<T extends StatefulWidget> on State<T> {
  bool get isTernak;

  String query = '';
  List<BahanItem> items = [];
  bool loading = true;
  String? error;

  Timer? _debounce;
  int _reqId = 0;

  @override
  void initState() {
    super.initState();
    muatData();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<List<BahanItem>> _ambil(String tipe, {required bool polos}) async {
    final data = await ApiService.getProduk(
      tipe: tipe,
      q: polos ? null : query,
      lat: kLatPembeli,
      lng: kLngPembeli,
    );
    // tipe dipastikan sesuai permintaan, supaya pengelompokan tidak
    // bergantung pada isi JSON.
    return data.map((j) => BahanItem.fromJson({...j, 'tipe': tipe})).toList();
  }

  Future<void> muatData() async {
    final id = ++_reqId;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final adaSaringan = query.trim().isNotEmpty;

      // Daftar lengkap dan hasil pencarian untuk tipe 'dimakan' & 'olahan_dapur'.
      final lengkap = await Future.wait([
        _ambil('dimakan', polos: true),
        _ambil('olahan_dapur', polos: true),
      ]);
      final hasil = adaSaringan
          ? await Future.wait([
              _ambil('dimakan', polos: false),
              _ambil('olahan_dapur', polos: false),
            ])
          : lengkap;

      // Pada beranda utama (!isTernak), tampilkan produk 'dimakan' dan 'olahan_dapur'.
      final List<BahanItem> tampil = isTernak
          ? hasil[1]
          : [...hasil[0], ...hasil[1]];

      if (!mounted || id != _reqId) return;
      setState(() {
        items = tampil;
        loading = false;
      });
    } catch (e) {
      if (!mounted || id != _reqId) return;
      setState(() {
        items = [];
        loading = false;
        error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  void cariTeks(String v) {
    query = v;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), muatData);
  }
}