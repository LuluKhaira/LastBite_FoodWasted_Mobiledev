import 'package:flutter/material.dart';
import '../../../core/tema/tema_lb.dart';
import '../beranda/api_service.dart';

/// Halaman daftar notifikasi & peringatan akun pelanggan.
class HalamanNotifikasiPelanggan extends StatefulWidget {
  const HalamanNotifikasiPelanggan({super.key});

  @override
  State<HalamanNotifikasiPelanggan> createState() =>
      _HalamanNotifikasiPelangganState();
}

class _HalamanNotifikasiPelangganState
    extends State<HalamanNotifikasiPelanggan> {
  bool _memuat = true;
  String? _error;
  List<Map<String, dynamic>> _daftar = [];

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() {
      _memuat = true;
      _error = null;
    });

    try {
      final data = await ApiService.getNotifikasiPelanggan();
      await ApiService.tandaiNotifikasiDibaca();
      if (!mounted) return;
      setState(() {
        _daftar = data;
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
          'Notifikasi & Peringatan',
          style: LbText.heading(16, weight: FontWeight.w700),
        ),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_memuat) {
      return const Center(
        child: CircularProgressIndicator(color: LbColors.sageDeep),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded,
                  size: 44, color: LbColors.textGrey),
              const SizedBox(height: 10),
              Text(_error!, textAlign: TextAlign.center, style: LbText.body(13)),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _muat,
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (_daftar.isEmpty) {
      return RefreshIndicator(
        color: LbColors.sageDeep,
        onRefresh: _muat,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 120),
            const Icon(Icons.notifications_none_rounded,
                size: 52, color: LbColors.textGrey),
            const SizedBox(height: 10),
            Text(
              'Belum ada notifikasi',
              textAlign: TextAlign.center,
              style: LbText.heading(15, weight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(
              'Info pesanan dan peringatan akun akan tampil di sini.',
              textAlign: TextAlign.center,
              style: LbText.body(13),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: LbColors.sageDeep,
      onRefresh: _muat,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: _daftar.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          final item = _daftar[i];
          final isPeringatan = item['is_peringatan'] == true;
          final tanggal = (item['tanggal'] ?? '').toString();
          final jam = (item['jam'] ?? '').toString();
          final waktu = [tanggal, jam].where((e) => e.isNotEmpty).join(' · ');

          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isPeringatan
                    ? const Color(0xFFF3C2B8)
                    : LbColors.border,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: isPeringatan
                        ? const Color(0xFFFDECEA)
                        : LbColors.sageLight,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isPeringatan
                        ? Icons.warning_amber_rounded
                        : Icons.notifications_outlined,
                    size: 21,
                    color: isPeringatan
                        ? const Color(0xFFC62828)
                        : LbColors.sageDeep,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (item['judul'] ?? 'Notifikasi').toString(),
                        style: LbText.heading(14, weight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        (item['pesan'] ?? '').toString(),
                        style: LbText.body(
                          13,
                          color: LbColors.forest,
                          height: 1.4,
                        ),
                      ),
                      if (waktu.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(waktu, style: LbText.body(11.5)),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
