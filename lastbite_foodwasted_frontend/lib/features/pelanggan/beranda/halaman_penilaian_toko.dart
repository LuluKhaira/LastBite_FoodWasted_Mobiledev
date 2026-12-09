import 'package:flutter/material.dart';
import '../../../core/tema/tema_lb.dart';
import 'api_service.dart';
import 'widgets/kartu_ulasan_toko.dart';

/// Halaman Penilaian Toko dengan ringkasan rating dan filter bintang.
class HalamanPenilaianToko extends StatefulWidget {
  final int idMitra;
  final String namaToko;

  const HalamanPenilaianToko({
    super.key,
    required this.idMitra,
    required this.namaToko,
  });

  @override
  State<HalamanPenilaianToko> createState() => _HalamanPenilaianTokoState();
}

class _HalamanPenilaianTokoState extends State<HalamanPenilaianToko> {
  int? _bintang; // null = Semua
  bool _memuat = true;
  bool _memuatLagi = false;
  String? _error;

  Map<String, dynamic> _ringkasan = const {};
  List<Map<String, dynamic>> _ulasan = [];
  int _halaman = 1;
  int _halamanTerakhir = 1;

  @override
  void initState() {
    super.initState();
    _muatUlasan();
  }

  Future<void> _muatUlasan({bool reset = true}) async {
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
      final res = await ApiService.getUlasanToko(
        widget.idMitra,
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
      backgroundColor: LbColors.offWhite,
      appBar: AppBar(
        backgroundColor: LbColors.offWhite,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: LbColors.forest),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Penilaian Toko',
          style: LbText.heading(16, weight: FontWeight.w700),
        ),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_memuat && _ringkasan.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: LbColors.sageDeep),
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
                  size: 44, color: LbColors.textGrey),
              const SizedBox(height: 10),
              Text(_error!,
                  textAlign: TextAlign.center, style: LbText.body(13.5)),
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
      color: LbColors.sageDeep,
      onRefresh: () => _muatUlasan(reset: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          _kartuRingkasan(rataRata, jumlah),
          const SizedBox(height: 14),
          _chipFilter(jumlah, perBintang),
          const SizedBox(height: 14),
          if (_memuat)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: CircularProgressIndicator(color: LbColors.sageDeep),
              ),
            )
          else if (_ulasan.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: LbColors.border),
              ),
              child: Column(
                children: [
                  const Icon(Icons.rate_review_outlined,
                      size: 38, color: LbColors.textGrey),
                  const SizedBox(height: 8),
                  Text(
                    _bintang == null
                        ? 'Belum ada penilaian untuk toko ini'
                        : 'Belum ada penilaian $_bintang Bintang',
                    textAlign: TextAlign.center,
                    style: LbText.body(13.5),
                  ),
                ],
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
                  onPressed: _memuatLagi ? null : () => _muatUlasan(reset: false),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: LbColors.forest,
                    side: const BorderSide(color: LbColors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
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

  Widget _kartuRingkasan(double rataRata, int jumlah) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: LbColors.border),
      ),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    rataRata.toStringAsFixed(1),
                    style: LbText.heading(30, weight: FontWeight.w700),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5, left: 4),
                    child: Text('/ 5', style: LbText.body(13.5)),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: List.generate(5, (i) {
                  final full = rataRata >= i + 1;
                  final half = !full && rataRata >= i + 0.5;
                  return Icon(
                    full
                        ? Icons.star_rounded
                        : (half
                            ? Icons.star_half_rounded
                            : Icons.star_outline_rounded),
                    size: 18,
                    color: const Color(0xFFF5A623),
                  );
                }),
              ),
            ],
          ),
          const SizedBox(width: 16),
          Container(width: 1, height: 42, color: LbColors.border),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.namaToko,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LbText.heading(14, weight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  '$jumlah Penilaian',
                  style: LbText.body(13, weight: FontWeight.w600),
                ),
              ],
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
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: opsi.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final item = opsi[i];
          final aktif = _bintang == item.bintang;
          return GestureDetector(
            onTap: () => _pilihFilter(item.bintang),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: aktif ? LbColors.sageLight : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: aktif ? LbColors.sageDeep : LbColors.border,
                ),
              ),
              child: Text(
                item.label,
                style: LbText.heading(
                  12.5,
                  weight: aktif ? FontWeight.w700 : FontWeight.w500,
                  color: aktif ? LbColors.sageDeep : LbColors.textGrey,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
