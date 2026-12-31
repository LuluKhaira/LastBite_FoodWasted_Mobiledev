import 'dart:convert';

import 'package:cross_file/cross_file.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/api_config.dart';
import '../core/utils/image_upload_helper.dart';

class ApiService {
  static String get baseUrl => ApiConfig.baseUrl;
  static String? lastErrorMessage;
  static String? lastRegisterAction;
  static String? lastRegisterPhone;

  static Future<bool> registerWhatsApp(String phoneNumber) async {
    lastErrorMessage = null;
    lastRegisterAction = null;
    lastRegisterPhone = null;
    final url = Uri.parse('$baseUrl/mitra/register-phone');
    debugPrint('--> POST $url (phone: $phoneNumber)');
    try {
      final response = await http
          .post(
            url,
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({'phone': phoneNumber}),
          )
          .timeout(const Duration(seconds: 15));

      debugPrint('<-- [${response.statusCode}] $url: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        try {
          final data = jsonDecode(response.body);
          if (data is Map) {
            lastRegisterAction = data['action']?.toString();
            lastRegisterPhone = data['phone']?.toString();
          }
        } catch (_) {}
        return true;
      } else {
        try {
          final data = jsonDecode(response.body);
          lastErrorMessage =
              data['message'] ?? 'Server error [${response.statusCode}]';
        } catch (_) {
          lastErrorMessage =
              'Server error [${response.statusCode}]: ${response.body}';
        }
        return false;
      }
    } catch (e, stack) {
      debugPrint('Error registerWhatsApp: $e\n$stack');
      lastErrorMessage =
          'Gagal terhubung ($e). Pastikan server aktif di $baseUrl';
      return false;
    }
  }

  static Future<bool> verifyOtp(String phoneNumber, String otp) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/mitra/verify-otp'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'phone': phoneNumber, 'otp': otp}),
      );

      if (response.statusCode == 200) {
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Error: $e');
      return false;
    }
  }

  static Future<bool> setPassword(String phoneNumber, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/mitra/set-password'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'phone': phoneNumber, 'password': password}),
      );

      if (response.statusCode == 200) {
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Error Set Password: $e');
      return false;
    }
  }

  static Future<bool> setBusinessCategory(
    String phoneNumber,
    String kategori,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/mitra/set-business'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'phone': phoneNumber, 'kategori_usaha': kategori}),
      );

      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error Set Business: $e');
      return false;
    }
  }

  static Future<bool> setAddress(
    String phoneNumber,
    String namaUsaha,
    String alamat, {
    double? latitude,
    double? longitude,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/mitra/set-address'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'phone': phoneNumber,
          'nama_usaha': namaUsaha,
          'alamat': alamat,
          if (latitude != null) 'latitude': latitude,
          if (longitude != null) 'longitude': longitude,
        }),
      );

      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error Set Address: $e');
      return false;
    }
  }

  static Future<Map<String, dynamic>> updateLokasiToko({
    required String phoneNumber,
    required double latitude,
    required double longitude,
    required String alamat,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/mitra/lokasi'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'phone': phoneNumber,
          'latitude': latitude,
          'longitude': longitude,
          'alamat': alamat,
        }),
      );

      final decoded = jsonDecode(response.body);
      if (response.statusCode == 200 && decoded is Map && decoded['success'] == true) {
        return {
          'ok': true,
          'message': decoded['message'] ?? 'Lokasi toko berhasil disimpan.',
          'data': decoded['data'],
        };
      }
      return {
        'ok': false,
        'message': (decoded is Map ? decoded['message'] : null) ?? _pesanError(response),
      };
    } catch (e) {
      debugPrint('Error updateLokasiToko: $e');
      return {
        'ok': false,
        'message': 'Gagal terhubung ke server saat menyimpan lokasi.',
      };
    }
  }

  static Future<http.MultipartFile> _filePart(
    String field,
    String path, {
    XFile? xfile,
  }) async {
    final file = xfile ?? XFile(path);
    final err = await ImageUploadHelper.validateXFile(file);
    if (err != null) {
      throw FormatException(err);
    }
    final bytes = await file.readAsBytes();

    var name = file.name.trim();
    String ext = 'jpg';
    MediaType mediaType = MediaType('image', 'jpeg');

    // Cek ekstensi dari filename atau path
    final dotIndex = name.lastIndexOf('.');
    if (dotIndex != -1 && dotIndex < name.length - 1) {
      ext = name.substring(dotIndex + 1).toLowerCase();
    } else {
      final pathDotIndex = path.lastIndexOf('.');
      if (pathDotIndex != -1 && pathDotIndex < path.length - 1 && !path.startsWith('blob:')) {
        ext = path.substring(pathDotIndex + 1).toLowerCase();
      } else if (bytes.length >= 12 &&
          bytes[0] == 0x52 &&
          bytes[1] == 0x49 &&
          bytes[2] == 0x46 &&
          bytes[3] == 0x46 &&
          bytes[8] == 0x57 &&
          bytes[9] == 0x45 &&
          bytes[10] == 0x42 &&
          bytes[11] == 0x50) {
        ext = 'webp';
      } else if (bytes.length >= 4) {
        // Cek magic bytes jika nama file tidak punya ekstensi (seperti cache UUID / blob)
        if (bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) {
          ext = 'jpg';
        } else if (bytes[0] == 0x89 && bytes[1] == 0x50 && bytes[2] == 0x4E && bytes[3] == 0x47) {
          ext = 'png';
        } else if (bytes[0] == 0x25 && bytes[1] == 0x50 && bytes[2] == 0x44 && bytes[3] == 0x46) {
          ext = 'pdf';
        }
      }
    }

    if (ext == 'png') {
      mediaType = MediaType('image', 'png');
    } else if (ext == 'pdf') {
      mediaType = MediaType('application', 'pdf');
    } else if (ext == 'webp') {
      mediaType = MediaType('image', 'webp');
    } else if (ext == 'heic' || ext == 'heif') {
      mediaType = MediaType('image', 'heic');
    } else {
      ext = 'jpg';
      mediaType = MediaType('image', 'jpeg');
    }

    if (!name.contains('.') || name.startsWith('blob:')) {
      name = '$field.$ext';
    }

    return http.MultipartFile.fromBytes(
      field,
      bytes,
      filename: name,
      contentType: mediaType,
    );
  }

  static Future<Map<String, dynamic>> setDocuments({
    required String phoneNumber,
    String ktpPath = '',
    String? npwpPath,
    String? halalPath,
    XFile? ktpFile,
    XFile? npwpFile,
    XFile? halalFile,
  }) async {
    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/mitra/set-documents'),
      );

      request.headers['Accept'] = 'application/json';
      request.fields['phone'] = phoneNumber;

      if (ktpFile != null || ktpPath.isNotEmpty) {
        request.files.add(
          await _filePart('foto_ktp', ktpPath, xfile: ktpFile),
        );
      }
      if (npwpFile != null || (npwpPath != null && npwpPath.isNotEmpty)) {
        request.files.add(
          await _filePart('foto_npwp', npwpPath ?? '', xfile: npwpFile),
        );
      }
      if (halalFile != null || (halalPath != null && halalPath.isNotEmpty)) {
        request.files.add(
          await _filePart('sertifikat_halal', halalPath ?? '', xfile: halalFile),
        );
      }

      var streamedResponse = await request.send().timeout(const Duration(seconds: 30));
      var response = await http.Response.fromStream(streamedResponse);
      debugPrint('Set Documents response [${response.statusCode}]: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        return {'success': true};
      }

      return {
        'success': false,
        'message': ImageUploadHelper.friendlyUploadError(
          response.statusCode,
          response.body,
        ),
      };
    } on FormatException catch (e) {
      return {'success': false, 'message': e.message};
    } catch (e) {
      debugPrint('Error Set Documents: $e');
      return {'success': false, 'message': 'Gagal koneksi: $e'};
    }
  }

  static Future<Map<String, dynamic>?> checkStatus(String phoneNumber) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/mitra/check-status'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({'phone': phoneNumber}),
      );

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        return Map<String, dynamic>.from(body['data']);
      }
      return null;
    } catch (e) {
      debugPrint('Error Check Status: $e');
      return null;
    }
  }

  static Future<Map<String, dynamic>> getNotifikasiMitraDetail(
    String phoneNumber,
  ) async {
    final response = await http.post(
      Uri.parse('$baseUrl/mitra/notifikasi'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode({'phone': phoneNumber}),
    );

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);
      final list = decoded['data'];
      final items = list is List
          ? list.map((e) => Map<String, dynamic>.from(e as Map)).toList()
          : <Map<String, dynamic>>[];
      final rawPengaturan = decoded['pengaturan'];
      final pengaturan = rawPengaturan is Map
          ? rawPengaturan.map((k, v) => MapEntry('$k', v == true || v == 1))
          : <String, bool>{};
      return {
        'data': items,
        'belum_dibaca': (decoded['belum_dibaca'] as num?)?.toInt() ?? 0,
        'pengaturan': pengaturan,
      };
    }
    throw Exception(_pesanError(response));
  }

  static Future<bool> simpanPengaturanNotifikasiMitra(
    String phoneNumber,
    Map<String, bool> pengaturan,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/mitra/notifikasi/pengaturan/simpan'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'phone': phoneNumber,
          'pengaturan': pengaturan,
        }),
      );
      if (response.statusCode == 200) {
        final b = jsonDecode(response.body);
        return b['success'] == true;
      }
      return false;
    } catch (_) {
      return false;
    }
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

  static Future<Map<String, dynamic>> updateProfilToko({
    required String phoneNumber,
    required String nama,
    required String alamat,
    String? deskripsi,
    Uint8List? fotoBytes,
    String? fotoNama,
    bool hapusFoto = false,
  }) async {
    try {
      http.Response response;

      if (fotoBytes != null) {
        final err = ImageUploadHelper.validateBytes(
          fotoBytes,
          fileName: fotoNama,
        );
        if (err != null) {
          return {'ok': false, 'message': err};
        }
      }

      if (fotoBytes != null || hapusFoto) {
        final req = http.MultipartRequest(
          'POST',
          Uri.parse('$baseUrl/mitra/profil/simpan'),
        );
        req.headers['Accept'] = 'application/json';
        req.fields['phone'] = phoneNumber;
        req.fields['nama'] = nama;
        req.fields['alamat'] = alamat;
        if (deskripsi != null) {
          req.fields['deskripsi'] = deskripsi;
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
        final streamed = await req.send();
        response = await http.Response.fromStream(streamed);
      } else {
        response = await http.post(
          Uri.parse('$baseUrl/mitra/profil/simpan'),
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode({
            'phone': phoneNumber,
            'nama': nama,
            'alamat': alamat,
            'deskripsi': ?deskripsi,
          }),
        );
      }

      dynamic decoded;
      try {
        decoded = response.body.isEmpty ? null : jsonDecode(response.body);
      } catch (_) {
        decoded = null;
      }
      if (response.statusCode == 200 && decoded is Map && decoded['success'] == true) {
        return {
          'ok': true,
          'message': decoded['message'] ?? 'Profil toko berhasil diperbarui.',
          'data': decoded['data'],
        };
      }
      return {
        'ok': false,
        'message': ImageUploadHelper.friendlyUploadError(
          response.statusCode,
          response.body,
        ),
      };
    } catch (_) {
      return {
        'ok': false,
        'message': 'Gagal terhubung ke server.',
      };
    }
  }

  static Future<Map<String, dynamic>> getStatusKeamananMitra(
    String phoneNumber,
  ) async {
    final response = await http.post(
      Uri.parse('$baseUrl/mitra/keamanan/status'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode({'phone': phoneNumber}),
    );
    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(jsonDecode(response.body));
    }
    throw Exception(_pesanError(response));
  }

  static Future<Map<String, dynamic>> simpanKeamananMitra({
    required String phoneNumber,
    required String mode, // 'pin' | 'password'
    String? lama,
    required String baru,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/mitra/keamanan/simpan'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'phone': phoneNumber,
          'mode': mode,
          'lama': ?lama,
          'baru': baru,
        }),
      );
      final decoded = jsonDecode(response.body);
      if (response.statusCode == 200 && decoded is Map && decoded['success'] == true) {
        return {
          'ok': true,
          'has_pin': decoded['has_pin'] == true,
          'message': decoded['message'] ?? 'Keamanan akun berhasil diperbarui.',
        };
      }
      return {
        'ok': false,
        'message': (decoded is Map ? decoded['message'] : null) ?? _pesanError(response),
      };
    } catch (_) {
      return {
        'ok': false,
        'message': 'Gagal terhubung ke server.',
      };
    }
  }

  static Future<Map<String, dynamic>> getRiwayatTransaksiMitra(
    String phoneNumber,
  ) async {
    final response = await http.post(
      Uri.parse('$baseUrl/mitra/transaksi'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode({'phone': phoneNumber}),
    );
    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(jsonDecode(response.body));
    }
    throw Exception(_pesanError(response));
  }

  static Future<void> logoutMitra() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      if (token != null && token.isNotEmpty) {
        await http.post(
          Uri.parse('$baseUrl/logout'),
          headers: {
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
        ).timeout(const Duration(seconds: 4));
      }
      await prefs.remove('token');
      await prefs.remove('mitra_phone');
    } catch (_) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove('token');
        await prefs.remove('mitra_phone');
      } catch (_) {}
    }
  }

  static Future<void> tandaiSatuNotifikasiMitraDibaca(
    String phoneNumber,
    int id,
  ) async {
    try {
      await http.post(
        Uri.parse('$baseUrl/mitra/notifikasi/$id/baca'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({'phone': phoneNumber}),
      );
    } catch (_) {}
  }

  static Future<bool> hapusNotifikasiMitra(
    String phoneNumber,
    int id,
  ) async {
    final response = await http.post(
      Uri.parse('$baseUrl/mitra/notifikasi/$id/hapus'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode({'phone': phoneNumber}),
    );
    if (response.statusCode == 200) {
      final b = jsonDecode(response.body);
      return b['success'] == true;
    }
    throw Exception(_pesanError(response));
  }

  static Future<void> tandaiNotifikasiMitraDibaca(String phoneNumber) async {
    try {
      await http.post(
        Uri.parse('$baseUrl/mitra/notifikasi/baca-semua'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({'phone': phoneNumber}),
      );
    } catch (_) {}
  }

  static Future<Map<String, dynamic>> getUlasanTokoMitra(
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
    final response = await http.get(
      uri,
      headers: {'Accept': 'application/json'},
    );

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(jsonDecode(response.body));
    }
    throw Exception(_pesanError(response));
  }

  static Future<Map<String, dynamic>?> getMitraDashboard(
    String phoneNumber,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/mitra/dashboard'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({'phone': phoneNumber}),
      );

      if (response.statusCode == 200) {
        final jsonResponse = jsonDecode(response.body);
        final data = jsonResponse['data'];
        if (data is Map) return Map<String, dynamic>.from(data);
        return null;
      }
      return null;
    } catch (e) {
      debugPrint('Error getMitraDashboard: $e');
      return null;
    }
  }

  static String _pesanError(http.Response r) =>
      ImageUploadHelper.friendlyUploadError(r.statusCode, r.body);

  static Future<Map<String, dynamic>?> getTemplateProduk(
    String phoneNumber,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/mitra/produk/template'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({'phone': phoneNumber}),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body)['data'];
        if (data is Map) return Map<String, dynamic>.from(data);
      }
      return null;
    } catch (e) {
      debugPrint('Error getTemplateProduk: $e');
      return null;
    }
  }

  static Future<bool> setTokoStatus(String phoneNumber, bool buka) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/mitra/toko-status'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({'phone': phoneNumber, 'buka': buka}),
      );

      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error Set Status Toko: $e');
      return false;
    }
  }

  // ---------- MANAJEMEN PESANAN MITRA ----------
  static Future<Map<String, dynamic>> getMitraPesanan(
    String phoneNumber, {
    String tab = 'baru',
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/mitra/pesanan'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({'phone': phoneNumber, 'tab': tab}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'ok': true,
          'tab': data['tab'] ?? tab,
          'mitra': data['mitra'] ?? {},
          'data': List<Map<String, dynamic>>.from(data['data'] ?? []),
        };
      }
      return {
        'ok': false,
        'message': _pesanError(response),
        'data': <Map<String, dynamic>>[],
      };
    } catch (e) {
      debugPrint('Error getMitraPesanan: $e');
      return {
        'ok': false,
        'message': 'Gagal terhubung ke server.',
        'data': <Map<String, dynamic>>[],
      };
    }
  }

  static Future<Map<String, dynamic>> terimaPesanan(
    String phoneNumber,
    String kode,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/mitra/pesanan/$kode/terima'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({'phone': phoneNumber}),
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {
          'ok': true,
          'message': data['message'] ?? 'Pesanan diterima dan sedang disiapkan.',
          'data': data['data'],
        };
      }
      return {
        'ok': false,
        'status': data is Map ? data['status']?.toString() : null,
        'phone': data is Map ? data['phone']?.toString() : null,
        'message': data is Map
            ? (data['message'] ?? _pesanError(response))
            : _pesanError(response),
      };
    } catch (e) {
      debugPrint('Error terimaPesanan: $e');
      return {'ok': false, 'message': 'Gagal menghubungi server.'};
    }
  }

  static Future<Map<String, dynamic>> tandaiPesananSiap(
    String phoneNumber,
    String kode,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/mitra/pesanan/$kode/siap'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({'phone': phoneNumber}),
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {
          'ok': true,
          'message': data['message'] ?? 'Pesanan siap diambil.',
          'kode_ambil': data['kode_ambil'],
          'data': data['data'],
        };
      }
      return {
        'ok': false,
        'status': data is Map ? data['status']?.toString() : null,
        'phone': data is Map ? data['phone']?.toString() : null,
        'message': data is Map
            ? (data['message'] ?? _pesanError(response))
            : _pesanError(response),
      };
    } catch (e) {
      debugPrint('Error tandaiPesananSiap: $e');
      return {'ok': false, 'message': 'Gagal menghubungi server.'};
    }
  }

  static Future<Map<String, dynamic>> verifikasiPengambilan(
    String phoneNumber,
    String pickupCode, {
    String? kode,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/mitra/pesanan/verify-pickup'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'phone': phoneNumber,
          'pickup_code': pickupCode,
          if (kode != null && kode.isNotEmpty) 'kode': kode,
        }),
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {
          'ok': true,
          'message': data['message'] ?? 'Pengambilan berhasil diverifikasi.',
          'pendapatan': data['pendapatan'] ?? 0,
          'saldo_terbaru': data['saldo_terbaru'],
          'data': data['data'],
        };
      }
      return {
        'ok': false,
        'status': data is Map ? data['status']?.toString() : null,
        'phone': data is Map ? data['phone']?.toString() : null,
        'message': data is Map
            ? (data['message'] ?? _pesanError(response))
            : _pesanError(response),
      };
    } catch (e) {
      debugPrint('Error verifikasiPengambilan: $e');
      return {
        'ok': false,
        'message': 'Gagal verifikasi pengambilan ke server.',
      };
    }
  }

  static Future<Map<String, dynamic>> tolakPesanan(
    String phoneNumber,
    String kode,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/mitra/pesanan/$kode/tolak'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({'phone': phoneNumber}),
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {
          'ok': true,
          'message': data['message'] ?? 'Pesanan berhasil ditolak.',
        };
      }
      return {
        'ok': false,
        'status': data is Map ? data['status']?.toString() : null,
        'phone': data is Map ? data['phone']?.toString() : null,
        'message': data is Map
            ? (data['message'] ?? _pesanError(response))
            : _pesanError(response),
      };
    } catch (e) {
      debugPrint('Error tolakPesanan: $e');
      return {'ok': false, 'message': 'Gagal menolak pesanan.'};
    }
  }

  // ---------- MANAJEMEN PRODUK MITRA ----------
  static Future<List<Map<String, dynamic>>?> getMitraProduk(
    String phoneNumber,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/mitra/produk/list'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({'phone': phoneNumber}),
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final dynamic raw = decoded is Map
            ? (decoded['data'] ?? decoded)
            : decoded;
        if (raw is List) {
          return raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        }
        return [];
      }
      return null;
    } catch (e) {
      debugPrint('Error getMitraProduk: $e');
      return null;
    }
  }

  static Future<bool> updateStokProduk(
    String phoneNumber,
    int idProduk,
    int stok,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/mitra/produk/stok'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({'phone': phoneNumber, 'id': idProduk, 'stok': stok}),
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error updateStokProduk: $e');
      return false;
    }
  }

  static Future<Map<String, dynamic>> setProdukAktif(
    String phoneNumber,
    int idProduk,
    bool aktif,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/mitra/produk/aktif'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'phone': phoneNumber,
          'id': idProduk,
          'aktif': aktif,
        }),
      );
      final body = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {
          'ok': true,
          'message': body['message'] ?? 'Berhasil mengubah status produk',
        };
      }
      return {
        'ok': false,
        'message': body['message'] ?? _pesanError(response),
      };
    } catch (e) {
      debugPrint('Error setProdukAktif: $e');
      return {
        'ok': false,
        'message': 'Gagal terhubung ke server. Pastikan backend aktif.',
      };
    }
  }

  static Future<List<Map<String, dynamic>>?> getJamOperasional(
    String phoneNumber,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/mitra/jam-buka'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({'phone': phoneNumber}),
      );

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final dynamic raw = decoded is Map ? decoded['data'] : null;
        if (raw is List) {
          return raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        }
        return [];
      }
      return null;
    } catch (e) {
      debugPrint('Error getJamOperasional: $e');
      return null;
    }
  }

  static Future<Map<String, dynamic>> simpanJamOperasional({
    required String phoneNumber,
    required List<Map<String, dynamic>> jam,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/mitra/jam-buka/simpan'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({'phone': phoneNumber, 'jam': jam}),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final b = jsonDecode(response.body);
        return {'ok': true, 'message': '${b['message'] ?? 'Berhasil disimpan.'}'};
      }
      return {'ok': false, 'message': _pesanError(response)};
    } catch (e) {
      return {'ok': false, 'message': 'Tidak bisa terhubung ke server.'};
    }
  }

  static Future<Map<String, dynamic>> tambahProdukLengkap({
    required String phoneNumber,
    required String nama,
    required String deskripsi,
    required String tipe,
    required String kategori,
    String skemaHarga = 'diskon',
    required int hargaAsli,
    required int harga,
    required int stok,
    int? stokPaket,
    int? porsiPerPaket,
    String? detailIsiPaket,
    required String waktuMulai,
    required String waktuSelesai,
    required String kadaluarsa,
    required bool terbit,
    bool bersediaDialihkan = false,
    String? targetKategoriPengalihan,
    double? perkiraanBeratPerPaket,
    Uint8List? fotoBytes,
    String? fotoNama,
  }) async {
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/mitra/produk'),
      );
      request.headers['Accept'] = 'application/json';

      final paketJumlah = (stokPaket ?? stok) < 1 ? 1 : (stokPaket ?? stok);
      request.fields.addAll({
        'phone': phoneNumber,
        'nama': nama,
        'deskripsi': deskripsi,
        'tipe': tipe,
        'kategori': kategori,
        'skema_harga': skemaHarga,
        'harga_asli': '$hargaAsli',
        'harga': '$harga',
        'stok': '$paketJumlah',
        'stok_paket': '$paketJumlah',
        'kuota': '$paketJumlah',
        'waktu_mulai': waktuMulai,
        'waktu_selesai': waktuSelesai,
        'kadaluarsa': kadaluarsa,
        'terbit': terbit ? '1' : '0',
        'bersedia_dialihkan': bersediaDialihkan ? '1' : '0',
      });

      if (porsiPerPaket != null && porsiPerPaket > 0) {
        request.fields['porsi_per_paket'] = '$porsiPerPaket';
      }
      if (detailIsiPaket != null && detailIsiPaket.trim().isNotEmpty) {
        request.fields['detail_isi_paket'] = detailIsiPaket.trim();
      }

      if (bersediaDialihkan && targetKategoriPengalihan != null) {
        request.fields['target_kategori_pengalihan'] = targetKategoriPengalihan;
      }
      if (bersediaDialihkan && perkiraanBeratPerPaket != null) {
        request.fields['perkiraan_berat_per_paket'] =
            perkiraanBeratPerPaket.toString();
      }

      if (fotoBytes != null) {
        final err = ImageUploadHelper.validateBytes(
          fotoBytes,
          fileName: fotoNama,
        );
        if (err != null) {
          return {'ok': false, 'message': err};
        }
        var namaFile = (fotoNama == null || fotoNama.isEmpty)
            ? 'foto.jpg'
            : fotoNama;
        if (!namaFile.contains('.')) namaFile = '$namaFile.jpg';
        request.files.add(
          http.MultipartFile.fromBytes('foto', fotoBytes, filename: namaFile),
        );
      }

      final streamed = await request.send();
      final response = await http.Response.fromStream(streamed);

      if (response.statusCode == 200 || response.statusCode == 201) {
        final b = jsonDecode(response.body);
        return {
          'ok': true,
          'message': '${b['message'] ?? 'Berhasil disimpan.'}',
        };
      }
      return {'ok': false, 'message': _pesanError(response)};
    } catch (e) {
      return {'ok': false, 'message': 'Tidak bisa terhubung ke server.'};
    }
  }

  static Future<Map<String, dynamic>> updateProdukLengkap({
    required String phoneNumber,
    required int idProduk,
    required String nama,
    required String deskripsi,
    required int hargaAsli,
    required int harga,
    required int stok,
    int? stokPaket,
    int? porsiPerPaket,
    String? detailIsiPaket,
    bool? bersediaDialihkan,
    String? targetKategoriPengalihan,
    double? perkiraanBeratPerPaket,
  }) async {
    try {
      final paketJumlah = (stokPaket ?? stok) < 1 ? 1 : (stokPaket ?? stok);
      final body = <String, dynamic>{
        'phone': phoneNumber,
        'id': idProduk,
        'nama': nama,
        'deskripsi': deskripsi,
        'harga_asli': hargaAsli,
        'harga': harga,
        'stok': paketJumlah,
        'stok_paket': paketJumlah,
        'porsi_per_paket': porsiPerPaket,
        'detail_isi_paket': detailIsiPaket?.trim().isEmpty == true
            ? null
            : detailIsiPaket?.trim(),
      };

      if (bersediaDialihkan != null) {
        body['bersedia_dialihkan'] = bersediaDialihkan;
        body['target_kategori_pengalihan'] = targetKategoriPengalihan;
        body['perkiraan_berat_per_paket'] = perkiraanBeratPerPaket;
      }

      final response = await http.post(
        Uri.parse('$baseUrl/mitra/produk/update'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(body),
      );

      if (response.statusCode == 200) {
        return {'ok': true, 'message': 'Produk berhasil diperbarui'};
      }
      return {'ok': false, 'message': _pesanError(response)};
    } catch (e) {
      return {'ok': false, 'message': 'Tidak bisa terhubung ke server.'};
    }
  }

  static Future<Map<String, dynamic>?> getOpsiPengalihan({String? kategori}) async {
    try {
      final uri = Uri.parse('$baseUrl/produk/opsi-pengalihan').replace(
        queryParameters: kategori != null && kategori.isNotEmpty
            ? {'kategori': kategori}
            : null,
      );
      final response = await http.get(uri, headers: {'Accept': 'application/json'});
      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      debugPrint('Error getOpsiPengalihan: $e');
      return null;
    }
  }

  static Future<Map<String, dynamic>> konfirmasiPengalihan({
    required String phoneNumber,
    required int idProduk,
    required String aksi,
    double? beratAktual,
    String? targetKategori,
    int? hargaPerKg,
    String? catatan,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/mitra/produk/konfirmasi-pengalihan'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'phone': phoneNumber,
          'id': idProduk,
          'aksi': aksi,
          'berat_aktual': beratAktual,
          'target_kategori': targetKategori,
          if (hargaPerKg != null) 'harga_per_kg': hargaPerKg,
          'catatan': catatan,
        }),
      );

      final b = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {
          'ok': true,
          'message': b['message'] ?? 'Berhasil diproses.',
          'data': b['data'],
        };
      }
      return {'ok': false, 'message': b['message'] ?? _pesanError(response)};
    } catch (e) {
      return {'ok': false, 'message': 'Gagal terhubung ke server: $e'};
    }
  }

  static Future<Map<String, dynamic>> loginMitra(
    String id,
    String password,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/login-mitra'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'identifier': id,
          'password': password,
        }),
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 || response.statusCode == 201) {
        return {
          'ok': true,
          'data': data,
          'message': data['message'] ?? 'Login berhasil',
        };
      }
      return {
        'ok': false,
        'status': data is Map ? data['status']?.toString() : null,
        'phone': data is Map ? data['phone']?.toString() : null,
        'message': data is Map
            ? (data['message'] ?? _pesanError(response))
            : _pesanError(response),
      };
    } catch (e) {
      debugPrint('Error loginMitra: $e');
      return {
        'ok': false,
        'message': 'Gagal terhubung ke server. Pastikan backend aktif.',
      };
    }
  }

  static Future<Map<String, dynamic>> kirimOtpLupaSandi(
    String identifier,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/lupa-sandi/kirim'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({'identifier': identifier.trim()}),
      );
      final decoded = jsonDecode(response.body);
      if (response.statusCode == 200 && decoded is Map) {
        return {
          'ok': true,
          'channel': decoded['channel']?.toString() ?? 'whatsapp',
          'target': decoded['target']?.toString() ?? identifier.trim(),
          'resend_seconds': (decoded['resend_seconds'] as num?)?.toInt() ?? 60,
          'message': decoded['message']?.toString() ?? 'Kode OTP terkirim.',
        };
      }
      return {
        'ok': false,
        'message': (decoded is Map ? decoded['message']?.toString() : null) ??
            _pesanError(response),
      };
    } catch (_) {
      return {
        'ok': false,
        'message': 'Gagal terhubung ke server. Pastikan backend aktif.',
      };
    }
  }

  static Future<Map<String, dynamic>> resetSandiDenganOtp({
    required String identifier,
    required String code,
    required String password,
    required String passwordConfirmation,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/lupa-sandi/reset'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'identifier': identifier.trim(),
          'code': code.trim(),
          'password': password,
          'password_confirmation': passwordConfirmation,
        }),
      );
      final decoded = jsonDecode(response.body);
      if (response.statusCode == 200 && decoded is Map) {
        return {
          'ok': true,
          'message': decoded['message']?.toString() ??
              'Kata sandi berhasil diperbarui.',
        };
      }
      return {
        'ok': false,
        'message': (decoded is Map ? decoded['message']?.toString() : null) ??
            _pesanError(response),
      };
    } catch (_) {
      return {
        'ok': false,
        'message': 'Gagal terhubung ke server. Pastikan backend aktif.',
      };
    }
  }

  static Future<Map<String, dynamic>> register({
    required String name,
    required String identifier,
    required String password,
  }) async {
    try {
      final isEmail = identifier.contains('@');

      final String emailValue = isEmail
          ? identifier
          : '${identifier.replaceAll(RegExp(r'\D'), '')}@lastbite.com';
      final String phoneValue = isEmail ? '' : identifier;

      final bodyData = {
        'name': name,
        'email': emailValue,
        'phone': phoneValue,
        'password': password,
        'password_confirmation': password,
      };

      final response = await http.post(
        Uri.parse('$baseUrl/register'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(bodyData),
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 || response.statusCode == 201) {
        return {
          'ok': true,
          'data': data,
          'message': data['message'] ?? 'Pendaftaran berhasil',
        };
      }
      return {
        'ok': false,
        'status': data is Map ? data['status']?.toString() : null,
        'phone': data is Map ? data['phone']?.toString() : null,
        'message': data is Map
            ? (data['message'] ?? _pesanError(response))
            : _pesanError(response),
      };
    } catch (e) {
      debugPrint('Error register: $e');
      return {
        'ok': false,
        'message': 'Gagal terhubung ke server. Pastikan backend aktif.',
      };
    }
  }

  static Future<bool> verifikasiOtp(
    String phoneNumber,
    String otp,
    String purpose,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/mitra/verify-otp'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'phone': phoneNumber,
          'otp': otp,
          'purpose': purpose,
        }),
      );

      debugPrint('<-- [${response.statusCode}] verify-otp: ${response.body}');
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      debugPrint('Error verifikasiOtp: $e');
      return false;
    }
  }

  static Future<bool> kirimUlangOtp(String phoneNumber, String purpose) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/mitra/register-phone'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({'phone': phoneNumber, 'purpose': purpose}),
      );

      debugPrint(
        '<-- [${response.statusCode}] kirimUlangOtp: ${response.body}',
      );
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      debugPrint('Error kirimUlangOtp: $e');
      return false;
    }
  }

  static const Map<String, String> _jsonHeaders = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  static Future<bool> registerPhonePembeli({
    required String name,
    required String namaPengguna,
    required String phone,
    String? password,
  }) async {
    lastErrorMessage = null;
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/register-phone'),
        headers: _jsonHeaders,
        body: jsonEncode({
          'name': name,
          'nama_pengguna': namaPengguna.trim().toLowerCase(),
          'phone': phone,
          if (password != null && password.isNotEmpty) 'password': password,
        }),
      );
      debugPrint('<-- [${response.statusCode}] register-phone: ${response.body}');
      if (response.statusCode == 200 || response.statusCode == 201) return true;
      lastErrorMessage = _pesanError(response);
      return false;
    } catch (e) {
      debugPrint('Error registerPhonePembeli: $e');
      lastErrorMessage = 'Gagal terhubung ke server. Pastikan backend aktif.';
      return false;
    }
  }

  static Future<Map<String, dynamic>> verifikasiOtpPembeli(
    String phone,
    String code,
    String purpose,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/verify-otp'),
        headers: _jsonHeaders,
        body: jsonEncode({'phone': phone, 'code': code, 'purpose': purpose}),
      );
      debugPrint('<-- [${response.statusCode}] auth/verify-otp: ${response.body}');
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        return {
          'ok': true,
          'data': data,
          'message': (data is Map ? data['message'] : null) ?? 'Berhasil',
        };
      }
      return {'ok': false, 'message': _pesanError(response)};
    } catch (e) {
      debugPrint('Error verifikasiOtpPembeli: $e');
      return {
        'ok': false,
        'message': 'Gagal terhubung ke server. Pastikan backend aktif.',
      };
    }
  }

  static Future<bool> kirimUlangOtpPembeli(String phone, String purpose) async {
    lastErrorMessage = null;
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/resend-otp'),
        headers: _jsonHeaders,
        body: jsonEncode({'phone': phone, 'purpose': purpose}),
      );
      debugPrint('<-- [${response.statusCode}] auth/resend-otp: ${response.body}');
      if (response.statusCode == 200 || response.statusCode == 201) return true;
      lastErrorMessage = _pesanError(response);
      return false;
    } catch (e) {
      debugPrint('Error kirimUlangOtpPembeli: $e');
      lastErrorMessage = 'Gagal terhubung ke server. Pastikan backend aktif.';
      return false;
    }
  }

  static Future<Map<String, dynamic>> loginPembeli(
    String identifier,
    String password,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/login'),
        headers: _jsonHeaders,
        body: jsonEncode({'identifier': identifier, 'password': password}),
      );
      debugPrint('<-- [${response.statusCode}] login: ${response.body}');
      final data = jsonDecode(response.body);
      if (response.statusCode == 200 || response.statusCode == 201) {
        return {'ok': true, 'data': data, 'message': 'Login berhasil'};
      }
      return {'ok': false, 'message': _pesanError(response)};
    } catch (e) {
      debugPrint('Error loginPembeli: $e');
      return {
        'ok': false,
        'message': 'Gagal terhubung ke server. Pastikan backend aktif.',
      };
    }
  }
}