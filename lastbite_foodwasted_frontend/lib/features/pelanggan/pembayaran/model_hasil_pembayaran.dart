/// Format angka integer menjadi Rupiah bertitik pemisah ribuan (contoh: Rp49.000).
String formatRupiahPembayaran(int nilai) {
  final negatif = nilai < 0;
  final s = nilai.abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return '${negatif ? '-' : ''}Rp$b';
}

/// Menyeragamkan label metode pembayaran dari respons Midtrans / backend.
String formatMetodePembayaran(String raw) {
  final clean = raw.trim();
  if (clean.isEmpty) return 'Midtrans';
  switch (clean.toUpperCase()) {
    case 'QRIS':
      return 'QRIS';
    case 'BANK_TRANSFER':
      return 'Transfer Bank';
    case 'GOPAY':
      return 'GoPay';
    case 'SHOPEEPAY':
      return 'ShopeePay';
    case 'CREDIT_CARD':
      return 'Kartu Kredit';
    case 'CSTORE':
      return 'Minimarket';
    case 'ECHANNEL':
      return 'Mandiri Bill';
    case 'MIDTRANS':
      return 'Midtrans';
    default:
      return clean.replaceAll('_', ' ');
  }
}

/// Satu baris item produk dalam rincian pembayaran pesanan.
class ItemPembayaran {
  final String nama;
  final int qty;
  final int hargaSatuan;
  final int subtotal;

  const ItemPembayaran({
    required this.nama,
    required this.qty,
    required this.hargaSatuan,
    required this.subtotal,
  });

  factory ItemPembayaran.fromJson(Map<String, dynamic> j) {
    final qty = (j['qty'] as num?)?.toInt() ?? 1;
    final hargaSatuan = (j['harga_satuan'] as num?)?.toInt() ?? 0;
    final subtotal = (j['subtotal'] as num?)?.toInt() ?? (qty * hargaSatuan);
    return ItemPembayaran(
      nama: (j['nama'] ?? j['produk'] ?? 'Paket Makanan').toString(),
      qty: qty,
      hargaSatuan: hargaSatuan,
      subtotal: subtotal,
    );
  }
}

/// Model data transaksi terverifikasi untuk layar "Pembayaran Berhasil".
class HasilPembayaranData {
  final String kode;
  final String metode;
  final String waktuTransaksi;
  final int subtotal;
  final int biayaLayanan;
  final int potonganVoucher;
  final int total;
  final List<ItemPembayaran> items;
  final String? namaToko;
  final String? alamatToko;
  final double? lat;
  final double? lng;
  final String? status;
  final String? statusBayar;
  final String? batasAmbil;
  final String? waktuSelesaiProduk;

  const HasilPembayaranData({
    required this.kode,
    required this.metode,
    required this.waktuTransaksi,
    required this.subtotal,
    required this.biayaLayanan,
    required this.potonganVoucher,
    required this.total,
    required this.items,
    this.namaToko,
    this.alamatToko,
    this.lat,
    this.lng,
    this.status,
    this.statusBayar,
    this.batasAmbil,
    this.waktuSelesaiProduk,
  });

  String get metodeLabel => formatMetodePembayaran(metode);

  factory HasilPembayaranData.fromJson(Map<String, dynamic> j) {
    final qty = (j['qty'] as num?)?.toInt() ?? 1;
    final hargaSatuan = (j['harga_satuan'] as num?)?.toInt() ?? 0;
    final subtotal = (j['subtotal'] as num?)?.toInt() ?? (qty * hargaSatuan);
    final biayaLayanan = (j['biaya_layanan'] as num?)?.toInt() ?? 0;
    final potonganVoucher = (j['potongan_voucher'] as num?)?.toInt() ?? 0;
    final total = (j['total'] as num?)?.toInt() ??
        (subtotal + biayaLayanan - potonganVoucher).clamp(0, 999999999);

    final rawItems = j['items'];
    final items = <ItemPembayaran>[];
    if (rawItems is List && rawItems.isNotEmpty) {
      for (final el in rawItems) {
        if (el is Map) {
          items.add(ItemPembayaran.fromJson(Map<String, dynamic>.from(el)));
        }
      }
    }
    if (items.isEmpty) {
      items.add(
        ItemPembayaran(
          nama: (j['produk'] ?? 'Paket Makanan').toString(),
          qty: qty,
          hargaSatuan: hargaSatuan,
          subtotal: subtotal,
        ),
      );
    }

    final tanggal = (j['tanggal'] ?? '').toString().trim();
    final jam = (j['jam'] ?? '').toString().trim();
    final waktuApi = (j['waktu_transaksi'] ?? '').toString().trim();
    final waktu = waktuApi.isNotEmpty
        ? waktuApi
        : [
            if (tanggal.isNotEmpty) tanggal,
            if (jam.isNotEmpty) jam,
          ].join(', ');

    double? toDouble(dynamic v) =>
        v is num ? v.toDouble() : double.tryParse('${v ?? ''}');

    return HasilPembayaranData(
      kode: (j['kode'] ?? '-').toString(),
      metode: (j['metode'] ?? 'Midtrans').toString(),
      waktuTransaksi: waktu,
      subtotal: subtotal,
      biayaLayanan: biayaLayanan,
      potonganVoucher: potonganVoucher,
      total: total,
      items: items,
      namaToko: j['penjual']?.toString(),
      alamatToko: j['alamat']?.toString(),
      lat: toDouble(j['lat'] ?? j['latitude']),
      lng: toDouble(j['lng'] ?? j['longitude']),
      status: j['status']?.toString(),
      statusBayar: j['status_bayar']?.toString(),
      batasAmbil: j['batas_ambil']?.toString(),
      waktuSelesaiProduk: j['waktu_selesai_produk']?.toString(),
    );
  }
}
