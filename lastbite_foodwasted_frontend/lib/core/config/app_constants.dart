/// Konstanta global untuk pembatasan upload gambar di seluruh aplikasi LastBite.
class AppConstants {
  AppConstants._();

  static const int maxImageSizeBytes = 2 * 1024 * 1024; // 2 MB (2048 KB)
  static const int imageQuality = 80;
  static const double maxImageWidth = 1280;
  static const double maxImageHeight = 1280;

  static const Set<String> allowedImageExtensions = {
    'jpg',
    'jpeg',
    'png',
    'webp',
  };

  static const String maxImageErrorMessage =
      'Ukuran foto maksimal 2 MB. Silakan pilih foto yang lebih kecil.';
  static const String invalidImageFormatMessage =
      'Format foto harus jpg, jpeg, png, atau webp.';
}
