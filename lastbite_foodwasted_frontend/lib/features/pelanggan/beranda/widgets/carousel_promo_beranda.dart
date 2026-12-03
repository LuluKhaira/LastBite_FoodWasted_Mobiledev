import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/komponen/animasi_lb.dart';
import '../../../../core/tema/tema_lb.dart';

class _DataPromo {
  final String badge;
  final IconData badgeIcon;
  final String judul;
  final String subjudul;
  final String teksTombol;
  final String gambarAsset;
  final IconData ikonCadangan;
  final List<Color> gradien;
  final Color warnaBayangan;
  final Color warnaTeksTombol;

  const _DataPromo({
    required this.badge,
    required this.badgeIcon,
    required this.judul,
    required this.subjudul,
    required this.teksTombol,
    required this.gambarAsset,
    required this.ikonCadangan,
    required this.gradien,
    required this.warnaBayangan,
    required this.warnaTeksTombol,
  });
}

/// Carousel promo modern di beranda pelanggan:
/// - PageView dengan viewportFraction 0.90 agar kartu sebelah mengintip
/// - Efek scale + opacity mengikuti posisi geser & parallax gambar bulat kanan
/// - Auto-play tiap 4.5 detik, berhenti sementara saat disentuh/digeser
/// - Indikator titik yang memanjang menjadi pill secara halus
class CarouselPromoBeranda extends StatefulWidget {
  final VoidCallback? onJelajahi;

  const CarouselPromoBeranda({
    super.key,
    this.onJelajahi,
  });

  @override
  State<CarouselPromoBeranda> createState() => _CarouselPromoBerandaState();
}

class _CarouselPromoBerandaState extends State<CarouselPromoBeranda> {
  static const _durasiAutoPlay = Duration(milliseconds: 4500);
  static const _durasiTransisi = Duration(milliseconds: 550);

  static const List<_DataPromo> _daftarSlide = [
    _DataPromo(
      badge: 'Gerakan Penyelamatan',
      badgeIcon: Icons.eco_rounded,
      judul: 'Bantu Kurangi\nFood Waste Hari Ini',
      subjudul: 'Makan enak sambil jaga bumi',
      teksTombol: 'Lihat Toko',
      gambarAsset: 'assets/images/holland_bakery.jpg',
      ikonCadangan: Icons.storefront_rounded,
      gradien: [
        Color(0xFF4CAF50),
        Color(0xFF2E7D32),
        Color(0xFF1B5E20),
      ],
      warnaBayangan: Color(0xFF2E7D32),
      warnaTeksTombol: Color(0xFF1B5E20),
    ),
    _DataPromo(
      badge: '100% Layak Santap',
      badgeIcon: Icons.verified_rounded,
      judul: 'Surplus Makanan\nDiskon Hingga 70%',
      subjudul: 'Segar, higienis, siap dijemput',
      teksTombol: 'Jelajahi',
      gambarAsset: 'assets/images/roti_sisa.jpg',
      ikonCadangan: Icons.bakery_dining_rounded,
      gradien: [
        Color(0xFF56AB2F),
        Color(0xFF388E3C),
        Color(0xFF256029),
      ],
      warnaBayangan: Color(0xFF388E3C),
      warnaTeksTombol: Color(0xFF256029),
    ),
    _DataPromo(
      badge: 'Pakan & Bahan Dapur',
      badgeIcon: Icons.recycling_rounded,
      judul: 'Selamatkan Pakan\nTernak & Bahan Dapur',
      subjudul: 'Dukung peternak & olahan lokal',
      teksTombol: 'Cek Paket',
      gambarAsset: 'assets/images/pakan_ternak.jpg',
      ikonCadangan: Icons.grass_rounded,
      gradien: [
        Color(0xFF43A047),
        Color(0xFF2B7A50),
        Color(0xFF145238),
      ],
      warnaBayangan: Color(0xFF145238),
      warnaTeksTombol: Color(0xFF145238),
    ),
  ];

  late final PageController _pageController;
  int _currentPage = 0;
  Timer? _autoPlayTimer;
  bool _sedangDisentuh = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.90);
    _mulaiAutoPlay();
  }

  void _mulaiAutoPlay() {
    _autoPlayTimer?.cancel();
    if (_sedangDisentuh) return;
    _autoPlayTimer = Timer.periodic(_durasiAutoPlay, (_) {
      if (!mounted || _sedangDisentuh || !_pageController.hasClients) return;
      final nextPage = (_currentPage + 1) % _daftarSlide.length;
      _pageController.animateToPage(
        nextPage,
        duration: _durasiTransisi,
        curve: Curves.easeInOutCubic,
      );
    });
  }

  void _hentiSementara() {
    _sedangDisentuh = true;
    _autoPlayTimer?.cancel();
  }

  void _lanjutLagi() {
    if (!_sedangDisentuh) return;
    _sedangDisentuh = false;
    _mulaiAutoPlay();
  }

  @override
  void dispose() {
    _autoPlayTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 196,
          child: Listener(
            onPointerDown: (_) => _hentiSementara(),
            onPointerUp: (_) => _lanjutLagi(),
            onPointerCancel: (_) => _lanjutLagi(),
            child: NotificationListener<ScrollNotification>(
              onNotification: (notif) {
                if (notif is ScrollStartNotification &&
                    notif.dragDetails != null) {
                  _hentiSementara();
                } else if (notif is ScrollEndNotification) {
                  _lanjutLagi();
                }
                return false;
              },
              child: PageView.builder(
                controller: _pageController,
                itemCount: _daftarSlide.length,
                physics: const BouncingScrollPhysics(),
                onPageChanged: (i) {
                  setState(() => _currentPage = i);
                  if (!_sedangDisentuh) _mulaiAutoPlay();
                },
                itemBuilder: (context, index) {
                  return AnimatedBuilder(
                    animation: _pageController,
                    builder: (context, _) {
                      final posisi = _pageController.hasClients &&
                              _pageController.position.haveDimensions
                          ? (_pageController.page ?? _currentPage.toDouble())
                          : _currentPage.toDouble();
                      final delta = posisi - index;
                      final kedekatan =
                          (1.0 - (delta.abs() * 0.65)).clamp(0.0, 1.0);
                      final skala = 0.92 + (0.08 * kedekatan);
                      final opasitas = 0.68 + (0.32 * kedekatan);

                      return Padding(
                        padding: const EdgeInsets.fromLTRB(4, 4, 4, 14),
                        child: Opacity(
                          opacity: opasitas,
                          child: Transform.scale(
                            scale: skala,
                            alignment: Alignment.center,
                            child: _KartuPromo(
                              data: _daftarSlide[index],
                              parallaxOffset: delta * 26,
                              onTapTombol: widget.onJelajahi,
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 2),
        // Indikator titik animasi pill
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_daftarSlide.length, (i) {
            final aktif = i == _currentPage;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                _pageController.animateToPage(
                  i,
                  duration: _durasiTransisi,
                  curve: Curves.easeInOutCubic,
                );
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3.5, vertical: 4),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOutCubic,
                  width: aktif ? 24 : 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: aktif
                        ? LbColors.sageDeep
                        : LbColors.sageDeep.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _KartuPromo extends StatelessWidget {
  final _DataPromo data;
  final double parallaxOffset;
  final VoidCallback? onTapTombol;

  const _KartuPromo({
    required this.data,
    required this.parallaxOffset,
    this.onTapTombol,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final lebar = constraints.maxWidth;
        final ukuranFoto = (lebar * 0.34).clamp(96.0, 132.0);
        final jarakKananTeks = ukuranFoto - 6;

        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: data.gradien,
            ),
            boxShadow: [
              BoxShadow(
                color: data.warnaBayangan.withValues(alpha: 0.28),
                blurRadius: 16,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              children: [
                // Aksen lingkaran dekoratif lembut
                Positioned(
                  left: -28,
                  bottom: -36,
                  child: Container(
                    width: 112,
                    height: 112,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.07),
                    ),
                  ),
                ),
                Positioned(
                  right: 40,
                  top: -32,
                  child: Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                ),

                // Gambar bulat di kanan dengan efek parallax halus
                Positioned(
                  right: -10,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: Transform.translate(
                      offset: Offset(parallaxOffset, 0),
                      child: Container(
                        width: ukuranFoto,
                        height: ukuranFoto,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.48),
                            width: 3.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.18),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: Image.asset(
                            data.gambarAsset,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              color: Colors.white.withValues(alpha: 0.22),
                              child: Icon(
                                data.ikonCadangan,
                                color: Colors.white,
                                size: ukuranFoto * 0.42,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // Konten teks & tombol CTA di kiri
                Padding(
                  padding: EdgeInsets.fromLTRB(18, 15, jarakKananTeks, 15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Badge atas
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.20),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.34),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              data.badgeIcon,
                              size: 12.5,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                data.badge,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: LbText.body(
                                  10.5,
                                  weight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Judul & subjudul
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            data.judul,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: LbText.heading(
                              lebar < 300 ? 14 : 15.5,
                              weight: FontWeight.w800,
                              color: Colors.white,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            data.subjudul,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: LbText.body(
                              11.5,
                              weight: FontWeight.w500,
                              color: Colors.white.withValues(alpha: 0.90),
                            ),
                          ),
                        ],
                      ),

                      // Tombol putih dengan ikon panah kecil
                      LbTekan(
                        onTap: onTapTombol,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(999),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.12),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                data.teksTombol,
                                style: LbText.heading(
                                  12,
                                  weight: FontWeight.w700,
                                  color: data.warnaTeksTombol,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Icon(
                                Icons.arrow_forward_rounded,
                                size: 14,
                                color: data.warnaTeksTombol,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
