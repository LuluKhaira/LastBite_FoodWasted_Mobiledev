import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

import 'package:lastbite_foodwasted_mobiledev/core/widgets/peta_pilih_titik_screen.dart';
import 'package:lastbite_foodwasted_mobiledev/features/auth/daftar_screen.dart';
import 'package:lastbite_foodwasted_mobiledev/features/auth/lupa_kata_sandi_screen.dart';
import 'package:lastbite_foodwasted_mobiledev/features/auth/masuk_screen.dart';
import 'package:lastbite_foodwasted_mobiledev/features/mitra/pages/profil/edit_profil_toko_screen.dart';
import 'package:lastbite_foodwasted_mobiledev/features/mitra/pages/profil/mitra_profil_screen.dart';
import 'package:lastbite_foodwasted_mobiledev/features/pelanggan/beranda/widgets/header_beranda.dart';
import 'package:lastbite_foodwasted_mobiledev/features/pelanggan/pesanan/halaman_beri_nilai.dart';
import 'package:lastbite_foodwasted_mobiledev/features/pelanggan/profil/halaman_edit_profil.dart';
import 'package:lastbite_foodwasted_mobiledev/features/pelanggan/profil/halaman_keamanan.dart';
import 'package:lastbite_foodwasted_mobiledev/features/pelanggan/profil/halaman_lokasi_favorit.dart';
import 'package:lastbite_foodwasted_mobiledev/features/pelanggan/profil/halaman_notifikasi_pelanggan.dart';
import 'package:lastbite_foodwasted_mobiledev/features/pelanggan/profil/halaman_profil.dart';
import 'package:lastbite_foodwasted_mobiledev/features/pelanggan/profil/halaman_ulasan.dart';

void main() {
  testWidgets('Smoke test build layar auth & profil tanpa TypeError', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Widget wrap(Widget w) => MaterialApp(home: w);

    final profil = ProfilData.fromJson({
      'name': 'rara',
      'nama_pengguna': null,
      'email': null,
      'phone': '6281372448140',
      'foto_profil': null,
      'inisial': '',
    });

    for (final page in <Widget>[
      const MasukScreen(),
      const DaftarScreen(),
      const LupaKataSandiScreen(),
      HalamanEditProfil(data: profil),
      const ProfilScreen(),
      const KeamananAkunScreen(),
      const LokasiFavoritScreen(),
      const HalamanNotifikasiPelanggan(),
      const UlasanScreen(),
      const HalamanBeriNilai(
        kode: 'LB-261030-0402',
        penjual: 'ulul',
        alamat: 'perumahan',
        produk: 'Paket Roti',
        gambar: '',
        qty: 1,
        hargaSatuan: 5000,
        hargaAsliSatuan: 10000,
      ),
      const Scaffold(
        body: LbHeaderHijau(
          tampilkanSapaan: true,
          children: [SizedBox()],
        ),
      ),
      const MitraProfilScreen(phoneNumber: '08123456789'),
      const EditProfilTokoScreen(
        namaToko: 'ulul',
        alamat: 'Batam',
        phoneNumber: '08123456789',
      ),
      const PetaPilihTitikScreen(
        initialCenter: LatLng(1.13, 104.05),
      ),
    ]) {
      await tester.pumpWidget(wrap(page));
      expect(tester.takeException(), isNull, reason: 'Failed on ${page.runtimeType}');
    }
  });
}
