import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lastbite_foodwasted_mobiledev/core/theme/app_colors.dart';

/// Komponen UI bersama untuk Splash, Welcome, Masuk, dan Daftar.
class AuthUI {
  static const Color textSoft = Color(0xFF6B6B6B);

  /// Pembesaran logo. File lastbite_logo.png punya banyak area transparan,
  /// jadi gambarnya di-zoom agar logo terlihat besar.
  /// Kalau PNG sudah dipotong rapat (crop), ubah jadi 1.0.
  static const double logoZoom = 3.2;

  /// Oranye lebih gelap (turunan AppColors.orange) agar teks link terbaca di atas putih.
  static Color get orangeText =>
      HSLColor.fromColor(AppColors.orange).withLightness(0.36).toColor();
}

/// Transisi halaman: fade halus (elemen di dalamnya punya animasi sendiri).
Route<T> authRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 650),
    reverseTransitionDuration: const Duration(milliseconds: 350),
    pageBuilder: (_, __, ___) => page,
    transitionsBuilder: (_, anim, __, child) => FadeTransition(
      opacity: anim.drive(CurveTween(curve: Curves.easeOutCubic)),
      child: child,
    ),
  );
}

void authSnack(BuildContext context, String msg, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(msg, style: AppColors.body(color: Colors.white)),
        backgroundColor: error ? AppColors.merah : AppColors.textDark,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
}

String? authValidasiId(String? v) => authValidasiNamaPenggunaAtauHp(v);

String? authValidasiNamaPengguna(String? v) {
  final t = (v ?? '').trim();
  if (t.isEmpty) return 'Nama pengguna wajib diisi';
  if (t.length < 3) return 'Nama pengguna minimal 3 karakter';
  if (t.length > 8) return 'Nama pengguna maksimal 8 karakter';
  if (!RegExp(r'^[A-Za-z0-9_]+$').hasMatch(t)) {
    return 'Hanya huruf, angka, dan garis bawah (_)';
  }
  return null;
}

String? authValidasiHp(String? v) {
  final t = (v ?? '').trim();
  if (t.isEmpty) return 'Nomor HP wajib diisi';
  final digit = t.replaceAll(RegExp(r'[^0-9]'), '');
  if (digit.length < 9 || digit.length > 15) {
    return 'Masukkan nomor HP Indonesia yang valid';
  }
  if (!digit.startsWith('08') &&
      !digit.startsWith('628') &&
      !digit.startsWith('8')) {
    return 'Gunakan format 08... atau 628...';
  }
  return null;
}

String? authValidasiNamaPenggunaAtauHp(String? v) {
  final t = (v ?? '').trim();
  if (t.isEmpty) return 'Nama pengguna atau nomor HP wajib diisi';
  if (t.contains('@')) {
    return 'Gunakan nama pengguna (maks. 8 karakter) atau nomor HP';
  }
  if (RegExp(r'^[0-9+\-\s]+$').hasMatch(t)) {
    final digit = t.replaceAll(RegExp(r'[^0-9]'), '');
    return digit.length >= 9 ? null : 'Masukkan nomor HP yang valid';
  }
  return authValidasiNamaPengguna(t);
}

/// Logo LastBite (polos, tanpa wadah). Hero membuatnya berpindah mulus antar halaman.
/// [width] menentukan ukuran kanvas gambar, [zoom] memperbesar tampilan logo
/// tanpa mengubah tata letak di sekitarnya.
class LastBiteLogo extends StatelessWidget {
  final double width;
  final double zoom;
  final bool hero;

  const LastBiteLogo({
    super.key,
    required this.width,
    this.zoom = AuthUI.logoZoom,
    this.hero = true,
  });

  @override
  Widget build(BuildContext context) {
    final gambar = Transform.scale(
      scale: zoom,
      child: Image.asset(
        'assets/images/lastbite_logo.png',
        width: width,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        errorBuilder: (_, __, ___) => Icon(
          Icons.eco_rounded,
          size: width * 0.5,
          color: AppColors.primary,
        ),
      ),
    );
    return hero ? Hero(tag: 'lastbite_logo', child: gambar) : gambar;
  }
}

/// Muncul bertahap (fade + geser naik) pada rentang [begin, end] dari sebuah animasi.
class AuthReveal extends StatelessWidget {
  final Animation<double> animation;
  final double begin;
  final double end;
  final Offset offset;
  final Widget child;

  const AuthReveal({
    super.key,
    required this.animation,
    required this.begin,
    required this.end,
    required this.child,
    this.offset = const Offset(0, 0.25),
  });

  @override
  Widget build(BuildContext context) {
    final curved = animation.drive(
      CurveTween(curve: Interval(begin, end, curve: Curves.easeOutCubic)),
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: curved.drive(Tween<Offset>(begin: offset, end: Offset.zero)),
        child: child,
      ),
    );
  }
}

/// Kerangka Masuk/Daftar/Lupa Sandi: header segar bersih dan kartu putih rapi.
class AuthShell extends StatefulWidget {
  final String title;
  final String subtitle;
  final String? badgeText;
  final IconData? headerIcon;
  final GlobalKey<FormState>? formKey;
  final List<Widget> children;

  const AuthShell({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
    this.badgeText,
    this.headerIcon,
    this.formKey,
  });

  @override
  State<AuthShell> createState() => _AuthShellState();
}

class _AuthShellState extends State<AuthShell>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 950),
  )..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _bola(double size, Color color) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      );

  List<Widget> _isi() {
    return List.generate(widget.children.length, (i) {
      final b = (0.2 + i * 0.045).clamp(0.0, 0.65).toDouble();
      final e = (b + 0.35).clamp(0.0, 1.0).toDouble();
      return AuthReveal(
        animation: _c,
        begin: b,
        end: e,
        child: widget.children[i],
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final kartu = _c.drive(
      CurveTween(curve: const Interval(0.12, 0.72, curve: Curves.easeOutCubic)),
    );
    final bawah = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: AppColors.primary,
      body: Stack(
        children: [
          Container(
            height: 300,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFA7D345),
                  AppColors.primary,
                  Color(0xFF81B02C),
                ],
              ),
            ),
          ),
          Positioned(
            top: -55,
            right: -40,
            child: _bola(185, Colors.white.withValues(alpha: 0.16)),
          ),
          Positioned(
            top: 24,
            right: 26,
            child: _bola(14, AppColors.orange.withValues(alpha: 0.55)),
          ),
          Positioned(
            top: 90,
            left: -55,
            child: _bola(110, AppColors.orange.withValues(alpha: 0.13)),
          ),
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                  child: Row(
                    children: [
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => Navigator.maybePop(context),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.48),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.6),
                            ),
                          ),
                          child: const Icon(
                            Icons.arrow_back_ios_new_rounded,
                            size: 17,
                            color: AppColors.textDark,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.52),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.65),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              widget.headerIcon ?? Icons.eco_rounded,
                              size: 15,
                              color: AppColors.zaitun,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              widget.badgeText ?? 'LastBite',
                              style: AppColors.body(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: AuthReveal(
                    animation: _c,
                    begin: 0,
                    end: 0.45,
                    child: SizedBox(
                      width: double.infinity,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.title,
                            style: AppColors.heading(
                              fontSize: 30,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            widget.subtitle,
                            style: AppColors.body(
                              fontSize: 13.5,
                              height: 1.48,
                              color: AppColors.textDark.withValues(alpha: 0.82),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Expanded(
                  child: SlideTransition(
                    position: kartu.drive(
                      Tween<Offset>(
                        begin: const Offset(0, 0.16),
                        end: Offset.zero,
                      ),
                    ),
                    child: FadeTransition(
                      opacity: kartu,
                      child: Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFCFDF9),
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(34),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.06),
                              blurRadius: 20,
                              offset: const Offset(0, -4),
                            ),
                          ],
                        ),
                        child: SingleChildScrollView(
                          padding: EdgeInsets.fromLTRB(24, 16, 24, 24 + bawah),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 460),
                              child: Form(
                                key: widget.formKey,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Center(
                                      child: Container(
                                        width: 40,
                                        height: 4,
                                        margin:
                                            const EdgeInsets.only(bottom: 22),
                                        decoration: BoxDecoration(
                                          color: AppColors.hijauMuda,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      ),
                                    ),
                                    ..._isi(),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class AuthField extends StatefulWidget {
  final TextEditingController controller;
  final String? label;
  final String hint;
  final IconData icon;
  final bool password;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final int? maxLength;
  final List<TextInputFormatter>? inputFormatters;
  final String? helperText;
  final String? Function(String?)? validator;

  const AuthField({
    super.key,
    required this.controller,
    this.label,
    required this.hint,
    required this.icon,
    this.password = false,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.maxLength,
    this.inputFormatters,
    this.helperText,
    this.validator,
  });

  @override
  State<AuthField> createState() => _AuthFieldState();
}

class _AuthFieldState extends State<AuthField> {
  bool _sembunyi = true;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: c, width: w),
        );
    final garis = AppColors.textSoft.withValues(alpha: 0.22);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.label != null) ...[
            Padding(
              padding: const EdgeInsets.only(left: 2, bottom: 6),
              child: Text(
                widget.label!,
                style: AppColors.body(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
            ),
          ],
          TextFormField(
            controller: widget.controller,
            obscureText: widget.password && _sembunyi,
            keyboardType: widget.keyboardType,
            textInputAction: widget.textInputAction,
            textCapitalization: widget.textCapitalization,
            maxLength: widget.maxLength,
            inputFormatters: widget.inputFormatters,
            validator: widget.validator,
            style: AppColors.body(fontSize: 14.5, fontWeight: FontWeight.w700),
            decoration: InputDecoration(
              counterText: '',
              hintText: widget.hint,
              helperText: widget.helperText,
              helperStyle:
                  AppColors.body(fontSize: 11.5, color: AuthUI.textSoft),
              hintStyle: AppColors.body(
                fontSize: 13.5,
                color: AppColors.textSoft.withValues(alpha: 0.85),
              ),
              filled: true,
              fillColor: const Color(0xFFF5F7F1),
              prefixIcon: Icon(widget.icon, size: 20, color: AppColors.zaitun),
              suffixIcon: widget.password
                  ? IconButton(
                      icon: Icon(
                        _sembunyi
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: 20,
                        color: AuthUI.textSoft,
                      ),
                      onPressed: () => setState(() => _sembunyi = !_sembunyi),
                    )
                  : null,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              border: border(garis),
              enabledBorder: border(garis),
              focusedBorder: border(AppColors.zaitun, 1.8),
              errorBorder: border(AppColors.merah),
              focusedErrorBorder: border(AppColors.merah, 1.8),
              errorStyle: AppColors.body(fontSize: 11.5, color: AppColors.merah),
            ),
          ),
        ],
      ),
    );
  }
}

class AuthButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final Color color;
  final IconData? icon;

  /// Warna tulisan dan ikon tombol. Kalau null, memakai warna bawaan (gelap).
  final Color? labelColor;

  const AuthButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.color = AppColors.primary,
    this.icon,
    this.labelColor,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: loading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: labelColor ?? AppColors.textDark,
          disabledBackgroundColor: color.withValues(alpha: 0.6),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        child: loading
            ? SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  color: labelColor ?? AppColors.textDark,
                  strokeWidth: 2.2,
                ),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: labelColor == null
                        ? AppColors.heading(fontSize: 15, letterSpacing: 0.2)
                        : AppColors.heading(fontSize: 15, letterSpacing: 0.2)
                            .copyWith(color: labelColor),
                  ),
                  if (icon != null) ...[
                    const SizedBox(width: 8),
                    Icon(icon, size: 19),
                  ],
                ],
              ),
      ),
    );
  }
}

class AuthSwitchRow extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  const AuthSwitchRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: value
              ? AppColors.hijauMuda.withValues(alpha: 0.55)
              : const Color(0xFFF5F7F1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: value
                ? AppColors.primary.withValues(alpha: 0.6)
                : AppColors.textSoft.withValues(alpha: 0.16),
          ),
        ),
        child: Row(
          children: [
            Icon(
              value
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              size: 22,
              color: value ? AppColors.zaitun : AuthUI.textSoft,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: AppColors.body(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  height: 1.35,
                  color: AppColors.textDark,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AuthBottomLink extends StatelessWidget {
  final String teks;
  final String aksi;
  final VoidCallback onTap;

  const AuthBottomLink({
    super.key,
    required this.teks,
    required this.aksi,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            '$teks ',
            style: AppColors.body(fontSize: 13, color: AuthUI.textSoft),
          ),
          GestureDetector(
            onTap: onTap,
            child: Text(
              aksi,
              style: AppColors.body(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AuthUI.orangeText,
              ).copyWith(decoration: TextDecoration.underline),
            ),
          ),
        ],
      ),
    );
  }
}