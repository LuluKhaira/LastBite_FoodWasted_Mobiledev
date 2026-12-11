import 'package:flutter/material.dart';
import 'package:lastbite_foodwasted_mobiledev/core/theme/app_colors.dart';
import 'package:lastbite_foodwasted_mobiledev/core/widgets/shimmer_loading/app_shimmer_loading.dart';

/// Komponen daftar notifikasi modern & bersih (dipakai bersama oleh Mitra dan Pelanggan).
/// - Dikelompokkan per waktu: Hari ini, Kemarin, Sebelumnya
/// - Highlight belum dibaca (latar hijau muda + titik hijau kanan)
/// - Warna aksen oranye/merah lembut untuk peringatan
/// - Geser untuk menghapus (swipe to dismiss) + tap untuk membaca detail
class DaftarNotifikasiPanel extends StatelessWidget {
  final bool memuat;
  final String? error;
  final List<Map<String, dynamic>> daftar;
  final VoidCallback onRefresh;
  final ValueChanged<Map<String, dynamic>> onTapItem;
  final ValueChanged<Map<String, dynamic>> onDismissItem;

  const DaftarNotifikasiPanel({
    super.key,
    required this.memuat,
    required this.error,
    required this.daftar,
    required this.onRefresh,
    required this.onTapItem,
    required this.onDismissItem,
  });

  static const _urutanGrup = ['Hari ini', 'Kemarin', 'Sebelumnya'];

  @override
  Widget build(BuildContext context) {
    if (memuat) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: ListShimmerLoading(count: 5),
      );
    }

    if (error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded,
                  size: 46, color: AppColors.textSoft),
              const SizedBox(height: 10),
              Text(
                error!,
                textAlign: TextAlign.center,
                style: AppColors.body(fontSize: 13, color: AppColors.textSoft),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: onRefresh,
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (daftar.isEmpty) {
      return RefreshIndicator(
        color: AppColors.zaitun,
        onRefresh: () async => onRefresh(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 120),
            Center(
              child: Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(
                  color: AppColors.hijauMuda,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.notifications_none_rounded,
                  size: 36,
                  color: AppColors.zaitun,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Belum ada notifikasi',
              textAlign: TextAlign.center,
              style: AppColors.heading(fontSize: 15.5),
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Text(
                'Pemberitahuan pesanan dan peringatan akun akan muncul di sini.',
                textAlign: TextAlign.center,
                style: AppColors.body(fontSize: 12.5, color: AppColors.textSoft),
              ),
            ),
          ],
        ),
      );
    }

    // Kelompokkan notifikasi sesuai label waktu dari server
    final grupMap = <String, List<Map<String, dynamic>>>{
      for (final g in _urutanGrup) g: [],
    };
    for (final n in daftar) {
      final key = (n['grup_waktu'] ?? 'Sebelumnya').toString();
      (grupMap[key] ??= []).add(n);
    }

    final elemen = <Widget>[];
    var animIdx = 0;
    for (final grup in _urutanGrup) {
      final list = grupMap[grup] ?? const [];
      if (list.isEmpty) continue;

      elemen.add(
        Padding(
          padding: EdgeInsets.only(top: elemen.isEmpty ? 4 : 16, bottom: 8),
          child: Text(
            grup,
            style: AppColors.heading(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.textSoft,
            ),
          ),
        ),
      );

      for (final item in list) {
        final delayMs = (animIdx * 35).clamp(0, 220);
        animIdx++;
        elemen.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _AnimatedKartuNotifikasi(
              delayMs: delayMs,
              child: _KartuNotifikasiSwipe(
                item: item,
                onTap: () => onTapItem(item),
                onDismiss: () => onDismissItem(item),
              ),
            ),
          ),
        );
      }
    }

    return RefreshIndicator(
      color: AppColors.zaitun,
      onRefresh: () async => onRefresh(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
        children: elemen,
      ),
    );
  }
}

class _AnimatedKartuNotifikasi extends StatelessWidget {
  final int delayMs;
  final Widget child;

  const _AnimatedKartuNotifikasi({
    required this.delayMs,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 240 + delayMs),
      curve: Curves.easeOutCubic,
      builder: (_, v, c) => Opacity(
        opacity: v,
        child: Transform.translate(
          offset: Offset(0, (1 - v) * 10),
          child: c,
        ),
      ),
      child: child,
    );
  }
}

class _KartuNotifikasiSwipe extends StatelessWidget {
  final Map<String, dynamic> item;
  final VoidCallback onTap;
  final VoidCallback onDismiss;

  const _KartuNotifikasiSwipe({
    required this.item,
    required this.onTap,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final id = item['id'];
    final sudahDibaca = item['sudah_dibaca'] == true;
    final kategori = (item['kategori_ikon'] ??
            (item['is_peringatan'] == true ? 'peringatan' : 'info'))
        .toString();
    final menambahPelanggaran = item['menambah_pelanggaran'] == true;
    final waktuRelatif =
        (item['waktu_relatif'] ?? item['tanggal'] ?? '').toString();

    final bool isPeringatan = kategori == 'peringatan';
    final bool isPesanan = kategori == 'pesanan';

    final Color warnaIkonBg = isPeringatan
        ? (menambahPelanggaran
            ? const Color(0xFFFDECEA)
            : const Color(0xFFFFF3E0))
        : (isPesanan ? AppColors.hijauMuda : const Color(0xFFEAF3FF));

    final Color warnaIkon = isPeringatan
        ? (menambahPelanggaran ? AppColors.merah : const Color(0xFFE65100))
        : (isPesanan ? AppColors.zaitun : const Color(0xFF1565C0));

    final IconData ikon = isPeringatan
        ? Icons.warning_amber_rounded
        : (isPesanan
            ? Icons.shopping_bag_outlined
            : Icons.notifications_none_rounded);

    final Color latarKartu = isPeringatan && !sudahDibaca
        ? const Color(0xFFFFF8F2)
        : (!sudahDibaca ? const Color(0xFFF1F8E9) : Colors.white);

    final Color warnaBorder = isPeringatan
        ? (menambahPelanggaran
            ? AppColors.merah.withValues(alpha: 0.3)
            : AppColors.orange.withValues(alpha: 0.45))
        : (!sudahDibaca
            ? AppColors.primary.withValues(alpha: 0.4)
            : AppColors.textSoft.withValues(alpha: 0.14));

    return Dismissible(
      key: ValueKey('notif_${id ?? item.hashCode}'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDismiss(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: AppColors.merah,
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: latarKartu,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: warnaBorder),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: warnaIkonBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(ikon, size: 21, color: warnaIkon),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            (item['judul'] ?? 'Notifikasi').toString(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppColors.heading(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: isPeringatan && menambahPelanggaran
                                  ? AppColors.merah
                                  : AppColors.textDark,
                            ),
                          ),
                        ),
                        if (!sudahDibaca) ...[
                          const SizedBox(width: 8),
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: AppColors.zaitun,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      (item['pesan'] ?? '').toString(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppColors.body(
                        fontSize: 12.5,
                        color: AppColors.textDark.withValues(alpha: 0.85),
                        height: 1.4,
                      ),
                    ),
                    if (waktuRelatif.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        waktuRelatif,
                        style: AppColors.body(
                          fontSize: 11,
                          color: AppColors.textSoft,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
