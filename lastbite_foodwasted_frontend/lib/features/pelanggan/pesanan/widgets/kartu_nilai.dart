import 'package:flutter/material.dart';

/// Pembungkus kartu putih bersudut bulat yang dipakai semua bagian
/// halaman Beri Nilai, supaya tampilannya rapi & seragam.
class KartuNilai extends StatelessWidget {
  final Widget child;

  const KartuNilai({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEAE8E0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }
}
