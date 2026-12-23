import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lastbite_foodwasted_mobiledev/features/pelanggan/beranda/model_bahan.dart';
import 'package:lastbite_foodwasted_mobiledev/features/pelanggan/beranda/model_toko.dart';
import 'package:lastbite_foodwasted_mobiledev/features/pelanggan/beranda/widgets/kartu_toko.dart';

void main() {
  testWidgets('KartuToko tampilkan rating asli & Belum ada penilaian bila 0 ulasan',
      (tester) async {
    final tokoAda = TokoGroup.kelompokkan([
      BahanItem.fromJson({
        'id': 1,
        'id_mitra': 10,
        'nama': 'Roti Manis',
        'penjual': 'Toko A',
        'kategori': 'Roti & Pastry',
        'harga': 10000,
        'stok': 3,
        'rating': 4.7,
        'rating_toko': 4.7,
        'jumlah_ulasan': 12,
      }),
    ]).first;

    final tokoKosong = TokoGroup.kelompokkan([
      BahanItem.fromJson({
        'id': 2,
        'id_mitra': 11,
        'nama': 'Croissant',
        'penjual': 'Toko B',
        'kategori': 'Roti & Pastry',
        'harga': 15000,
        'stok': 2,
        'rating': 0,
        'rating_toko': 0,
        'jumlah_ulasan': 0,
      }),
    ]).first;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              KartuToko(toko: tokoAda),
              KartuToko(toko: tokoKosong),
            ],
          ),
        ),
      ),
    );

    expect(find.text('4.7 (12)'), findsOneWidget);
    expect(find.text('Belum ada penilaian'), findsOneWidget);
    expect(find.text('0.0'), findsNothing);
  });
}
