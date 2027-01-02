import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

import 'package:lastbite_foodwasted_mobiledev/core/widgets/hitung_mundur_pesanan.dart';
import 'package:lastbite_foodwasted_mobiledev/core/widgets/peta_pilih_titik_screen.dart';
import 'package:lastbite_foodwasted_mobiledev/features/mitra/pages/pesanan/mitra_pesanan_detail_screen.dart';
import 'package:lastbite_foodwasted_mobiledev/features/mitra/pages/pesanan/widgets/peta_lokasi_pembeli_card.dart';
import 'package:lastbite_foodwasted_mobiledev/features/auth/daftar_screen.dart';
import 'package:lastbite_foodwasted_mobiledev/features/auth/lupa_kata_sandi_screen.dart';
import 'package:lastbite_foodwasted_mobiledev/features/auth/masuk_screen.dart';
import 'package:lastbite_foodwasted_mobiledev/features/mitra/pages/profil/edit_profil_toko_screen.dart';
import 'package:lastbite_foodwasted_mobiledev/features/mitra/pages/profil/mitra_profil_screen.dart';
import 'package:lastbite_foodwasted_mobiledev/features/pelanggan/beranda/widgets/header_beranda.dart';
import 'package:lastbite_foodwasted_mobiledev/features/pelanggan/pembayaran/halaman_pembayaran_berhasil.dart';
import 'package:lastbite_foodwasted_mobiledev/features/pelanggan/pembayaran/model_hasil_pembayaran.dart';
import 'package:lastbite_foodwasted_mobiledev/features/pelanggan/pesanan/halaman_beri_nilai.dart';
import 'package:lastbite_foodwasted_mobiledev/features/pelanggan/pesanan/widgets/kartu_pesanan.dart';
import 'package:lastbite_foodwasted_mobiledev/features/pelanggan/pesanan/widgets/kartu_riwayat.dart';
import 'package:lastbite_foodwasted_mobiledev/features/pelanggan/peta/halaman_peta.dart';
import 'package:lastbite_foodwasted_mobiledev/features/pelanggan/peta/halaman_rute_toko.dart';
import 'package:lastbite_foodwasted_mobiledev/features/pelanggan/peta/model_rute_pesanan.dart';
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
      const HalamanPeta(denganNavbar: false),
      HalamanPembayaranBerhasil(
        data: HasilPembayaranData.fromJson({
          'kode': 'LB-261220-001',
          'metode': 'QRIS',
          'total': 17000,
          'penjual': 'Toko Harmoni',
          'alamat': 'Jl. Engku Putri',
          'lat': 1.1302,
          'lng': 104.0531,
          'status': 'menunggu',
          'status_bayar': 'lunas',
        }),
      ),
      const HalamanRuteToko(
        pesanan: DataRutePesanan(
          kode: 'LB-261220-001',
          namaToko: 'Toko Harmoni',
          alamat: 'Jl. Engku Putri',
          latitude: 1.1302,
          longitude: 104.0531,
          status: 'siap',
          statusBayar: 'lunas',
          total: 17000,
        ),
      ),
      const HalamanRuteToko(
        pesanan: DataRutePesanan(
          kode: 'LB-261220-002',
          namaToko: 'Toko Batal',
          alamat: 'Batam',
          status: 'dibatalkan',
          statusBayar: 'refund',
          total: 17000,
        ),
      ),
      const HalamanRuteToko(
        pesanan: DataRutePesanan(
          kode: 'LB-261220-003',
          namaToko: 'Toko Tanpa Pin',
          alamat: 'Batam Center',
          status: 'menunggu',
          statusBayar: 'lunas',
          total: 17000,
        ),
      ),
    ]) {
      await tester.pumpWidget(wrap(page));
      expect(tester.takeException(), isNull, reason: 'Failed on ${page.runtimeType}');
    }

    // Pastikan tombol Petunjuk Arah aktif hanya untuk pesanan valid & nonaktif untuk riwayat
    await tester.pumpWidget(
      wrap(
        Scaffold(
          body: Column(
            children: [
              KartuPesananAktif(
                p: const {
                  'kode': 'LB-001',
                  'penjual': 'Toko A',
                  'produk': 'Roti',
                  'qty': 1,
                  'status': 'siap',
                  'status_bayar': 'lunas',
                  'total': 10000,
                  'alamat': 'Batam',
                },
                onMaps: () {},
                onHubungi: () {},
                onBayar: () {},
                onCek: () {},
                onBatal: () {},
                onDisalin: (_) {},
              ),
              KartuRiwayat(
                p: const {
                  'kode': 'LB-002',
                  'penjual': 'Toko A',
                  'produk': 'Roti',
                  'qty': 1,
                  'status': 'selesai',
                  'status_bayar': 'lunas',
                  'total': 10000,
                  'tanggal': 'Hari ini',
                  'jam': '10.00',
                },
                onNota: () {},
                onNilai: () {},
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.text('Petunjuk Arah'), findsOneWidget);
    expect(find.textContaining('Petunjuk Arah nonaktif'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Smoke test HitungMundurPesanan (server-synced countdown), MitraPesananDetailScreen, & PetaLokasiPembeliCard
    final serverNow = DateTime.now().toUtc();
    final batas2Menit = serverNow.add(const Duration(minutes: 2, seconds: 10));
    await tester.pumpWidget(
      wrap(
        Scaffold(
          body: Column(
            children: [
              HitungMundurPesanan(
                batasIso: batas2Menit.toIso8601String(),
                waktuServerIso: serverNow.toIso8601String(),
                awalan: 'Sisa ',
              ),
              const PetaLokasiPembeliCard(
                phoneNumber: '08123456789',
                kodePesanan: 'LB-261221-0001',
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.textContaining('Sisa 02:'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      wrap(
        MitraPesananDetailScreen(
          phoneNumber: '08123456789',
          data: {
            'kode': 'LB-261221-0001',
            'status': 'menunggu',
            'status_enum': 'WAITING_PREPARATION',
            'status_bayar': 'lunas',
            'produk': 'Paket Roti',
            'qty': 1,
            'total': 15000,
            'harga_satuan': 13000,
            'biaya_layanan': 2000,
            'batas_respons': batas2Menit.toIso8601String(),
            'waktu_server': serverNow.toIso8601String(),
          },
          onAksi: (_, _, {alasan}) async => true,
        ),
      ),
    );
    expect(find.text('Terima'), findsOneWidget);
    expect(find.text('Tolak'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Status final tidak menampilkan tombol aksi
    await tester.pumpWidget(
      wrap(
        MitraPesananDetailScreen(
          phoneNumber: '08123456789',
          data: const {
            'kode': 'LB-261221-0002',
            'status': 'tidak_diambil',
            'status_enum': 'EXPIRED_NOT_PICKED_UP',
            'status_bayar': 'lunas',
            'produk': 'Paket Roti',
            'qty': 1,
            'total': 15000,
          },
          onAksi: (_, _, {alasan}) async => true,
        ),
      ),
    );
    expect(find.text('Kedaluwarsa'), findsOneWidget);
    expect(find.text('Terima'), findsNothing);
    expect(find.text('Tandai Siap'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
