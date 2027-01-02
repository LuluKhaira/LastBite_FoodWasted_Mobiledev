// pubspec.yaml: http: ^1.2.0   shared_preferences: ^2.2.0
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/config/api_config.dart';
import '../../../../core/utils/image_upload_helper.dart';
import 'package:cross_file/cross_file.dart';

/// Dilempar saat server membalas 401 di endpoint yang butuh login
/// (belum login / token sudah tidak valid). Layar bisa menangkapnya
/// untuk menampilkan ajakan masuk, bukan pesan error biasa.
class BelumLoginException implements Exception {
  @override
  String toString() => 'Silakan masuk untuk melanjutkan.';
}

class ApiService {
  /// Diambil dari ApiConfig (mendukung HP asli lewat LAN IP 192.168.1.203 atau Emulator 10.0.2.2)
  static String get baseUrl => ApiConfig.baseUrl;

  static const _timeout = Duration(seconds: 12);

  static Future<String?> _token() async =>
      (await SharedPreferences.getInstance()).getString('token');

  static Future<Map<String, String>> _headers({bool auth = false}) async {
    final h = {'Accept': 'application/json', 'Content-Type': 'application/json'};
    if (auth) {
      final t = await _token();
      if (t != null) h['Authorization'] = 'Bearer $t';
    }
    return h;
  }

  static dynamic _handle(http.Response r) {
    debugPrint('HTTP [${r.statusCode}] ${r.request?.url}: ${r.body}');
    if (r.statusCode == 413) {
      throw Exception(ImageUploadHelper.friendlyUploadError(413, r.body));
    }

    dynamic body = {};
    if (r.body.isNotEmpty) {
      try {
        body = jsonDecode(r.body);
      } catch (_) {
        body = {};
      }
    }
    if (r.statusCode >= 200 && r.statusCode < 300) return body;

    // 401 di endpoint yang butuh login -> token hilang/tidak valid.
    // Endpoint login/daftar dikecualikan agar "sandi salah" tetap tampil normal.
    final path = r.request?.url.path ?? '';
    final endpointAuth = path.endsWith('/login') ||
        path.endsWith('/register') ||
        path.contains('/auth/');
    if (r.statusCode == 401 && !endpointAuth) {
      SharedPreferences.getInstance().then((p) => p.remove('token'));
      throw BelumLoginException();
    }

    final msg = ImageUploadHelper.friendlyUploadError(r.statusCode, r.body);
    if (r.statusCode == 422 || r.statusCode == 409) {
      throw Exception(msg);
    }
    throw Exception('Status ${r.statusCode}: $msg');
  }

  static Future<http.Response> _kirim(Future<http.Response> req) async {
    try {
      return await req.timeout(_timeout);
    } on TimeoutException {
      throw Exception('Koneksi ke server habis waktu. Silakan coba lagi.');
    } catch (e, stack) {
      debugPrint('Koneksi HTTP gagal ke server: $e\n$stack');
      throw Exception(
          'Tidak bisa terhubung ke server ($e). Pastikan "php artisan serve --host=0.0.0.0" menyala di $baseUrl');
    }
  }

  // ---------- AUTH (email + sandi) ----------
  static Future<void> register(
      String name, String email, String password) async {
    final r = await _kirim(http.post(Uri.parse('$baseUrl/register'),
        headers: await _headers(),
        body: jsonEncode({'name': name, 'email': email, 'password': password})));
    final d = _handle(r);
    (await SharedPreferences.getInstance())
        .setString('token', '${d['token'] ?? ''}');
  }

  static Future<void> login(String email, String password) async {
    final r = await _kirim(http.post(Uri.parse('$baseUrl/login'),
        headers: await _headers(),
        body: jsonEncode({'email': email, 'password': password})));
    final d = _handle(r);
    (await SharedPreferences.getInstance())
        .setString('token', '${d['token'] ?? ''}');
  }

  static Future<void> logout() async {
    try {
      await _kirim(http.post(Uri.parse('$baseUrl/logout'),
          headers: await _headers(auth: true)));
    } finally {
      // token lokal SELALU dihapus, walau server tidak terjangkau
      (await SharedPreferences.getInstance()).remove('token');
    }
  }

  // ---------- AUTH (WhatsApp OTP via Fonnte) ----------
  /// Kirim OTP pendaftaran. Akun baru dibuat di server setelah OTP benar.
  static Future<void> daftarOtp({
    required String name,
    required String phone, // format 62812xxxx
    String? email,
    String? password,
  }) async {
    final r = await _kirim(http.post(Uri.parse('$baseUrl/auth/register-phone'),
        headers: await _headers(),
        body: jsonEncode({
          'name': name,
          'phone': phone,
          if (email != null && email.isNotEmpty) 'email': email,
          if (password != null && password.isNotEmpty) 'password': password,
        })));
    _handle(r);
  }

  /// Kirim OTP untuk masuk (nomor harus sudah terdaftar).
  static Future<void> masukOtp(String phone) async {
    final r = await _kirim(http.post(Uri.parse('$baseUrl/auth/login-phone'),
        headers: await _headers(), body: jsonEncode({'phone': phone})));
    _handle(r);
  }

  static Future<void> kirimUlangOtp(String phone, String purpose) async {
    final r = await _kirim(http.post(Uri.parse('$baseUrl/auth/resend-otp'),
        headers: await _headers(),
        body: jsonEncode({'phone': phone, 'purpose': purpose})));
    _handle(r);
  }

  /// purpose: 'register' | 'login'. Jika benar, token disimpan.
  static Future<void> verifikasiOtp(
      String phone, String code, String purpose) async {
    final r = await _kirim(http.post(Uri.parse('$baseUrl/auth/verify-otp'),
        headers: await _headers(),
        body: jsonEncode({'phone': phone, 'code': code, 'purpose': purpose})));
    final d = _handle(r);
    (await SharedPreferences.getInstance())
        .setString('token', '${d['token'] ?? ''}');
  }

  // ---------- AUTH (Email OTP) ----------
  static Future<void> kirimEmailOtp(String email) async {
    final r = await _kirim(http.post(Uri.parse('$baseUrl/auth/login-email'),
        headers: await _headers(), body: jsonEncode({'email': email})));
    _handle(r);
  }

  static Future<void> verifikasiEmailOtp(String email, String code) async {
    final r = await _kirim(http.post(
        Uri.parse('$baseUrl/auth/verify-email-otp'),
        headers: await _headers(),
        body: jsonEncode({'email': email, 'code': code})));
    final d = _handle(r);
    (await SharedPreferences.getInstance())
        .setString('token', '${d['token'] ?? ''}');
  }

  // ---------- AUTH (Google) ----------
  static Future<void> loginGoogle(String idToken) async {
    final r = await _kirim(http.post(Uri.parse('$baseUrl/auth/google'),
        headers: await _headers(), body: jsonEncode({'id_token': idToken})));
    final d = _handle(r);
    (await SharedPreferences.getInstance())
        .setString('token', '${d['token'] ?? ''}');
  }

  // ---------- PRODUK ----------
  /// Rentang harga dari label di FilterPreferensiScreen -> (min, max)
  static (int?, int?) _rentangHarga(String? label) {
    switch (label) {
      case 'Di bawah Rp25.000':
        return (null, 24999);
      case 'Rp25.000–Rp50.000':
        return (25000, 50000);
      case 'Di atas Rp50.000':
        return (50001, null);
      default:
        return (null, null);
    }
  }

  /// tipe: 'dimakan' atau 'ternak'.
  /// [filter] = hasil Navigator.pop dari FilterPreferensiScreen.
  static Future<List<Map<String, dynamic>>> getProduk({
    required String tipe,
    List<String>? kategori,
    String? q,
    Map<String, dynamic>? filter,
    double? lat,
    double? lng,
  }) async {
    final params = <String, dynamic>{'tipe': tipe};

    if (kategori != null && kategori.isNotEmpty) params['kategori[]'] = kategori;
    if (q != null && q.trim().isNotEmpty) params['q'] = q.trim();
    if (lat != null && lng != null) {
      params['lat'] = '$lat';
      params['lng'] = '$lng';
    }

    if (filter != null) {
      params['urutan'] = '${filter['urutan'] ?? 'Rekomendasi'}';
      if (lat != null && lng != null) {
        params['jarak'] = '${(filter['jarak'] as num?)?.toInt() ?? 10}';
      }
      if (filter['tersedia'] == true) params['tersedia'] = '1';
      final (hMin, hMax) = _rentangHarga(filter['harga'] as String?);
      if (hMin != null) params['harga_min'] = '$hMin';
      if (hMax != null) params['harga_max'] = '$hMax';
    }

    final uri = Uri.parse('$baseUrl/produk').replace(queryParameters: params);
    final d = _handle(await _kirim(http.get(uri, headers: await _headers())));
    return List<Map<String, dynamic>>.from(d['data']);
  }

  /// Daftar toko dengan lokasi valid dan produk surplus aktif untuk halaman Peta.
  static Future<List<Map<String, dynamic>>> getPetaToko({
    required double lat,
    required double lng,
    int? radiusMeter,
  }) async {
    final params = <String, String>{
      'lat': lat.toStringAsFixed(6),
      'lng': lng.toStringAsFixed(6),
      if (radiusMeter != null && radiusMeter > 0) 'radius_m': '$radiusMeter',
    };
    final uri = Uri.parse('$baseUrl/peta/toko').replace(queryParameters: params);
    final d = _handle(await _kirim(http.get(uri, headers: await _headers())));
    return List<Map<String, dynamic>>.from(d['data'] ?? []);
  }

  // ---------- KATEGORI ----------
  static Future<List<Map<String, dynamic>>> getKategori() async {
    final d = _handle(await _kirim(
        http.get(Uri.parse('$baseUrl/kategori'), headers: await _headers())));
    return List<Map<String, dynamic>>.from(d['data']);
  }

  // ---------- PESANAN ----------
  static Future<List<Map<String, dynamic>>> getPesanan() async {
    final d = _handle(await _kirim(http.get(Uri.parse('$baseUrl/pesanan'),
        headers: await _headers(auth: true))));
    return List<Map<String, dynamic>>.from(d['data']);
  }

  static Future<Map<String, dynamic>> getDetailPesanan(String kode) async {
    final d = _handle(await _kirim(http.get(Uri.parse('$baseUrl/pesanan/$kode'),
        headers: await _headers(auth: true))));
    return Map<String, dynamic>.from(d['data'] ?? {});
  }

  static Future<Map<String, dynamic>> perbaruiLokasiPesanan(
    String kode, {
    required bool berbagiLokasi,
    double? lat,
    double? lng,
  }) async {
    final r = await _kirim(http.post(
      Uri.parse('$baseUrl/pesanan/$kode/lokasi'),
      headers: await _headers(auth: true),
      body: jsonEncode({
        'berbagi_lokasi': berbagiLokasi,
        if (lat != null) 'latitude': lat,
        if (lng != null) 'longitude': lng,
      }),
    ));
    return Map<String, dynamic>.from(_handle(r));
  }

  static Future<void> hentikanLokasiPesanan(String kode) async {
    final r = await _kirim(http.delete(
      Uri.parse('$baseUrl/pesanan/$kode/lokasi'),
      headers: await _headers(auth: true),
    ));
    _handle(r);
  }

  static Future<Map<String, dynamic>> buatPesanan(
      int produkId, int qty, String metode,
      {String? catatan}) async {
    final r = await _kirim(http.post(Uri.parse('$baseUrl/pesanan'),
        headers: await _headers(auth: true),
        body: jsonEncode({
          'produk_id': produkId,
          'qty': qty,
          'metode': metode,
          if (catatan != null && catatan.trim().isNotEmpty)
            'catatan': catatan.trim(),
        })));
    return Map<String, dynamic>.from(_handle(r)['data']);
  }

  /// Tandai pesanan sudah diambil (status menunggu -> selesai).
  static Future<void> selesaikanPesanan(String kode) async {
    final r = await _kirim(http.post(
        Uri.parse('$baseUrl/pesanan/$kode/selesai'),
        headers: await _headers(auth: true)));
    _handle(r);
  }

  /// Batalkan pesanan sebelum siap diambil.
  static Future<Map<String, dynamic>> batalPesanan(String kode) async {
    final r = await _kirim(http.post(
        Uri.parse('$baseUrl/pesanan/$kode/batal'),
        headers: await _headers(auth: true)));
    return Map<String, dynamic>.from(_handle(r) as Map? ?? {});
  }

  /// Beri bintang 1-5 untuk pesanan yang sudah selesai.
  static Future<void> beriNilai(String kode, int rating) async {
    final r = await _kirim(http.post(Uri.parse('$baseUrl/pesanan/$kode/rating'),
        headers: await _headers(auth: true),
        body: jsonEncode({'rating': rating})));
    _handle(r);
  }

  // ---------- PEMBAYARAN (Midtrans) ----------
  /// Mengembalikan redirect_url, token, dan batas waktu kedaluwarsa Snap Midtrans.
  static Future<Map<String, dynamic>> buatPembayaranDetail(String kode) async {
    final r = await _kirim(http.post(Uri.parse('$baseUrl/pesanan/$kode/bayar'),
        headers: await _headers(auth: true)));
    return Map<String, dynamic>.from(_handle(r));
  }

  /// Mengembalikan redirect_url halaman Snap Midtrans.
  static Future<String> buatPembayaran(String kode) async {
    final d = await buatPembayaranDetail(kode);
    return (d['redirect_url'] ?? '').toString();
  }

  /// Memeriksa status pembayaran Midtrans ke backend beserta detail pesanan.
  static Future<Map<String, dynamic>> cekBayarDetail(String kode) async {
    final r = await _kirim(http.get(
        Uri.parse('$baseUrl/pesanan/$kode/cek-bayar'),
        headers: await _headers(auth: true)));
    return Map<String, dynamic>.from(_handle(r));
  }

  /// Mengembalikan 'belum' | 'menunggu' | 'lunas' | 'gagal'.
  static Future<String> cekBayar(String kode) async {
    final d = await cekBayarDetail(kode);
    return (d['status_bayar'] ?? '').toString();
  }

  // ---------- PROFIL & NOTIFIKASI ----------
  static Future<Map<String, dynamic>> getProfil() async {
    final d = _handle(await _kirim(http.get(Uri.parse('$baseUrl/profil'),
        headers: await _headers(auth: true))));
    return Map<String, dynamic>.from(d['data']);
  }

  static Future<Map<String, dynamic>> getNotifikasiPelangganDetail() async {
    final d = _handle(await _kirim(http.get(Uri.parse('$baseUrl/notifikasi'),
        headers: await _headers(auth: true))));
    return {
      'data': List<Map<String, dynamic>>.from(d['data'] ?? []),
      'belum_dibaca': (d['belum_dibaca'] as num?)?.toInt() ?? 0,
    };
  }

  static Future<List<Map<String, dynamic>>> getNotifikasiPelanggan() async {
    final d = await getNotifikasiPelangganDetail();
    return List<Map<String, dynamic>>.from(d['data'] ?? []);
  }

  static Future<void> tandaiSatuNotifikasiDibaca(int id) async {
    try {
      await _kirim(http.post(Uri.parse('$baseUrl/notifikasi/$id/baca'),
          headers: await _headers(auth: true)));
    } catch (_) {}
  }

  static Future<void> tandaiNotifikasiDibaca() async {
    await _kirim(http.post(Uri.parse('$baseUrl/notifikasi/baca-semua'),
        headers: await _headers(auth: true)));
  }

  static Future<void> hapusNotifikasiPelanggan(int id) async {
    final r = await _kirim(http.delete(Uri.parse('$baseUrl/notifikasi/$id'),
        headers: await _headers(auth: true)));
    _handle(r);
  }

  static MediaType _imageMediaType(String filename, Uint8List bytes) {
    final dot = filename.lastIndexOf('.');
    var ext = dot != -1 && dot < filename.length - 1
        ? filename.substring(dot + 1).toLowerCase()
        : '';
    if (ext.isEmpty && bytes.length >= 4) {
      if (bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) {
        ext = 'jpg';
      } else if (bytes[0] == 0x89 &&
          bytes[1] == 0x50 &&
          bytes[2] == 0x4E &&
          bytes[3] == 0x47) {
        ext = 'png';
      } else if (bytes.length >= 12 &&
          bytes[0] == 0x52 &&
          bytes[1] == 0x49 &&
          bytes[2] == 0x46 &&
          bytes[3] == 0x46) {
        ext = 'webp';
      }
    }
    if (ext == 'png') return MediaType('image', 'png');
    if (ext == 'webp') return MediaType('image', 'webp');
    return MediaType('image', 'jpeg');
  }

  static Future<Map<String, dynamic>> updateProfil({
    required String name,
    String? namaPengguna,
    String? phone,
    Uint8List? fotoBytes,
    String? fotoNama,
    bool hapusFoto = false,
  }) async {
    if (fotoBytes != null) {
      final err = ImageUploadHelper.validateBytes(
        fotoBytes,
        fileName: fotoNama,
      );
      if (err != null) {
        throw Exception(err);
      }
    }

    if (fotoBytes != null || hapusFoto) {
      final token = await _token();
      final req = http.MultipartRequest('POST', Uri.parse('$baseUrl/profil'));
      req.headers['Accept'] = 'application/json';
      if (token != null) req.headers['Authorization'] = 'Bearer $token';
      req.fields['name'] = name;
      if (namaPengguna != null && namaPengguna.isNotEmpty) {
        req.fields['nama_pengguna'] = namaPengguna;
      }
      if (phone != null && phone.isNotEmpty) {
        req.fields['phone'] = phone;
      }
      if (hapusFoto) {
        req.fields['hapus_foto'] = '1';
      }
      if (fotoBytes != null) {
        var cleanName = (fotoNama ?? 'profil.jpg').trim();
        if (cleanName.isEmpty) cleanName = 'profil.jpg';
        final mediaType = _imageMediaType(cleanName, fotoBytes);
        if (!cleanName.contains('.')) {
          cleanName = 'profil.${mediaType.subtype == 'jpeg' ? 'jpg' : mediaType.subtype}';
        }
        req.files.add(
          http.MultipartFile.fromBytes(
            'foto',
            fotoBytes,
            filename: cleanName,
            contentType: mediaType,
          ),
        );
      }
      final r = await _kirim(req.send().then(http.Response.fromStream));
      return Map<String, dynamic>.from(_handle(r)['data']);
    }

    final r = await _kirim(http.put(Uri.parse('$baseUrl/profil'),
        headers: await _headers(auth: true),
        body: jsonEncode({
          'name': name,
          if (namaPengguna != null && namaPengguna.isNotEmpty) 'nama_pengguna': namaPengguna,
          if (phone != null && phone.isNotEmpty) 'phone': phone,
        })));
    return Map<String, dynamic>.from(_handle(r)['data']);
  }

  // ---------- AKUN / KEAMANAN ----------
  /// [lama] boleh null bila akun belum punya kata sandi (daftar via OTP).
  static Future<void> ubahPassword({String? lama, required String baru}) async {
    final r = await _kirim(http.put(Uri.parse('$baseUrl/akun/password'),
        headers: await _headers(auth: true),
        body: jsonEncode({
          if (lama != null && lama.isNotEmpty) 'password_lama': lama,
          'password_baru': baru,
        })));
    _handle(r);
  }

  /// Cabut semua token KECUALI perangkat ini.
  static Future<String> keluarPerangkatLain() async {
    final r = await _kirim(http.post(Uri.parse('$baseUrl/akun/logout-lainnya'),
        headers: await _headers(auth: true)));
    final d = _handle(r);
    return (d['message'] ?? 'Semua perangkat lain berhasil dikeluarkan.')
        .toString();
  }

  // ---------- MITRA FAVORIT ----------
  static Future<List<Map<String, dynamic>>> getMitraFavorit() async {
    final d = _handle(await _kirim(http.get(Uri.parse('$baseUrl/mitra-favorit'),
        headers: await _headers(auth: true))));
    return List<Map<String, dynamic>>.from(d['data']);
  }

  /// Apakah mitra dari produk ini sudah difavoritkan?
  static Future<bool> statusMitraFavorit(int produkId) async {
    final uri = Uri.parse('$baseUrl/mitra-favorit/status')
        .replace(queryParameters: {'produk_id': '$produkId'});
    final d = _handle(
        await _kirim(http.get(uri, headers: await _headers(auth: true))));
    return d['favorit'] == true;
  }

  /// Tambah / hapus mitra dari favorit. Mengembalikan status terbaru.
  static Future<bool> toggleMitraFavorit(int produkId) async {
    final r = await _kirim(http.post(
        Uri.parse('$baseUrl/mitra-favorit/toggle'),
        headers: await _headers(auth: true),
        body: jsonEncode({'produk_id': produkId})));
    return _handle(r)['favorit'] == true;
  }

  static Future<void> hapusMitraFavorit(int idMitra) async {
    final r = await _kirim(http.delete(
        Uri.parse('$baseUrl/mitra-favorit/$idMitra'),
        headers: await _headers(auth: true)));
    _handle(r);
  }

  // ---------- BANTUAN ----------
  /// Mengembalikan { data: [faq], kategori: [..], kontak: {..} }
  static Future<Map<String, dynamic>> getFaq(
      {String? q, String? kategori}) async {
    final params = <String, String>{
      if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
      if (kategori != null && kategori.isNotEmpty) 'kategori': kategori,
    };
    final uri = Uri.parse('$baseUrl/faq')
        .replace(queryParameters: params.isEmpty ? null : params);
    return Map<String, dynamic>.from(
        _handle(await _kirim(http.get(uri, headers: await _headers()))));
  }

  /// Kirim pesan ke Live Chat CS (disimpan di database, dibalas tim CS).
  static Future<Map<String, dynamic>> kirimBantuan(String pesan,
      {String kanal = 'live'}) async {
    final r = await _kirim(http.post(Uri.parse('$baseUrl/bantuan/pesan'),
        headers: await _headers(auth: true),
        body: jsonEncode({'pesan': pesan, 'kanal': kanal})));
    return Map<String, dynamic>.from(_handle(r));
  }

  static Future<List<Map<String, dynamic>>> getPesanBantuan() async {
    final d = _handle(await _kirim(http.get(Uri.parse('$baseUrl/bantuan/pesan'),
        headers: await _headers(auth: true))));
    return List<Map<String, dynamic>>.from(d['data']);
  }

static Future<List<Map<String, dynamic>>> mitraPesanan(
    {int? idMitra, String? phone, String tab = 'semua'}) async {
  final r = await _kirim(http.post(Uri.parse('$baseUrl/mitra/pesanan'),
      headers: await _headers(),
      body: jsonEncode({
        if (idMitra != null) 'id_mitra': idMitra,
        if (phone != null) 'phone': phone,
        'tab': tab,
      })));
  return List<Map<String, dynamic>>.from(_handle(r)['data']);
}

static Future<void> mitraAksiPesanan(String kode, String aksi,
    {int? idMitra, String? phone, String? kodeAmbil, String? alasan}) async {
  final r = await _kirim(http.post(Uri.parse('$baseUrl/mitra/pesanan/$kode/$aksi'),
      headers: await _headers(),
      body: jsonEncode({
        if (idMitra != null) 'id_mitra': idMitra,
        if (phone != null) 'phone': phone,
        if (kodeAmbil != null) 'kode_ambil': kodeAmbil,
        if (alasan != null) 'alasan': alasan,
      })));
  _handle(r);
}

  /// Kirim ulasan lengkap pelanggan (POST /api/ulasan).
  static Future<Map<String, dynamic>> kirimUlasan({
    required String kodePesanan,
    required int rating,
    String? komentar,
    List<String> tag = const [],
    bool tampilkanNama = false,
    XFile? foto,
  }) async {
    final req = http.MultipartRequest('POST', Uri.parse('$baseUrl/ulasan'));

    final h = await _headers(auth: true);
    h.remove('Content-Type');
    req.headers.addAll(h);

    req.fields['kode_pesanan'] = kodePesanan;
    req.fields['rating'] = '$rating';
    req.fields['tampilkan_nama'] = tampilkanNama ? '1' : '0';

    if (komentar != null && komentar.trim().isNotEmpty) {
      req.fields['komentar'] = komentar.trim();
    }
    for (var i = 0; i < tag.length; i++) {
      req.fields['tag[$i]'] = tag[i];
    }

    if (foto != null) {
      final err = await ImageUploadHelper.validateXFile(foto);
      if (err != null) {
        throw Exception(err);
      }
      final bytes = await foto.readAsBytes();
      var nama = foto.name;
      if (!nama.contains('.')) nama = 'ulasan.jpg';
      req.files.add(http.MultipartFile.fromBytes('foto', bytes, filename: nama));
    }

    final r = await _kirim(req.send().then((s) => http.Response.fromStream(s)));
    return Map<String, dynamic>.from(_handle(r));
  }

  /// Detail publik toko untuk halaman Detail Toko (GET /api/toko/{idMitra}).
  static Future<Map<String, dynamic>> getDetailToko(int idMitra) async {
    final d = _handle(await _kirim(http.get(
      Uri.parse('$baseUrl/toko/$idMitra'),
      headers: await _headers(),
    )));
    return Map<String, dynamic>.from(d['data'] ?? d);
  }

  /// Ringkasan & daftar ulasan toko (GET /api/toko/{idMitra}/ulasan).
  static Future<Map<String, dynamic>> getUlasanToko(
    int idMitra, {
    int? bintang,
    int page = 1,
    int perPage = 10,
  }) async {
    final params = <String, String>{
      'page': '$page',
      'per_page': '$perPage',
      if (bintang != null && bintang >= 1 && bintang <= 5) 'bintang': '$bintang',
    };
    final uri = Uri.parse('$baseUrl/toko/$idMitra/ulasan')
        .replace(queryParameters: params);
    final d = _handle(await _kirim(http.get(uri, headers: await _headers())));
    return Map<String, dynamic>.from(d);
  }

  /// Daftar pesanan selesai yang menunggu penilaian (GET /api/ulasan/menunggu).
  static Future<List<Map<String, dynamic>>> getUlasanMenunggu() async {
    final d = _handle(await _kirim(http.get(
      Uri.parse('$baseUrl/ulasan/menunggu'),
      headers: await _headers(auth: true),
    )));
    return List<Map<String, dynamic>>.from(d['data']);
  }

  /// Daftar ulasan yang sudah dikirim pengguna (GET /api/ulasan/saya).
  static Future<List<Map<String, dynamic>>> getUlasanSaya() async {
    final d = _handle(await _kirim(http.get(
      Uri.parse('$baseUrl/ulasan/saya'),
      headers: await _headers(auth: true),
    )));
    return List<Map<String, dynamic>>.from(d['data']);
  }

  /// Kompatibilitas pemanggil lama: diteruskan ke endpoint ulasan baru.
  static Future<void> beriNilaiLengkap({
    required String kode,
    required int rating,
    String? ulasan,
    List<String> tag = const [],
    List<XFile> foto = const [],
    bool tampilkanNama = false,
  }) async {
    await kirimUlasan(
      kodePesanan: kode,
      rating: rating,
      komentar: ulasan?.trim().isEmpty == true ? null : ulasan?.trim(),
      tag: tag,
      tampilkanNama: tampilkanNama,
      foto: foto.isNotEmpty ? foto.first : null,
    );
  }
}