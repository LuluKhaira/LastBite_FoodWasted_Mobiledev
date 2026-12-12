import 'package:flutter/material.dart';
import '../../../../core/config/api_config.dart';
import '../../../../core/tema/tema_lb.dart';

/// Gambar network dengan resolusi otomatis URL API, placeholder, fade-in halus & fallback.
class LbNetImage extends StatelessWidget {
  final String url;
  final IconData fallbackIcon;
  final BoxFit fit;

  const LbNetImage({
    super.key,
    required this.url,
    this.fallbackIcon = Icons.image_outlined,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedUrl = ApiConfig.resolveImageUrl(url);

    Widget fallbackBox() => Container(
          color: LbColors.sageLight,
          alignment: Alignment.center,
          child: Icon(fallbackIcon, color: LbColors.sageDeep, size: 30),
        );

    if (resolvedUrl.isEmpty) {
      return fallbackBox();
    }

    if (resolvedUrl.startsWith('assets/')) {
      return Image.asset(
        resolvedUrl,
        fit: fit,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, __, ___) => fallbackBox(),
      );
    }

    return Image.network(
      resolvedUrl,
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      frameBuilder: (context, child, frame, sync) {
        if (sync) return child;
        return AnimatedOpacity(
          opacity: frame == null ? 0 : 1,
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOut,
          child: child,
        );
      },
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return Container(color: LbColors.sageLight);
      },
      errorBuilder: (context, error, stack) {
        debugPrint('[LbNetImage] Gagal memuat gambar: $resolvedUrl | Error: $error');
        return fallbackBox();
      },
    );
  }
}

/// Avatar toko berbentuk lingkaran: menampilkan foto profil toko dari backend,
/// atau inisial toko sebagai cadangan bila belum ada foto / gagal dimuat.
class LbAvatarToko extends StatelessWidget {
  final String? fotoUrl;
  final String inisial;
  final double size;
  final Color backgroundColor;
  final Color textColor;
  final double fontSize;
  final Border? border;

  const LbAvatarToko({
    super.key,
    this.fotoUrl,
    required this.inisial,
    this.size = 44,
    this.backgroundColor = LbColors.sageLight,
    this.textColor = LbColors.forest,
    this.fontSize = 15,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    final resolved = ApiConfig.resolveImageUrl(fotoUrl);
    final label = inisial.trim().isNotEmpty ? inisial.trim() : 'T';
    Widget fallback() => Center(
          child: Text(
            label,
            style: LbText.heading(
              fontSize,
              weight: FontWeight.w700,
              color: textColor,
            ),
          ),
        );

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor,
        shape: BoxShape.circle,
        border: border,
      ),
      child: ClipOval(
        child: resolved.isEmpty
            ? fallback()
            : Image.network(
                resolved,
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => fallback(),
              ),
      ),
    );
  }
}
