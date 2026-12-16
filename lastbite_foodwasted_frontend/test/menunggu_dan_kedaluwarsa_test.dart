import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lastbite_foodwasted_mobiledev/features/pelanggan/pembayaran/halaman_menunggu_pembayaran.dart';
import 'package:lastbite_foodwasted_mobiledev/features/pelanggan/pembayaran/halaman_pembayaran_berhasil.dart';
import 'package:lastbite_foodwasted_mobiledev/features/pelanggan/pembayaran/halaman_pesanan_kedaluwarsa.dart';

void main() {
  testWidgets(
      'HalamanMenungguPembayaran pindah otomatis ke Pembayaran Berhasil saat lunas',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var panggilan = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: HalamanMenungguPembayaran(
          kode: '#LB-TEST-LUNAS',
          namaPaket: 'Roti Kejutan',
          nominalTotal: 25000,
          redirectUrl: 'https://app.sandbox.midtrans.com/snap/v2/vtweb/demo',
          kedaluwarsaPada: DateTime.now().add(const Duration(minutes: 10)),
          cekStatusFn: (kode) async {
            panggilan++;
            if (panggilan == 1) {
              return {'status_bayar': 'menunggu', 'data': {'kode': kode}};
            }
            return {
              'status_bayar': 'lunas',
              'data': {
                'kode': kode,
                'produk': 'Roti Kejutan',
                'qty': 1,
                'harga_satuan': 23000,
                'biaya_layanan': 2000,
                'total': 25000,
                'metode': 'QRIS',
                'waktu_transaksi': '16 Des 2026, 12.15',
              },
            };
          },
        ),
      ),
    );

    expect(find.text('Menunggu pembayaran...'), findsOneWidget);
    expect(find.text('Buka halaman pembayaran lagi'), findsOneWidget);

    // Tunggu 1 interval polling (3 detik) + animasi masuk layar berhasil.
    await tester.pump(const Duration(seconds: 3));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }

    expect(find.byType(HalamanPembayaranBerhasil), findsOneWidget);
    expect(find.text('Pembayaran berhasil!'), findsOneWidget);
  });

  testWidgets(
      'Jika waktu habis namun server membalas lunas, status lunas tetap menang',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: HalamanMenungguPembayaran(
          kode: '#LB-TEST-TEPAT-WAKTU',
          namaPaket: 'Paket Siap Santap',
          nominalTotal: 18000,
          redirectUrl: '',
          kedaluwarsaPada: DateTime.now().subtract(const Duration(seconds: 1)),
          cekStatusFn: (kode) async => {
            'status_bayar': 'lunas',
            'data': {
              'kode': kode,
              'produk': 'Paket Siap Santap',
              'qty': 1,
              'harga_satuan': 16000,
              'biaya_layanan': 2000,
              'total': 18000,
              'metode': 'GOPAY',
              'waktu_transaksi': '16 Des 2026, 12.16',
            },
          },
        ),
      ),
    );

    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }

    expect(find.byType(HalamanPembayaranBerhasil), findsOneWidget);
    expect(find.byType(HalamanPesananKedaluwarsa), findsNothing);
  });

  testWidgets('HalamanMenungguPembayaran tampilkan layar kedaluwarsa saat expire',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: HalamanMenungguPembayaran(
          kode: '#LB-TEST-EXPIRED',
          namaPaket: 'Roti Gandum Surplus',
          nominalTotal: 32000,
          redirectUrl: '',
          kedaluwarsaPada: DateTime.now().subtract(const Duration(seconds: 1)),
          cekStatusFn: (kode) async => {
            'status_bayar': 'kedaluwarsa',
            'data': {'kode': kode},
          },
        ),
      ),
    );

    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }

    expect(find.byType(HalamanPesananKedaluwarsa), findsOneWidget);
    expect(find.text('Maaf, pesanan sudah kedaluwarsa'), findsOneWidget);
    expect(find.text('Roti Gandum Surplus'), findsOneWidget);
    expect(find.text('Rp32.000'), findsOneWidget);
    expect(find.text('Buat Pesanan Baru'), findsOneWidget);
    expect(find.text('Kembali ke Beranda'), findsOneWidget);
  });
}
