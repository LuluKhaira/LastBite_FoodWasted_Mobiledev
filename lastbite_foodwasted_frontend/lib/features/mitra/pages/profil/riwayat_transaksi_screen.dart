import 'package:flutter/material.dart';
import 'package:lastbite_foodwasted_mobiledev/core/theme/app_colors.dart';
import 'package:lastbite_foodwasted_mobiledev/core/widgets/shimmer_loading/app_shimmer_loading.dart';
import 'package:lastbite_foodwasted_mobiledev/services/api_service.dart';
import 'widgets/profil_ui.dart';

class _Trx {
  final String kode;
  final String produk;
  final String pembeli;
  final int qty;
  final int total;
  final String tanggal;
  final String status;
  final bool selesai;
  final bool dibatalkan;

  const _Trx({
    required this.kode,
    required this.produk,
    required this.pembeli,
    required this.qty,
    required this.total,
    required this.tanggal,
    required this.status,
    required this.selesai,
    required this.dibatalkan,
  });

  factory _Trx.fromJson(Map<String, dynamic> j) => _Trx(
        kode: '${j['kode'] ?? '-'}',
        produk: '${j['produk'] ?? 'Paket Surplus'}',
        pembeli: '${j['pembeli'] ?? 'Pembeli'}',
        qty: (j['qty'] as num?)?.toInt() ?? 1,
        total: (j['total'] as num?)?.toInt() ?? 0,
        tanggal: '${j['tanggal'] ?? '-'}',
        status: '${j['status'] ?? 'menunggu'}',
        selesai: j['selesai'] == true,
        dibatalkan: j['dibatalkan'] == true,
      );
}

class RiwayatTransaksiScreen extends StatefulWidget {
  final String phoneNumber;

  const RiwayatTransaksiScreen({super.key, required this.phoneNumber});

  @override
  State<RiwayatTransaksiScreen> createState() => _RiwayatTransaksiScreenState();
}

class _RiwayatTransaksiScreenState extends State<RiwayatTransaksiScreen> {
  String _filter = 'Semua';
  static const _filters = ['Semua', 'Selesai', 'Berlangsung', 'Dibatalkan'];

  bool _memuat = true;
  String? _error;
  int _pendapatanBulanIni = 0;
  int _jumlahSelesai = 0;
  List<_Trx> _semuaTrx = const [];

  @override
  void initState() {
    super.initState();
    _muatTransaksi();
  }

  Future<void> _muatTransaksi() async {
    setState(() {
      _memuat = true;
      _error = null;
    });

    try {
      final res = await ApiService.getRiwayatTransaksiMitra(widget.phoneNumber);
      if (!mounted) return;

      final rawList = (res['data'] as List?) ?? const [];
      setState(() {
        _pendapatanBulanIni =
            (res['pendapatan_bulan_ini'] as num?)?.toInt() ?? 0;
        _jumlahSelesai = (res['jumlah_selesai'] as num?)?.toInt() ?? 0;
        _semuaTrx = rawList
            .map((e) => _Trx.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        _memuat = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _memuat = false;
      });
    }
  }

  List<_Trx> get _tampil {
    switch (_filter) {
      case 'Selesai':
        return _semuaTrx.where((t) => t.selesai).toList();
      case 'Berlangsung':
        return _semuaTrx.where((t) => !t.selesai && !t.dibatalkan).toList();
      case 'Dibatalkan':
        return _semuaTrx.where((t) => t.dibatalkan).toList();
      default:
        return _semuaTrx;
    }
  }

  @override
  Widget build(BuildContext context) {
    final daftar = _tampil;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textDark),
          onPressed: () => Navigator.pop(context),
        ),
        title:
            Text('Riwayat Transaksi', style: AppColors.heading(fontSize: 17)),
      ),
      body: RefreshIndicator(
        color: AppColors.zaitun,
        onRefresh: _muatTransaksi,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pendapatan bulan ini',
                          style: AppColors.body(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          profilRp(_pendapatanBulanIni),
                          style: AppColors.heading(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      children: [
                        Text(
                          '$_jumlahSelesai',
                          style: AppColors.heading(fontSize: 18),
                        ),
                        Text(
                          'Selesai',
                          style: AppColors.body(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _filters.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) => ProfilChip(
                  label: _filters[i],
                  active: _filter == _filters[i],
                  onTap: () => setState(() => _filter = _filters[i]),
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (_memuat)
              const ListShimmerLoading(count: 4)
            else if (_error != null)
              ProfilCard(
                child: Column(
                  children: [
                    const Icon(Icons.cloud_off_rounded,
                        size: 38, color: AppColors.textSoft),
                    const SizedBox(height: 8),
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: AppColors.body(color: ProfilUI.textSoft),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: _muatTransaksi,
                      child: const Text('Coba lagi'),
                    ),
                  ],
                ),
              )
            else if (daftar.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: Text(
                    'Belum ada transaksi',
                    style: AppColors.body(color: ProfilUI.textSoft),
                  ),
                ),
              )
            else
              ...daftar.map(_kartu),
          ],
        ),
      ),
    );
  }

  Widget _kartu(_Trx t) {
    final labelStatus = t.selesai
        ? 'Selesai'
        : (t.dibatalkan
            ? 'Dibatalkan'
            : (t.status == 'siap' ? 'Siap Diambil' : 'Menunggu'));
    final bgStatus = t.selesai
        ? AppColors.primary.withValues(alpha: 0.25)
        : (t.dibatalkan
            ? AppColors.merahMuda
            : AppColors.orange.withValues(alpha: 0.18));
    final fgStatus = t.dibatalkan ? AppColors.merah : AppColors.textDark;

    return ProfilCard(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '#${t.kode}',
                style: AppColors.body(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: ProfilUI.textSoft,
                ),
              ),
              ProfilPill(
                text: labelStatus,
                background: bgStatus,
                foreground: fgStatus,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.hijauMuda,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.takeout_dining_rounded,
                  size: 24,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.produk, style: AppColors.heading(fontSize: 14)),
                    const SizedBox(height: 2),
                    Text(
                      '${t.qty} porsi • ${t.pembeli}',
                      style: AppColors.body(
                        fontSize: 12,
                        color: ProfilUI.textSoft,
                      ),
                    ),
                    Text(
                      t.tanggal,
                      style: AppColors.body(
                        fontSize: 11.5,
                        color: ProfilUI.textSoft,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                profilRp(t.total),
                style: AppColors.heading(
                  fontSize: 14,
                  color: t.dibatalkan ? ProfilUI.textSoft : AppColors.textDark,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
