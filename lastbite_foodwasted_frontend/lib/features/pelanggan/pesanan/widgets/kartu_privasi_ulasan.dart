import 'package:flutter/material.dart';
import '../../../../core/tema/tema_lb.dart';
import 'kartu_nilai.dart';

/// Pengaturan privasi nama pembeli saat mengirim ulasan (default: disamarkan).
class KartuPrivasiUlasan extends StatelessWidget {
  final bool tampilkanNama;
  final ValueChanged<bool> onChanged;

  const KartuPrivasiUlasan({
    super.key,
    required this.tampilkanNama,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return KartuNilai(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            tampilkanNama
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
            size: 22,
            color: const Color(0xFF5D665C),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tampilkan nama saya',
                  style: LbText.heading(
                    14,
                    weight: FontWeight.w700,
                    color: LbColors.forest,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Jika mati, namamu disamarkan (contoh: P**a D**i)',
                  style: LbText.body(
                    12,
                    color: LbColors.textGrey,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Switch.adaptive(
            value: tampilkanNama,
            activeTrackColor: LbColors.sageDeep,
            activeThumbColor: Colors.white,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
