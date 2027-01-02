import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lastbite_foodwasted_mobiledev/features/mitra/pages/pesanan/pesanan_ui.dart';
import 'package:lastbite_foodwasted_mobiledev/features/pelanggan/pesanan/widgets/kartu_pesanan.dart';
import 'package:lastbite_foodwasted_mobiledev/features/pelanggan/pesanan/widgets/kartu_riwayat.dart';

void main() {
  testWidgets('KartuPesananAktif aktifkan Batalkan hanya di Menunggu Konfirmasi & tampilkan alasan di status lain',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Map<String, dynamic> buatOrder(Map<String, dynamic> extra) => {
          'kode': 'LB-TEST-01',
          'penjual': 'Toko Uji',
          'inisial': 'TU',
          'alamat': 'Jl. Uji 1',
          'produk': 'Paket Roti',
          'qty': 1,
          'total': 15000,
          'status': 'menunggu',
          'status_bayar': 'lunas',
          'boleh_rute': false,
          'alasan_tidak_bisa_rute': 'Menunggu konfirmasi toko',
          'waktu_ambil': '18.00 - 20.00',
          ...extra,
        };

    // 1. Menunggu Konfirmasi -> tombol Batalkan Pesanan aktif
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: KartuPesananAktif(
            p: buatOrder({'status': 'menunggu', 'boleh_batal': true}),
            onMaps: () {},
            onHubungi: () {},
            onBayar: () {},
            onCek: () {},
            onBatal: () {},
            onDisalin: (_) {},
          ),
        ),
      ),
    ));
    expect(find.text('Batalkan Pesanan'), findsOneWidget);

    // 2. Diproses -> tombol tidak ada, tampil alasan
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: KartuPesananAktif(
            p: buatOrder({'status': 'diproses', 'boleh_batal': false}),
            onMaps: () {},
            onHubungi: () {},
            onBayar: () {},
            onCek: () {},
            onBatal: () {},
            onDisalin: (_) {},
          ),
        ),
      ),
    ));
    expect(find.text('Batalkan Pesanan'), findsNothing);
    expect(
      find.text('Pesanan tidak bisa dibatalkan karena sedang disiapkan mitra.'),
      findsOneWidget,
    );

    // 3. Siap Diambil -> tombol tidak ada, tampil alasan
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: KartuPesananAktif(
            p: buatOrder({'status': 'siap', 'boleh_batal': false}),
            onMaps: () {},
            onHubungi: () {},
            onBayar: () {},
            onCek: () {},
            onBatal: () {},
            onDisalin: (_) {},
          ),
        ),
      ),
    ));
    expect(find.text('Batalkan Pesanan'), findsNothing);
    expect(
      find.text('Pesanan tidak bisa dibatalkan karena sudah siap diambil.'),
      findsOneWidget,
    );
  });

  testWidgets('KartuRiwayat mendukung status ditolak mitra dan info refund manual',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: KartuRiwayat(
            p: const {
              'kode': 'LB-TOLAK-01',
              'penjual': 'Toko Roti',
              'produk': 'Croissant',
              'qty': 1,
              'total': 20000,
              'tanggal': '31 Des 2026',
              'jam': '17:00',
              'metode': 'BANK_TRANSFER',
              'status': 'ditolak',
              'sumber_batal': 'mitra',
              'status_bayar': 'lunas',
              'refund_status': 'gagal_manual',
              'alasan_batal': 'Stok habis',
              'alasan_tidak_bisa_batal':
                  'Pesanan sudah ditolak mitra. Pengembalian dana diproses otomatis.',
              'boleh_rute': false,
              'alasan_tidak_bisa_rute': 'Pesanan ditolak',
            },
            onNota: () {},
            onNilai: () {},
          ),
        ),
      ),
    ));

    expect(find.text('Ditolak Mitra'), findsOneWidget);
    expect(
      find.textContaining('dikembalikan manual oleh tim LastBite'),
      findsOneWidget,
    );
  });

  testWidgets('dialogTolakPesanan mewajibkan alasan dan mengembalikan alasan yang dipilih/diisi',
      (tester) async {
    String? hasil;

    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: ElevatedButton(
            onPressed: () async {
              hasil = await dialogTolakPesanan(context, 'LB-999');
            },
            child: const Text('Buka Dialog'),
          ),
        ),
      ),
    ));

    await tester.tap(find.text('Buka Dialog'));
    await tester.pumpAndSettle();

    // Tekan Ya, Tolak saat kosong -> validasi error muncul, dialog tetap terbuka
    await tester.tap(find.text('Ya, Tolak'));
    await tester.pump();
    expect(find.text('Alasan penolakan wajib diisi.'), findsOneWidget);

    // Pilih chip alasan cepat lalu kirim
    await tester.tap(find.text('Stok habis'));
    await tester.pump();
    await tester.tap(find.text('Ya, Tolak'));
    await tester.pumpAndSettle();

    expect(hasil, 'Stok habis');
  });
}
