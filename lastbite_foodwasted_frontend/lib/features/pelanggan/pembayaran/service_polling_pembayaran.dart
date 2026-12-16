import 'dart:async';
import 'package:flutter/widgets.dart';
import '../beranda/api_service.dart';

/// Service polling status pembayaran ke backend tiap 3 detik & saat tab aplikasi kembali aktif.
class ServicePollingPembayaran with WidgetsBindingObserver {
  final String kode;
  final Future<Map<String, dynamic>> Function(String kode)? cekStatusFn;
  final void Function(String statusBayar, Map<String, dynamic> data)
      onStatusSelesai;

  static final Set<String> _kodeSudahTampilSukses = <String>{};

  Timer? _timer;
  bool _aktif = false;
  bool _sedangCek = false;
  bool _sudahResolusi = false;
  DateTime? _terakhirCek;

  ServicePollingPembayaran({
    required this.kode,
    required this.onStatusSelesai,
    this.cekStatusFn,
  });

  /// Menandai bahwa layar sukses untuk pesanan ini sudah pernah tampil di sesi aplikasi.
  static bool sudahTampilSukses(String kode) =>
      _kodeSudahTampilSukses.contains(kode);

  /// Mengunci kode pesanan setelah layar sukses ditampilkan sekali.
  static void tandaiSuksesDitampilkan(String kode) {
    if (kode.isNotEmpty) _kodeSudahTampilSukses.add(kode);
  }

  /// Memulai polling berkala tiap 3 detik dan mendengarkan perubahan fokus/lifecycle tab.
  void mulai() {
    if (_aktif || _sudahResolusi) return;
    _aktif = true;
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => cekSekarang(),
    );
  }

  /// Menghentikan polling dan melepas observer lifecycle agar tidak bocor.
  void hentikan() {
    _aktif = false;
    _timer?.cancel();
    _timer = null;
    WidgetsBinding.instance.removeObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      cekSekarang(paksa: true);
    }
  }

  /// Mengecek status pesanan ke server sekali (aman terhadap pemanggilan bersamaan).
  Future<void> cekSekarang({
    bool paksa = false,
    bool saatWaktuHabis = false,
  }) async {
    if (!_aktif || _sudahResolusi || _sedangCek) return;

    final sekarang = DateTime.now();
    if (!paksa &&
        !saatWaktuHabis &&
        _terakhirCek != null &&
        sekarang.difference(_terakhirCek!).inMilliseconds < 600) {
      return;
    }

    _sedangCek = true;
    _terakhirCek = sekarang;
    try {
      final res = cekStatusFn != null
          ? await cekStatusFn!(kode)
          : await ApiService.cekBayarDetail(kode);
      if (!_aktif || _sudahResolusi) return;

      final statusBayar =
          (res['status_bayar'] ?? '').toString().trim().toLowerCase();
      final rawData = res['data'];
      final data = rawData is Map
          ? Map<String, dynamic>.from(rawData)
          : <String, dynamic>{'kode': kode};

      if (statusBayar == 'lunas') {
        _sudahResolusi = true;
        hentikan();
        onStatusSelesai('lunas', data);
        return;
      }

      if (statusBayar == 'kedaluwarsa') {
        _sudahResolusi = true;
        hentikan();
        onStatusSelesai('kedaluwarsa', data);
        return;
      }

      if (statusBayar == 'gagal' || statusBayar == 'refund') {
        _sudahResolusi = true;
        hentikan();
        onStatusSelesai('gagal', data);
        return;
      }

      if (saatWaktuHabis) {
        _sudahResolusi = true;
        hentikan();
        onStatusSelesai('kedaluwarsa', data);
      }
    } catch (_) {
      if (saatWaktuHabis && _aktif && !_sudahResolusi) {
        _sudahResolusi = true;
        hentikan();
        onStatusSelesai('kedaluwarsa', <String, dynamic>{'kode': kode});
      }
    } finally {
      _sedangCek = false;
    }
  }
}
