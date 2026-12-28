import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

import '../config/app_constants.dart';

/// Helper terpusat untuk memilih dan memvalidasi gambar sebelum dikirim ke server.
class ImageUploadHelper {
  ImageUploadHelper._();

  static final ImagePicker _picker = ImagePicker();

  /// Validasi ukuran & ekstensi file gambar (untuk File dart:io).
  /// Mengembalikan null jika valid, atau pesan error Bahasa Indonesia.
  static Future<String?> validateImageSize(File file) async {
    final len = await file.length();
    if (len > AppConstants.maxImageSizeBytes) {
      return AppConstants.maxImageErrorMessage;
    }
    return _validateExtension(file.path);
  }

  /// Validasi ukuran & ekstensi untuk XFile (kompatibel Android, iOS, & Web).
  static Future<String?> validateXFile(XFile file) async {
    final len = await file.length();
    if (len > AppConstants.maxImageSizeBytes) {
      return AppConstants.maxImageErrorMessage;
    }
    final nama = file.name.trim().isNotEmpty ? file.name : file.path;
    return _validateExtension(nama);
  }

  /// Validasi ukuran & ekstensi untuk byte array sebelum multipart request dikirim.
  static String? validateBytes(Uint8List bytes, {String? fileName}) {
    if (bytes.lengthInBytes > AppConstants.maxImageSizeBytes) {
      return AppConstants.maxImageErrorMessage;
    }
    if (fileName != null && fileName.trim().isNotEmpty) {
      return _validateExtension(fileName);
    }
    return null;
  }

  static String? _validateExtension(String pathOrName) {
    final clean = pathOrName.trim().toLowerCase();
    final dot = clean.lastIndexOf('.');
    if (dot == -1 || dot == clean.length - 1) {
      return null; // File sementara picker tanpa ekstensi dicek via bytes/server
    }
    final ext = clean.substring(dot + 1);
    if (!AppConstants.allowedImageExtensions.contains(ext)) {
      return AppConstants.invalidImageFormatMessage;
    }
    return null;
  }

  /// Memilih gambar lewat ImagePicker dengan kompresi (quality 80, max 1280x1280)
  /// lalu memvalidasi ukuran (<= 2 MB) dan format gambar secara terpusat.
  static Future<XFile?> pickValidatedImage({
    required ImageSource source,
    void Function(String message)? onError,
  }) async {
    XFile? picked;
    try {
      picked = await _picker.pickImage(
        source: source,
        imageQuality: AppConstants.imageQuality,
        maxWidth: AppConstants.maxImageWidth,
        maxHeight: AppConstants.maxImageHeight,
      );
    } catch (e) {
      // Fallback bila perangkat/browser menolak parameter resize
      try {
        picked = await _picker.pickImage(
          source: source,
          imageQuality: AppConstants.imageQuality,
        );
      } catch (err) {
        onError?.call(
          source == ImageSource.camera
              ? 'Tidak bisa membuka kamera. Pastikan izin kamera aktif atau pilih dari galeri.'
              : 'Tidak bisa membuka galeri foto. Pastikan izin penyimpanan/foto diizinkan.',
        );
        return null;
      }
    }

    if (picked == null) return null;

    final err = await validateXFile(picked);
    if (err != null) {
      onError?.call(err);
      return null;
    }
    return picked;
  }

  /// Terjemahkan respons HTTP error 413 / 422 menjadi pesan ramah Bahasa Indonesia.
  static String friendlyUploadError(int statusCode, String rawBody) {
    if (statusCode == 413) {
      return AppConstants.maxImageErrorMessage;
    }
    try {
      final b = jsonDecode(rawBody);
      if (b is Map) {
        final errs = b['errors'];
        if (errs is Map && errs.isNotEmpty) {
          final first = errs.values.first;
          if (first is List && first.isNotEmpty) {
            return '${first.first}';
          }
        }
        if (b['message'] != null && '${b['message']}'.trim().isNotEmpty) {
          return '${b['message']}';
        }
      }
    } catch (_) {
      if (statusCode >= 500) {
        return 'Server mengalami gangguan saat memproses foto. Coba lagi.';
      }
    }
    if (statusCode == 422) {
      return 'Foto tidak valid. ${AppConstants.maxImageErrorMessage}';
    }
    return 'Terjadi kesalahan (kode $statusCode).';
  }
}
