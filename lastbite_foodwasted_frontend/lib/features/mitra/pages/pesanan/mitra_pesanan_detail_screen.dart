import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lastbite_foodwasted_mobiledev/core/theme/app_colors.dart';
import 'package:lastbite_foodwasted_mobiledev/core/widgets/hitung_mundur_pesanan.dart';

import 'mitra_pesanan_api.dart';
import 'pesanan_ui.dart';
import 'widgets/order_status_tracker.dart';
import 'widgets/peta_lokasi_pembeli_card.dart';

/// Detail satu pesanan mitra. Selalu mengambil ulang data terbaru dari API setiap dibuka.
/// Pop dengan `true` kalau ada perubahan (daftar perlu di-refresh).
class MitraPesananDetailScreen extends StatefulWidget {
  final String phoneNumber;
  final Map<String, dynamic> data;

  /// Menjalankan aksi ke server ('terima' / 'siap' / 'tolak'). Mengembalikan true kalau berhasil.
  final Future<bool> Function(String kode, String aksi, {String? alasan}) onAksi;

  const MitraPesananDetailScreen({
    super.key,
    required this.phoneNumber,
    required this.data,
    required this.onAksi,
  });

  @override
  State<MitraPesananDetailScreen> createState() =>
      _MitraPesananDetailScreenState();
}

class _MitraPesananDetailScreenState extends State<MitraPesananDetailScreen> {
  late Map<String, dynamic> _p;
  bool _loadingDetail = false;
  bool _proses = false;
  bool _adaPerubahan = false;

  @override
  void initState() {
    super.initState();
    _p = Map<String, dynamic>.from(widget.data);
    _muatDetail();
  }

  @override
  void didUpdateWidget(covariant MitraPesananDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data['kode'] != widget.data['kode']) {
      _p = Map<String, dynamic>.from(widget.data);
      _muatDetail();
    }
  }

  String get _kode => (_p['kode'] ?? '').toString();
  String get _pembeli => (_p['pembeli_nama'] ?? 'Pembeli').toString();
  PesananFase get _fase => faseDari(_p);

  Future<void> _muatDetail({bool diam = false}) async {
    if (_kode.isEmpty) return;
    if (!diam && mounted) setState(() => _loadingDetail = true);
    try {
      final segar = await MitraPesananApi.detail(widget.phoneNumber, _kode);
      if (!mounted) return;
      if (segar.isNotEmpty) {
        setState(() {
          _p = segar;
          _loadingDetail = false;
        });
      } else {
        setState(() => _loadingDetail = false);
      }
    } catch (_) {
      if (mounted) setState(() => _loadingDetail = false);
    }
  }

  Future<void> _aksi(String aksi) async {
    String? alasan;
    if (aksi == 'tolak') {
      alasan = await dialogTolakPesanan(context, _kode);
      if (alasan == null) return;
    }
    setState(() => _proses = true);
    final ok = await widget.onAksi(_kode, aksi, alasan: alasan);
    if (!mounted) return;
    setState(() => _proses = false);
    await _muatDetail(diam: true);
    if (!mounted) return;
    if (ok) {
      _adaPerubahan = true;
      if (aksi == 'tolak' || _fase.isFinal) {
        Navigator.pop(context, true);
      }
    }
  }

  Future<void> _scan({bool manual = false}) async {
    final ok = await bukaScanAmbil(
      context,
      phone: widget.phoneNumber,
      kode: _kode,
      pembeli: _pembeli,
      manual: manual,
    );
    if (ok && mounted) Navigator.pop(context, true);
  }

  String _statusBayar() {
    switch ((_p['status_bayar'] ?? '').toString()) {
      case 'lunas':
        return 'Lunas';
      case 'menunggu':
        return 'Menunggu pembayaran';
      case 'gagal':
        return 'Gagal';
      case 'refund':
        return 'Dikembalikan';
      case 'belum':
        return 'Belum dibayar';
      default:
        return '-';
    }
  }

  String? _jamIso(dynamic raw) {
    if (raw == null) return null;
    final d = DateTime.tryParse(raw.toString())?.toLocal();
    if (d == null) return null;
    String dua(int n) => n.toString().padLeft(2, '0');
    return '${dua(d.hour)}.${dua(d.minute)} WIB';
  }

  @override
  Widget build(BuildContext context) {
    final fase = _fase;
    final catatan = (_p['catatan'] ?? '').toString().trim();
    final alasanBatal = (_p['alasan_batal'] ?? '').toString().trim();
    final batasAmbil = _jamIso(_p['batas_ambil']);
    final batasSiap = _jamIso(_p['batas_siap']);
    final hp = (_p['pembeli_hp'] ?? '').toString();

    final batasCountdownIso = switch (fase) {
      PesananFase.baru => _p['batas_respons']?.toString(),
      PesananFase.diproses => _p['batas_siap']?.toString(),
      PesananFase.siap => _p['batas_ambil']?.toString(),
      _ => null,
    };

    final labelCountdown = switch (fase) {
      PesananFase.baru => 'Batas konfirmasi pesanan: ',
      PesananFase.diproses => 'Batas waktu penyiapan: ',
      PesananFase.siap => 'Batas waktu pengambilan: ',
      _ => 'Sisa ',
    };

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, _adaPerubahan);
      },
      child: Scaffold(
        backgroundColor: AppColors.bg,
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          elevation: 0,
          foregroundColor: AppColors.textDark,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => Navigator.pop(context, _adaPerubahan),
          ),
          title: Text('Detail Pesanan', style: AppColors.heading(fontSize: 18)),
          actions: [
            IconButton(
              tooltip: 'Muat ulang',
              onPressed: () => _muatDetail(),
              icon: _loadingDetail
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: () => _muatDetail(),
          color: AppColors.primary,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              // ── Status + Hitung Mundur + Garis Proses ──
              _kartu(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      fase.label,
                      style: GoogleFonts.poppins(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: fase.warna,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      fase.petunjuk,
                      style: AppColors.body(
                        fontSize: 14,
                        color: AppColors.textSoft,
                        height: 1.4,
                      ),
                    ),
                    if (alasanBatal.isNotEmpty && fase.isFinal) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.merah.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'Alasan: $alasanBatal',
                          style: AppColors.body(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.merah,
                          ),
                        ),
                      ),
                    ],
                    if (batasCountdownIso != null &&
                        batasCountdownIso.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      HitungMundurPesanan(
                        batasIso: batasCountdownIso,
                        waktuServerIso: _p['waktu_server']?.toString(),
                        onHabis: () => _muatDetail(diam: true),
                        builder: (context, sisaTeks, hampirHabis, sudahHabis) {
                          final merah = hampirHabis || sudahHabis;
                          return Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: merah
                                  ? AppColors.merah.withValues(alpha: 0.12)
                                  : AppColors.hijauMuda.withValues(alpha: 0.55),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.timer_outlined,
                                  size: 18,
                                  color: merah
                                      ? AppColors.merah
                                      : AppColors.hijauTua,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    sudahHabis
                                        ? 'Batas waktu habis, memperbarui status...'
                                        : '$labelCountdown$sisaTeks',
                                    style: AppColors.body(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: merah
                                          ? AppColors.merah
                                          : AppColors.hijauTua,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                    if (!fase.isFinal) ...[
                      const SizedBox(height: 20),
                      OrderStatusTracker(fase: fase),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // ── Lokasi Pembeli saat Siap Diambil ──
              if (fase == PesananFase.siap) ...[
                PetaLokasiPembeliCard(
                  phoneNumber: widget.phoneNumber,
                  kodePesanan: _kode,
                ),
                const SizedBox(height: 12),
              ],

              // ── Pembeli ──
              _kartu(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _judul('Pembeli', Icons.person_rounded),
                    const SizedBox(height: 10),
                    Text(_pembeli, style: AppColors.heading(fontSize: 16)),
                    if (hp.isNotEmpty && hp != 'null') ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.phone_rounded,
                            size: 16,
                            color: AppColors.textSoft,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            hp,
                            style: AppColors.body(
                              fontSize: 14,
                              color: AppColors.textSoft,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // ── Rincian makanan ──
              _kartu(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _judul('Pesanan', Icons.restaurant_rounded),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            (_p['produk'] ?? 'Produk').toString(),
                            style: AppColors.heading(fontSize: 16),
                          ),
                        ),
                        Text(
                          'x${_p['qty'] ?? 1}',
                          style: AppColors.heading(
                            fontSize: 16,
                            color: AppColors.orange,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${rp(_p['harga_satuan'] ?? 0)} per paket kejutan',
                      style: AppColors.body(
                        fontSize: 13,
                        color: AppColors.textSoft,
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Divider(height: 1, color: Color(0xFFF0EDE6)),
                    ),
                    _baris('Biaya layanan', rp(_p['biaya_layanan'] ?? 0)),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Total', style: AppColors.heading(fontSize: 15)),
                        Text(
                          rp(_p['total'] ?? 0),
                          style: AppColors.heading(
                            fontSize: 18,
                            color: AppColors.orange,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // ── Info lain ──
              _kartu(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _judul('Informasi', Icons.info_outline_rounded),
                    const SizedBox(height: 10),
                    _baris('Kode pesanan', '#$_kode'),
                    const SizedBox(height: 8),
                    _baris(
                      'Waktu pesan',
                      '${_p['tanggal'] ?? '-'}, ${_p['jam'] ?? '-'}',
                    ),
                    const SizedBox(height: 8),
                    _baris(
                      'Pembayaran',
                      '${_p['metode'] ?? '-'} • ${_statusBayar()}',
                    ),
                    if (batasSiap != null) ...[
                      const SizedBox(height: 8),
                      _baris('Batas siap', batasSiap),
                    ] else if (_p['estimasi_waktu'] != null) ...[
                      const SizedBox(height: 8),
                      _baris('Estimasi siap', _p['estimasi_waktu'].toString()),
                    ],
                    if (batasAmbil != null) ...[
                      const SizedBox(height: 8),
                      _baris('Batas ambil', batasAmbil),
                    ],
                    if (catatan.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.orange.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Catatan pembeli',
                              style: AppColors.body(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textSoft,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(catatan, style: AppColors.body(fontSize: 14)),
                          ],
                        ),
                      ),
                    ],
                    if ((_p['alasan_batal'] ?? '').toString().trim().isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.merah.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Alasan pembatalan / penolakan',
                              style: AppColors.body(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: AppColors.merah,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${_p['alasan_batal']}',
                              style: AppColors.body(fontSize: 14),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: _bawah(fase),
      ),
    );
  }

  Widget? _bawah(PesananFase fase) {
    if (fase != PesananFase.baru &&
        fase != PesananFase.diproses &&
        fase != PesananFase.siap) {
      return null;
    }

    Widget isi;
    if (fase == PesananFase.baru) {
      isi = Row(
        children: [
          Expanded(
            flex: 2,
            child: SizedBox(
              height: 50,
              child: OutlinedButton(
                onPressed: _proses ? null : () => _aksi('tolak'),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: Colors.grey.shade300, width: 1.5),
                  backgroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'Tolak',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _proses ? null : () => _aksi('terima'),
                icon: _proses
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(
                        Icons.check_circle_outline_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                label: Text(
                  'Terima',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    } else if (fase == PesananFase.diproses) {
      isi = SizedBox(
        width: double.infinity,
        height: 50,
        child: ElevatedButton.icon(
          onPressed: _proses ? null : () => _aksi('siap'),
          icon: _proses
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : const Icon(
                  Icons.shopping_bag_rounded,
                  color: Colors.white,
                  size: 20,
                ),
          label: Text(
            'Tandai Siap',
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      );
    } else {
      isi = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: () => _scan(),
              icon: const Icon(
                Icons.qr_code_scanner_rounded,
                color: Colors.white,
                size: 22,
              ),
              label: Text(
                'Selesaikan (Scan QR)',
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: TextButton(
              onPressed: () => _scan(manual: true),
              style: TextButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'Atau masukkan kode manual',
                style: GoogleFonts.nunito(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSoft,
                ),
              ),
            ),
          ),
        ],
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(top: false, child: isi),
    );
  }

  Widget _kartu({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _judul(String teks, IconData ikon) {
    return Row(
      children: [
        Icon(ikon, size: 18, color: AppColors.hijauTua),
        const SizedBox(width: 8),
        Text(
          teks.toUpperCase(),
          style: AppColors.body(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
            color: AppColors.textSoft,
          ),
        ),
      ],
    );
  }

  Widget _baris(String label, String nilai) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppColors.body(fontSize: 14, color: AppColors.textSoft),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            nilai,
            textAlign: TextAlign.right,
            style: AppColors.body(fontSize: 14, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}
