import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:lastbite_foodwasted_mobiledev/core/config/api_config.dart';

class MitraPesananApi {
  static const _headers = {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
  };

  static dynamic _handle(http.Response r) {
    final body = r.body.isEmpty ? {} : jsonDecode(r.body);
    if (r.statusCode >= 200 && r.statusCode < 300) return body;
    final msg = (body is Map && body['message'] != null)
        ? body['message'].toString()
        : 'Terjadi kesalahan (${r.statusCode})';
    throw Exception(msg);
  }

  static Future<List<Map<String, dynamic>>> daftar(String phone) async {
    final r = await http
        .post(Uri.parse('${ApiConfig.baseUrl}/mitra/pesanan'),
            headers: _headers,
            body: jsonEncode({'phone': phone, 'tab': 'semua'}))
        .timeout(const Duration(seconds: 12));
    return List<Map<String, dynamic>>.from(_handle(r)['data']);
  }

  static Future<Map<String, dynamic>> detail(String phone, String kode) async {
    final r = await http
        .post(Uri.parse('${ApiConfig.baseUrl}/mitra/pesanan/$kode'),
            headers: _headers,
            body: jsonEncode({'phone': phone}))
        .timeout(const Duration(seconds: 12));
    return Map<String, dynamic>.from(_handle(r)['data'] ?? {});
  }

  static Future<Map<String, dynamic>> lokasiPembeli(
      String phone, String kode) async {
    final r = await http
        .post(Uri.parse('${ApiConfig.baseUrl}/mitra/pesanan/$kode/lokasi-pembeli'),
            headers: _headers,
            body: jsonEncode({'phone': phone}))
        .timeout(const Duration(seconds: 10));
    return Map<String, dynamic>.from(_handle(r));
  }

  static Future<void> aksi(String phone, String kode, String aksi,
      {String? kodeAmbil, String? alasan}) async {
    try {
      final r = await http
          .post(Uri.parse('${ApiConfig.baseUrl}/mitra/pesanan/$kode/$aksi'),
              headers: _headers,
              body: jsonEncode({
                'phone': phone,
                'kode_ambil': ?kodeAmbil,
                'alasan': ?alasan,
              }))
          .timeout(const Duration(seconds: 12));
      _handle(r);
    } on TimeoutException {
      throw Exception('Koneksi ke server habis waktu. Silakan coba lagi.');
    }
  }
}
