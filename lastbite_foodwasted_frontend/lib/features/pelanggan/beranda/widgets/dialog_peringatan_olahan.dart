import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/tema/tema_lb.dart';

// ============================================================
// KONSTANTA GAYA & WARNA DIALOG PERINGATAN OLAHAN DAPUR
// ============================================================
const _kWarnaKartu = Colors.white;
const _kWarnaJudul = Color(0xFF1F2421);
const _kWarnaDeskripsi = Color(0xFF525A54);
const _kWarnaCatatan = Color(0xFF8A928C);

const _kMerahUtama = Color(0xFFD32F2F);
const _kMerahTua = Color(0xFFB71C1C);
const _kMerahLembut = Color(0xFFFDECEA);
const _kMerahCincin = Color(0xFFF7C9C5);
const _kMerahChipLatar = Color(0xFFFFF3F2);
const _kMerahChipTepi = Color(0xFFF5C6C2);

const _kWarnaBatasKembali = LbColors.sageDeep;
const _kWarnaTeksKembali = LbColors.forest;
const _kWarnaLatarKembali = Color(0xFFF6FAF0);

const _kRadiusKartu = 26.0;
const _kRadiusTombol = 14.0;
const _kTinggiTombol = 50.0;
const _kLebarMaksDialog = 350.0;

const _kDurasiMasuk = Duration(milliseconds: 280);
const _kDurasiDenyut = Duration(milliseconds: 1600);

TextStyle _gayaPoppins(
  double ukuran, {
  FontWeight berat = FontWeight.w400,
  Color warna = _kWarnaDeskripsi,
  double? tinggiBaris,
}) {
  return GoogleFonts.poppins(
    fontSize: ukuran,
    fontWeight: berat,
    color: warna,
    height: tinggiBaris,
  );
}

const _kPesanDefault =
    'Kategori ini berisi sisa olahan dapur. Tampilannya mungkin kurang nyaman dilihat.';

/// Dialog peringatan sebelum pelanggan membuka kategori dengan notifikasi sensitif.
class DialogPeringatanOlahan extends StatefulWidget {
  final String? namaKategori;
  final String? pesanPeringatan;

  const DialogPeringatanOlahan({
    super.key,
    this.namaKategori,
    this.pesanPeringatan,
  });

  static Future<bool> tampilkan(
    BuildContext context, {
    String? namaKategori,
    String? pesanPeringatan,
  }) async {
    final hasil = await showGeneralDialog<bool>(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'Peringatan ${namaKategori ?? 'Olahan Dapur'}',
      barrierColor: Colors.black.withValues(alpha: 0.46),
      transitionDuration: _kDurasiMasuk,
      pageBuilder: (ctx, _, _) => DialogPeringatanOlahan(
        namaKategori: namaKategori,
        pesanPeringatan: pesanPeringatan,
      ),
      transitionBuilder: (ctx, animasi, _, child) {
        final kurvaFade = CurvedAnimation(
          parent: animasi,
          curve: Curves.easeOut,
        );
        final kurvaSkala = CurvedAnimation(
          parent: animasi,
          curve: Curves.easeOutBack,
        );
        return BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: 5 * kurvaFade.value,
            sigmaY: 5 * kurvaFade.value,
          ),
          child: FadeTransition(
            opacity: kurvaFade,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.88, end: 1.0).animate(kurvaSkala),
              child: child,
            ),
          ),
        );
      },
    );
    return hasil == true;
  }

  @override
  State<DialogPeringatanOlahan> createState() => _DialogPeringatanOlahanState();
}

class _DialogPeringatanOlahanState extends State<DialogPeringatanOlahan>
    with SingleTickerProviderStateMixin {
  late final AnimationController _denyutController;
  late final Animation<double> _skalaIkon;
  late final Animation<double> _opasitasCincin;

  @override
  void initState() {
    super.initState();
    _denyutController = AnimationController(
      vsync: this,
      duration: _kDurasiDenyut,
    )..repeat(reverse: true);

    final kurva = CurvedAnimation(
      parent: _denyutController,
      curve: Curves.easeInOut,
    );
    _skalaIkon = Tween<double>(begin: 0.96, end: 1.05).animate(kurva);
    _opasitasCincin = Tween<double>(begin: 0.45, end: 0.95).animate(kurva);
  }

  @override
  void dispose() {
    _denyutController.dispose();
    super.dispose();
  }

  void _pilih(bool lanjut) {
    HapticFeedback.lightImpact();
    Navigator.of(context).pop(lanjut);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _kLebarMaksDialog),
            child: Material(
              color: Colors.transparent,
              child: Container(
                decoration: BoxDecoration(
                  color: _kWarnaKartu,
                  borderRadius: BorderRadius.circular(_kRadiusKartu),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.14),
                      blurRadius: 28,
                      offset: const Offset(0, 14),
                    ),
                    BoxShadow(
                      color: _kMerahUtama.withValues(alpha: 0.08),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 22),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Ikon bahaya berdenyut pelan + cincin tipis
                      AnimatedBuilder(
                        animation: _denyutController,
                        builder: (context, child) {
                          return Container(
                            width: 92,
                            height: 92,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: _kMerahCincin.withValues(
                                  alpha: _opasitasCincin.value,
                                ),
                                width: 1.8,
                              ),
                              color: _kMerahLembut.withValues(alpha: 0.45),
                            ),
                            child: Transform.scale(
                              scale: _skalaIkon.value,
                              child: child,
                            ),
                          );
                        },
                        child: Container(
                          width: 72,
                          height: 72,
                          decoration: const BoxDecoration(
                            color: _kMerahLembut,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.warning_amber_rounded,
                            size: 40,
                            color: _kMerahUtama,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Judul
                      Text(
                        widget.namaKategori != null &&
                                widget.namaKategori!.trim().isNotEmpty
                            ? 'Peringatan ${widget.namaKategori!.trim()}'
                            : 'Peringatan Olahan Dapur',
                        textAlign: TextAlign.center,
                        style: _gayaPoppins(
                          17.5,
                          berat: FontWeight.w700,
                          warna: _kWarnaJudul,
                          tinggiBaris: 1.25,
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Deskripsi singkat (pakai pesan dari API bila ada, fallback ke pesan default)
                      Builder(
                        builder: (_) {
                          final pesanKustom = widget.pesanPeringatan?.trim();
                          final adaKustom =
                              pesanKustom != null && pesanKustom.isNotEmpty;
                          return Text(
                            adaKustom ? pesanKustom : _kPesanDefault,
                            textAlign: TextAlign.center,
                            maxLines: adaKustom ? 5 : 2,
                            overflow: TextOverflow.ellipsis,
                            style: _gayaPoppins(
                              12.5,
                              berat: FontWeight.w400,
                              warna: _kWarnaDeskripsi,
                              tinggiBaris: 1.48,
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 16),

                      // 3 Chip kecil bergaya pill
                      const Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _ChipKategori(emoji: '🍲', label: 'Sisa Masakan'),
                          _ChipKategori(emoji: '🥬', label: 'Bahan Organik'),
                          _ChipKategori(emoji: '☕', label: 'Ampas Dapur'),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Catatan opsional
                      Text(
                        'Kamu tetap bisa kembali kapan saja.',
                        textAlign: TextAlign.center,
                        style: _gayaPoppins(
                          11.5,
                          berat: FontWeight.w400,
                          warna: _kWarnaCatatan,
                        ),
                      ),
                      const SizedBox(height: 22),

                      // Tombol aksi sejajar
                      Row(
                        children: [
                          Expanded(
                            child: _EfekTekanSkala(
                              child: SizedBox(
                                height: _kTinggiTombol,
                                child: OutlinedButton(
                                  onPressed: () => _pilih(false),
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor: _kWarnaLatarKembali,
                                    foregroundColor: _kWarnaTeksKembali,
                                    side: const BorderSide(
                                      color: _kWarnaBatasKembali,
                                      width: 1.35,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(
                                        _kRadiusTombol,
                                      ),
                                    ),
                                  ),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      'Kembali',
                                      style: _gayaPoppins(
                                        13.5,
                                        berat: FontWeight.w600,
                                        warna: _kWarnaTeksKembali,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _EfekTekanSkala(
                              child: SizedBox(
                                height: _kTinggiTombol,
                                child: ElevatedButton(
                                  onPressed: () => _pilih(true),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: _kMerahUtama,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    shadowColor: Colors.transparent,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(
                                        _kRadiusTombol,
                                      ),
                                    ),
                                  ),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      'Lanjut Lihat',
                                      style: _gayaPoppins(
                                        13.5,
                                        berat: FontWeight.w700,
                                        warna: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ChipKategori extends StatelessWidget {
  final String emoji;
  final String label;

  const _ChipKategori({
    required this.emoji,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: _kMerahChipLatar,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: _kMerahChipTepi, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 12.5)),
          const SizedBox(width: 5),
          Text(
            label,
            style: _gayaPoppins(
              11.5,
              berat: FontWeight.w600,
              warna: _kMerahTua,
            ),
          ),
        ],
      ),
    );
  }
}

/// Efek skala tekan ringan menggunakan Listener agar ripple Material tombol tetap berjalan.
class _EfekTekanSkala extends StatefulWidget {
  final Widget child;

  const _EfekTekanSkala({required this.child});

  @override
  State<_EfekTekanSkala> createState() => _EfekTekanSkalaState();
}

class _EfekTekanSkalaState extends State<_EfekTekanSkala> {
  bool _ditekan = false;

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => setState(() => _ditekan = true),
      onPointerUp: (_) => setState(() => _ditekan = false),
      onPointerCancel: (_) => setState(() => _ditekan = false),
      child: AnimatedScale(
        scale: _ditekan ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
