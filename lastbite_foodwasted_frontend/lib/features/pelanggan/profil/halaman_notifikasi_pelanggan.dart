import 'package:flutter/material.dart';
import 'package:lastbite_foodwasted_mobiledev/features/mitra/pages/profil/widgets/daftar_notifikasi_card.dart';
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
  List<Map<String, dynamic>> _daftar = const [];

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
      final res = await ApiService.getNotifikasiPelangganDetail();
      if (!mounted) return;
      setState(() {
        _daftar = List<Map<String, dynamic>>.from(res['data'] ?? const []);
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

  Future<void> _tandaiSemuaDibaca() async {
    setState(() {
      _daftar = _daftar
          .map((e) => {...e, 'sudah_dibaca': true})
          .toList(growable: false);
    });
    await ApiService.tandaiNotifikasiDibaca();
  }

  Future<void> _bukaDetailItem(Map<String, dynamic> item) async {
    final id = (item['id'] as num?)?.toInt();
    if (id != null && item['sudah_dibaca'] != true) {
      setState(() {
        _daftar = _daftar
            .map((e) => e['id'] == id ? {...e, 'sudah_dibaca': true} : e)
            .toList(growable: false);
      });
      await ApiService.tandaiSatuNotifikasiDibaca(id);
    }

    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text((item['judul'] ?? 'Notifikasi').toString()),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text((item['pesan'] ?? '').toString()),
            if ((item['tanggal'] ?? '').toString().isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                '${item['tanggal']} · ${item['jam'] ?? ''}',
                style: LbText.body(11.5),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Future<void> _hapusItem(Map<String, dynamic> item) async {
    final id = (item['id'] as num?)?.toInt();
    if (id == null) return;

    final cadangan = List<Map<String, dynamic>>.from(_daftar);
    setState(() {
      _daftar = _daftar.where((e) => e['id'] != id).toList(growable: false);
    });

    try {
      await ApiService.hapusNotifikasiPelanggan(id);
    } catch (_) {
      if (!mounted) return;
      setState(() => _daftar = cadangan);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal menghapus notifikasi.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final adaBelumDibaca = _daftar.any((e) => e['sudah_dibaca'] != true);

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
          'Notifikasi',
          style: LbText.heading(16, weight: FontWeight.w700),
        ),
        actions: [
          if (adaBelumDibaca)
            TextButton(
              onPressed: _tandaiSemuaDibaca,
              child: Text(
                'Tandai semua dibaca',
                style: LbText.body(
                  12,
                  weight: FontWeight.w700,
                  color: LbColors.sageDeep,
                ),
              ),
            ),
        ],
      ),
      body: DaftarNotifikasiPanel(
        memuat: _memuat,
        error: _error,
        daftar: _daftar,
        onRefresh: _muat,
        onTapItem: _bukaDetailItem,
        onDismissItem: _hapusItem,
      ),
    );
  }
}
