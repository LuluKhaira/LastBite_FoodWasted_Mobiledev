import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lastbite_foodwasted_mobiledev/core/theme/app_colors.dart';

import 'warna_lokal.dart';

/// Menghitung jumlah kata pada teks untuk batas Detail Isi Paket (maks. 150 kata).
int hitungKataTeks(String teks) {
  final bersih = teks.trim();
  if (bersih.isEmpty) return 0;
  return bersih.split(RegExp(r'\s+')).where((e) => e.isNotEmpty).length;
}

Widget labelFormWajib(String teks, TextStyle style) {
  return RichText(
    text: TextSpan(
      children: [
        TextSpan(text: teks, style: style),
        const TextSpan(
          text: ' *',
          style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
        ),
      ],
    ),
  );
}

/// Stepper jumlah paket tersedia dengan tombol (-) dan (+), default & minimal 1.
class StepperJumlahPaketField extends StatelessWidget {
  final int jumlah;
  final ValueChanged<int> onChanged;
  final bool modeEdit;

  const StepperJumlahPaketField({
    super.key,
    required this.jumlah,
    required this.onChanged,
    this.modeEdit = false,
  });

  @override
  Widget build(BuildContext context) {
    final aman = jumlah < 1 ? 1 : jumlah;
    final bisaKurang = aman > 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            labelFormWajib(
              modeEdit ? 'Jumlah Paket Tersedia' : 'JUMLAH PAKET TERSEDIA',
              AppColors.body(
                fontSize: modeEdit ? 12 : 11,
                fontWeight: FontWeight.w700,
                color: WarnaLokal.textSoft,
              ),
            ),
            Text(
              'Minimal 1 paket',
              style: AppColors.body(fontSize: 11, color: WarnaLokal.textSoft),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: WarnaLokal.border),
          ),
          child: Row(
            children: [
              _TombolStepper(
                ikon: Icons.remove_rounded,
                aktif: bisaKurang,
                onTap: bisaKurang ? () => onChanged(aman - 1) : null,
              ),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$aman Paket',
                      textAlign: TextAlign.center,
                      style: AppColors.heading(
                        fontSize: 16,
                        color: WarnaLokal.textDark,
                      ),
                    ),
                    Text(
                      'Tersedia untuk dipesan',
                      textAlign: TextAlign.center,
                      style: AppColors.body(
                        fontSize: 11,
                        color: WarnaLokal.textSoft,
                      ),
                    ),
                  ],
                ),
              ),
              _TombolStepper(
                ikon: Icons.add_rounded,
                aktif: aman < 999,
                onTap: aman < 999 ? () => onChanged(aman + 1) : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TombolStepper extends StatelessWidget {
  final IconData ikon;
  final bool aktif;
  final VoidCallback? onTap;

  const _TombolStepper({
    required this.ikon,
    required this.aktif,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: aktif ? WarnaLokal.mintDeep : const Color(0xFFF3F4F6),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: 38,
          height: 38,
          child: Icon(
            ikon,
            size: 20,
            color: aktif ? WarnaLokal.primaryDark : Colors.grey.shade400,
          ),
        ),
      ),
    );
  }
}

/// Input angka Porsi per Paket (Disarankan), mendukung ketik langsung & tombol cepat -/+.
class InputPorsiPaketField extends StatelessWidget {
  final TextEditingController controller;
  final bool modeEdit;

  const InputPorsiPaketField({
    super.key,
    required this.controller,
    this.modeEdit = false,
  });

  void _ubah(int delta) {
    final sekarang = int.tryParse(controller.text.trim()) ?? 0;
    final baru = (sekarang + delta).clamp(1, 100);
    controller.text = '$baru';
    controller.selection = TextSelection.collapsed(offset: controller.text.length);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, val, _) {
        final angka = int.tryParse(val.text.trim());
        final helper = (angka != null && angka > 0)
            ? '1 paket untuk $angka orang'
            : 'Contoh: 1 paket untuk 1 orang atau 1 paket untuk 2 orang';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  modeEdit ? 'Porsi per Paket' : 'PORSI PER PAKET',
                  style: AppColors.body(
                    fontSize: modeEdit ? 12 : 11,
                    fontWeight: FontWeight.w700,
                    color: WarnaLokal.textSoft,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: WarnaLokal.mint,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'Disarankan',
                    style: AppColors.body(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: WarnaLokal.primaryDark,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: WarnaLokal.border),
              ),
              child: Row(
                children: [
                  _TombolStepper(
                    ikon: Icons.remove_rounded,
                    aktif: (angka ?? 0) > 1,
                    onTap: (angka ?? 0) > 1 ? () => _ubah(-1) : null,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: controller,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(3),
                      ],
                      style: AppColors.heading(
                        fontSize: 15,
                        color: WarnaLokal.textDark,
                      ),
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        isDense: true,
                        hintText: '1',
                        hintStyle: AppColors.body(
                          fontSize: 14,
                          color: WarnaLokal.textSoft,
                        ),
                      ),
                    ),
                  ),
                  Text(
                    'orang / paket',
                    style: AppColors.body(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: WarnaLokal.textSoft,
                    ),
                  ),
                  const SizedBox(width: 8),
                  _TombolStepper(
                    ikon: Icons.add_rounded,
                    aktif: (angka ?? 0) < 100,
                    onTap: (angka ?? 0) < 100 ? () => _ubah(1) : null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              helper,
              style: AppColors.body(
                fontSize: 11,
                color: (angka != null && angka > 0)
                    ? WarnaLokal.primaryDark
                    : WarnaLokal.textSoft,
                fontWeight: (angka != null && angka > 0)
                    ? FontWeight.w600
                    : FontWeight.normal,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Textarea Detail Isi Paket (Opsional, maksimal 150 kata).
class InputDetailIsiPaketField extends StatelessWidget {
  final TextEditingController controller;
  final bool modeEdit;
  static const int batasKata = 150;

  const InputDetailIsiPaketField({
    super.key,
    required this.controller,
    this.modeEdit = false,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, val, _) {
        final jumlahKata = hitungKataTeks(val.text);
        final lewatBatas = jumlahKata > batasKata;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  modeEdit ? 'Detail Isi Paket' : 'DETAIL ISI PAKET',
                  style: AppColors.body(
                    fontSize: modeEdit ? 12 : 11,
                    fontWeight: FontWeight.w700,
                    color: WarnaLokal.textSoft,
                  ),
                ),
                Text(
                  'Opsional • $jumlahKata/$batasKata kata',
                  style: AppColors.body(
                    fontSize: 11,
                    fontWeight: lewatBatas ? FontWeight.w700 : FontWeight.normal,
                    color: lewatBatas ? Colors.redAccent : WarnaLokal.textSoft,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: lewatBatas ? Colors.redAccent : WarnaLokal.border,
                ),
              ),
              child: TextField(
                controller: controller,
                minLines: 3,
                maxLines: 5,
                style: AppColors.body(fontSize: 14),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  hintText:
                      'Contoh: nasi putih, chicken katsu, sayuran, dan saus.',
                  hintStyle: AppColors.body(
                    fontSize: 13,
                    color: WarnaLokal.textSoft,
                  ),
                ),
              ),
            ),
            if (lewatBatas) ...[
              const SizedBox(height: 4),
              Text(
                'Detail isi paket maksimal $batasKata kata.',
                style: AppColors.body(
                  fontSize: 11,
                  color: Colors.redAccent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
