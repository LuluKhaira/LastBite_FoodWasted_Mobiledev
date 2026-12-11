import 'package:flutter/material.dart';
import 'package:lastbite_foodwasted_mobiledev/core/theme/app_colors.dart';
import 'package:lastbite_foodwasted_mobiledev/core/widgets/shimmer_loading/app_shimmer_loading.dart';
import 'package:lastbite_foodwasted_mobiledev/features/pelanggan/beranda/widgets/kartu_ulasan_toko.dart';
import 'package:lastbite_foodwasted_mobiledev/services/api_service.dart';
import 'widgets/profil_ui.dart';

/// Halaman Ulasan Mitra (mengambil data asli dari backend GET /api/toko/{idMitra}/ulasan).
class UlasanScreen extends StatefulWidget {
  final int? idMitra;
  final String namaToko;

  const UlasanScreen({
    super.key,
    required this.idMitra,
    required this.namaToko,
  });

  @override
  State<UlasanScreen> createState() => _UlasanScreenState();
}

class _UlasanScreenState extends State<UlasanScreen> {
  int? _bintang; // null = Semua
  bool _memuat = true;
  bool _memuatLagi = false;
  String? _error;

  Map<String, dynamic> _ringkasan = const {};
  List<Map<String, dynamic>> _ulasan = const [];
  int _halaman = 1;
  int _halamanTerakhir = 1;

  @override
  void initState() {
    super.initState();
    _muatUlasan();
  }

  Future<void> _muatUlasan({bool reset = true}) async {
    final idMitra = widget.idMitra;
    if (idMitra == null || idMitra <= 0) {
      setState(() {
        _memuat = false;
        _error = 'Identitas toko tidak tersedia.';
      });
      return;
    }

    if (reset) {
      setState(() {
        _memuat = true;
        _error = null;
        _halaman = 1;
      });
    } else {
      setState(() => _memuatLagi = true);
    }

    try {
      final page = reset ? 1 : _halaman + 1;
      final res = await ApiService.getUlasanTokoMitra(
        idMitra,
        bintang: _bintang,
        page: page,
        perPage: 10,
      );
      if (!mounted) return;

      final baru = List<Map<String, dynamic>>.from(res['data'] ?? const []);
      final meta = Map<String, dynamic>.from(res['meta'] ?? const {});
      final ringkasan =
          Map<String, dynamic>.from(res['ringkasan'] ?? const {});

      setState(() {
        _ringkasan = ringkasan;
        _ulasan = reset ? baru : [..._ulasan, ...baru];
        _halaman = (meta['current_page'] as num?)?.toInt() ?? page;
        _halamanTerakhir = (meta['last_page'] as num?)?.toInt() ?? 1;
        _memuat = false;
        _memuatLagi = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _memuat = false;
        _memuatLagi = false;
      });
    }
  }

  void _pilihFilter(int? bintang) {
    if (_bintang == bintang) return;
    setState(() => _bintang = bintang);
    _muatUlasan(reset: true);
  }

  @override
  Widget build(BuildContext context) {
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
        title: Text('Ulasan', style: AppColors.heading(fontSize: 17)),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_memuat && _ringkasan.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: ListShimmerLoading(count: 4),
      );
    }

    if (_error != null && _ringkasan.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.reviews_outlined,
                  size: 46, color: AppColors.textSoft),
              const SizedBox(height: 10),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: AppColors.body(fontSize: 13, color: ProfilUI.textSoft),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => _muatUlasan(reset: true),
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }

    final rataRata = (_ringkasan['rata_rata'] as num?)?.toDouble() ?? 0.0;
    final jumlah = (_ringkasan['jumlah'] as num?)?.toInt() ?? 0;
    final perBintang =
        Map<String, dynamic>.from(_ringkasan['per_bintang'] ?? const {});

    return RefreshIndicator(
      color: AppColors.zaitun,
      onRefresh: () => _muatUlasan(reset: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          _ringkasanKartu(rataRata, jumlah, perBintang),
          const SizedBox(height: 14),
          _chipFilter(jumlah, perBintang),
          const SizedBox(height: 14),
          if (_memuat)
            const ListShimmerLoading(count: 3)
          else if (_ulasan.isEmpty)
            ProfilCard(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Center(
                  child: Column(
                    children: [
                      const Icon(Icons.rate_review_outlined,
                          size: 40, color: AppColors.textSoft),
                      const SizedBox(height: 8),
                      Text(
                        _bintang == null
                            ? 'Belum ada ulasan dari pembeli'
                            : 'Belum ada ulasan $_bintang Bintang',
                        textAlign: TextAlign.center,
                        style: AppColors.body(
                          fontSize: 13.5,
                          color: ProfilUI.textSoft,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else ...[
            for (var i = 0; i < _ulasan.length; i++) ...[
              KartuUlasanToko(ulasan: _ulasan[i]),
              if (i < _ulasan.length - 1) const SizedBox(height: 12),
            ],
            if (_halaman < _halamanTerakhir) ...[
              const SizedBox(height: 16),
              Center(
                child: OutlinedButton(
                  onPressed:
                      _memuatLagi ? null : () => _muatUlasan(reset: false),
                  child: _memuatLagi
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Muat lebih banyak'),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _bintangBaris(double nilai, {double size = 16}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final full = nilai >= i + 1;
        final half = !full && nilai >= i + 0.5;
        return Icon(
          full
              ? Icons.star_rounded
              : (half ? Icons.star_half_rounded : Icons.star_outline_rounded),
          size: size,
          color: AppColors.orange,
        );
      }),
    );
  }

  Widget _ringkasanKartu(
    double rataRata,
    int jumlah,
    Map<String, dynamic> perBintang,
  ) {
    final totalDenominator = jumlah > 0 ? jumlah : 1;

    return ProfilCard(
      child: Row(
        children: [
          Column(
            children: [
              Text(
                rataRata.toStringAsFixed(1),
                style:
                    AppColors.heading(fontSize: 36, fontWeight: FontWeight.w800),
              ),
              _bintangBaris(rataRata),
              const SizedBox(height: 6),
              Text(
                jumlah > 0 ? '$jumlah Ulasan' : 'Belum ada ulasan',
                style: AppColors.body(fontSize: 11.5, color: ProfilUI.textSoft),
              ),
            ],
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              children: List.generate(5, (i) {
                final b = 5 - i;
                final count = (perBintang['$b'] as num?)?.toInt() ?? 0;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2.5),
                  child: Row(
                    children: [
                      Text(
                        '$b',
                        style: AppColors.body(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 3),
                      const Icon(Icons.star_rounded,
                          size: 12, color: AppColors.orange),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: jumlah == 0 ? 0 : count / totalDenominator,
                            minHeight: 6,
                            backgroundColor: AppColors.hijauMuda,
                            valueColor:
                                const AlwaysStoppedAnimation(AppColors.primary),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 24,
                        child: Text(
                          '$count',
                          textAlign: TextAlign.right,
                          style: AppColors.body(
                            fontSize: 11,
                            color: ProfilUI.textSoft,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chipFilter(int jumlahSemua, Map<String, dynamic> perBintang) {
    final opsi = <({int? bintang, String label})>[
      (bintang: null, label: 'Semua ($jumlahSemua)'),
      for (var b = 5; b >= 1; b--)
        (
          bintang: b,
          label: '$b Bintang (${(perBintang['$b'] as num?)?.toInt() ?? 0})',
        ),
    ];

    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: opsi.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final item = opsi[i];
          return ProfilChip(
            label: item.label,
            active: _bintang == item.bintang,
            onTap: () => _pilihFilter(item.bintang),
          );
        },
      ),
    );
  }
}
