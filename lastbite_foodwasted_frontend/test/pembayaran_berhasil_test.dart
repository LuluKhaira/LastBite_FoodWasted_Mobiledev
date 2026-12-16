import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lastbite_foodwasted_mobiledev/features/pelanggan/pembayaran/halaman_pembayaran_berhasil.dart';
import 'package:lastbite_foodwasted_mobiledev/features/pelanggan/pembayaran/model_hasil_pembayaran.dart';

void main() {
  testWidgets('HalamanPembayaranBerhasil animasi & rincian berjalan normal',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final data = HasilPembayaranData.fromJson({
      'kode': '#LB-261216-0001',
      'metode': 'QRIS',
      'waktu_transaksi': '16 Des 2026, 09.35',
      'qty': 2,
      'harga_satuan': 25000,
      'subtotal': 50000,
      'biaya_layanan': 2000,
      'potongan_voucher': 3000,
      'total': 49000,
      'items': [
        {
          'nama': 'Paket Roti Surplus',
          'qty': 2,
          'harga_satuan': 25000,
          'subtotal': 50000,
        },
      ],
    });

    await tester.pumpWidget(
      MaterialApp(
        home: HalamanPembayaranBerhasil(data: data),
      ),
    );

    // Jalankan animasi sampai timeline (2100ms) & konfeti (2600ms) selesai.
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }

    expect(find.text('Pembayaran berhasil!'), findsOneWidget);
    expect(find.text('Rp49.000'), findsNWidgets(2));
    expect(find.text('QRIS · 16 Des 2026, 09.35'), findsOneWidget);
    expect(find.text('#LB-261216-0001'), findsOneWidget);
    expect(find.text('Rincian pembayaran'), findsOneWidget);
    expect(find.text('Selesai'), findsOneWidget);

    // Buka Rincian pembayaran
    await tester.tap(find.text('Rincian pembayaran'));
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Paket Roti Surplus (2x Rp25.000)'), findsOneWidget);
    expect(find.text('-Rp3.000'), findsOneWidget);
  });
}
