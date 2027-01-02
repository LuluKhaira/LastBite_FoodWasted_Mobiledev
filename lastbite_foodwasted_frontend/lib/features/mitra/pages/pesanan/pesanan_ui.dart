import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lastbite_foodwasted_mobiledev/core/theme/app_colors.dart';
import 'scan_ambil_pesanan_screen.dart';

/// Fase pesanan yang disederhanakan agar mudah dibaca.
enum PesananFase { bayar, baru, diproses, siap, selesai, kedaluwarsa, batal }

/// Tentukan fase dari data API.
/// Backend (Pesanan::toApi) mengirim `status_enum` dan `status`.
PesananFase faseDari(Map<String, dynamic> p) {
  switch ((p['status_enum'] ?? '').toString()) {
    case 'PENDING_PAYMENT':
      return PesananFase.bayar;
    case 'WAITING_PREPARATION':
      return PesananFase.baru;
    case 'IN_PREPARATION':
      return PesananFase.diproses;
    case 'READY_FOR_PICKUP':
      return PesananFase.siap;
    case 'COMPLETED':
      return PesananFase.selesai;
    case 'EXPIRED_NOT_PICKED_UP':
      return PesananFase.kedaluwarsa;
    case 'CANCELLED':
      final statusLabel = (p['status_label'] ?? '').toString().toLowerCase();
      final sumberBatal = (p['sumber_batal'] ?? '').toString().toLowerCase();
      if (statusLabel == 'kedaluwarsa' || sumberBatal == 'sistem') {
        return PesananFase.kedaluwarsa;
      }
      return PesananFase.batal;
  }
  switch ((p['status'] ?? '').toString().toLowerCase()) {
    case 'diproses':
    case 'in_preparation':
      return PesananFase.diproses;
    case 'siap':
    case 'siap diambil':
    case 'siap_diambil':
      return PesananFase.siap;
    case 'selesai':
      return PesananFase.selesai;
    case 'tidak_diambil':
    case 'kedaluwarsa':
    case 'expired_not_picked_up':
      return PesananFase.kedaluwarsa;
    case 'dibatalkan':
    case 'ditolak':
    case 'batal':
      return PesananFase.batal;
  }
  return PesananFase.baru;
}

extension PesananFaseX on PesananFase {
  bool get isFinal =>
      this == PesananFase.selesai ||
      this == PesananFase.kedaluwarsa ||
      this == PesananFase.batal;

  String get label => switch (this) {
        PesananFase.bayar => 'Menunggu pembayaran',
        PesananFase.baru => 'Menunggu konfirmasi',
        PesananFase.diproses => 'Sedang disiapkan',
        PesananFase.siap => 'Siap diambil',
        PesananFase.selesai => 'Selesai',
        PesananFase.kedaluwarsa => 'Kedaluwarsa',
        PesananFase.batal => 'Dibatalkan',
      };

  /// Kalimat petunjuk singkat untuk mitra.
  String get petunjuk => switch (this) {
        PesananFase.bayar => 'Pembeli belum membayar. Tunggu sampai lunas.',
        PesananFase.baru =>
          'Pesanan baru masuk! Tekan "Terima" untuk mulai menyiapkan atau "Tolak" sebelum batas waktu habis.',
        PesananFase.diproses =>
          'Segera siapkan paket makanan, lalu tekan "Tandai Siap" sebelum batas waktu penyiapan berakhir.',
        PesananFase.siap =>
          'Pembeli sedang menuju toko. Selesaikan dengan scan QR atau kode manual saat makanan diambil.',
        PesananFase.selesai => 'Pesanan sudah diambil pembeli (status final).',
        PesananFase.kedaluwarsa =>
          'Pesanan kedaluwarsa karena melewati batas waktu (status final).',
        PesananFase.batal => 'Pesanan telah dibatalkan (status final).',
      };

  Color get warna => switch (this) {
        PesananFase.bayar => AppColors.textSoft,
        PesananFase.baru => AppColors.orange,
        PesananFase.diproses => const Color(0xFF0284C7),
        PesananFase.siap => AppColors.primary,
        PesananFase.selesai => AppColors.primary,
        PesananFase.kedaluwarsa => AppColors.merah,
        PesananFase.batal => AppColors.merah,
      };
}

/// Format rupiah: 12500 -> Rp12.500
String rp(dynamic v) {
  final n = (v is num) ? v.toInt() : int.tryParse('$v') ?? 0;
  final s = n.abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return 'Rp$b';
}

/// Dialog konfirmasi + alasan wajib sebelum mitra menolak pesanan.
/// Mengembalikan alasan penolakan, atau null jika dibatalkan.
Future<String?> dialogTolakPesanan(BuildContext context, String kode) {
  return showDialog<String>(
    context: context,
    builder: (_) => _DialogTolakPesanan(kode: kode),
  );
}

class _DialogTolakPesanan extends StatefulWidget {
  final String kode;
  const _DialogTolakPesanan({required this.kode});

  @override
  State<_DialogTolakPesanan> createState() => _DialogTolakPesananState();
}

class _DialogTolakPesananState extends State<_DialogTolakPesanan> {
  static const _opsiCepat = [
    'Stok habis',
    'Toko segera tutup',
    'Bahan tidak tersedia',
    'Pesanan tidak dapat disiapkan',
  ];

  final _ctrl = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _kirim() {
    final alasan = _ctrl.text.trim();
    if (alasan.isEmpty) {
      setState(() => _error = 'Alasan penolakan wajib diisi.');
      return;
    }
    Navigator.pop(context, alasan);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text('Tolak pesanan ini?', style: AppColors.heading(fontSize: 17)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pesanan #${widget.kode} akan dibatalkan dan dana dikembalikan penuh ke pembeli.',
              style: AppColors.body(fontSize: 13.5, color: AppColors.textSoft),
            ),
            const SizedBox(height: 12),
            Text(
              'Pilih atau tulis alasan penolakan:',
              style: AppColors.body(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _opsiCepat.map((opsi) {
                final dipilih = _ctrl.text.trim() == opsi;
                return ChoiceChip(
                  label: Text(
                    opsi,
                    style: GoogleFonts.poppins(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: dipilih ? AppColors.merah : AppColors.textDark,
                    ),
                  ),
                  selected: dipilih,
                  selectedColor: AppColors.merah.withValues(alpha: 0.12),
                  backgroundColor: const Color(0xFFF5F5F3),
                  side: BorderSide(
                    color: dipilih ? AppColors.merah : Colors.grey.shade300,
                  ),
                  onSelected: (_) {
                    setState(() {
                      _ctrl.text = opsi;
                      _ctrl.selection = TextSelection.fromPosition(
                        TextPosition(offset: opsi.length),
                      );
                      _error = null;
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _ctrl,
              maxLength: 255,
              maxLines: 2,
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              decoration: InputDecoration(
                hintText: 'Contoh: Stok paket hari ini sudah habis',
                hintStyle: AppColors.body(
                  fontSize: 12.5,
                  color: AppColors.textSoft,
                ),
                errorText: _error,
                filled: true,
                fillColor: const Color(0xFFF8F8F6),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.primary),
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Tidak',
              style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600, color: AppColors.textSoft)),
        ),
        TextButton(
          onPressed: _kirim,
          child: Text('Ya, Tolak',
              style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w700, color: AppColors.merah)),
        ),
      ],
    );
  }
}

/// Buka layar scan QR / kode manual. Mengembalikan true kalau pengambilan berhasil.
Future<bool> bukaScanAmbil(
  BuildContext context, {
  required String phone,
  String? kode,
  String? pembeli,
  bool manual = false,
}) async {
  final r = await Navigator.push<bool>(
    context,
    MaterialPageRoute(
      builder: (_) => ScanAmbilPesananScreen(
        phoneNumber: phone,
        kodePesanan: kode,
        namaPembeli: pembeli,
        mulaiManual: manual,
      ),
    ),
  );
  return r == true;
}
