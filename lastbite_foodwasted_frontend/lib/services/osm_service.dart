import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

/// Layanan OpenStreetMap (Nominatim & OSRM) dan Utilitas Lokasi LastBite.
///
/// CATATAN PRODUKSI:
/// Tile server publik OSM (`tile.openstreetmap.org`), Nominatim publik, dan
/// OSRM demo server memiliki batas rate limit ketat dan tidak ditujukan untuk
/// trafik produksi skala besar. Untuk rilis produksi, disarankan menggunakan
/// tile/routing server self-hosted atau penyedia komersial (MapTiler, Stadia,
/// Geoapify, atau OpenRouteService dengan API key).
class OsmService {
  OsmService._();

  static const LatLng batamCenter = LatLng(1.1300, 104.0500);

  /// User-Agent resmi sesuai Nominatim Usage Policy (wajib identifikasi aplikasi).
  static const Map<String, String> _osmHeaders = {
    'User-Agent': 'LastBite-FoodWasteApp/1.0 (https://lastbite.id; support@lastbite.id)',
    'Accept': 'application/json',
    'Accept-Language': 'id,en;q=0.8',
  };

  static const Duration _nominatimMinInterval = Duration(milliseconds: 1100);
  static DateTime? _lastNominatimRequest;

  static final Map<String, List<OsmSearchPlace>> _searchCache = {};
  static final Map<String, String> _reverseCache = {};
  static final Map<String, List<OsmNearbySuggestion>> _reverseSuggestionsCache = {};
  static final Map<String, OsmRouteResult> _routeCache = {};

  /// Memastikan jeda minimal > 1 detik antar request ke Nominatim.
  static Future<void> _tungguRateLimitNominatim() async {
    final now = DateTime.now();
    if (_lastNominatimRequest != null) {
      final elapsed = now.difference(_lastNominatimRequest!);
      if (elapsed < _nominatimMinInterval) {
        await Future.delayed(_nominatimMinInterval - elapsed);
      }
    }
    _lastNominatimRequest = DateTime.now();
  }

  /// Cari alamat menggunakan Nominatim (dengan cache & rate limit 1 req/detik).
  static Future<List<OsmSearchPlace>> searchAddress(String query) async {
    final clean = query.trim();
    if (clean.length < 3) return const [];

    final cacheKey = clean.toLowerCase();
    if (_searchCache.containsKey(cacheKey)) {
      return _searchCache[cacheKey]!;
    }

    await _tungguRateLimitNominatim();

    final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
      'q': clean,
      'format': 'json',
      'limit': '6',
      'addressdetails': '1',
      'countrycodes': 'id',
    });

    final response = await http
        .get(uri, headers: _osmHeaders)
        .timeout(const Duration(seconds: 8));

    if (response.statusCode != 200) {
      throw Exception('Layanan pencarian alamat sedang sibuk (${response.statusCode}).');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! List) return const [];

    final results = decoded
        .map((e) => OsmSearchPlace.fromJson(Map<String, dynamic>.from(e as Map)))
        .where((p) => p.lat != 0.0 || p.lng != 0.0)
        .toList();

    if (_searchCache.length >= 60) {
      _searchCache.remove(_searchCache.keys.first);
    }
    _searchCache[cacheKey] = results;
    return results;
  }

  /// Reverse geocode koordinat ke alamat menggunakan Nominatim (cache 4 desimal ~11m).
  static Future<String?> reverseGeocode(LatLng point) async {
    final key =
        '${point.latitude.toStringAsFixed(4)},${point.longitude.toStringAsFixed(4)}';
    if (_reverseCache.containsKey(key)) {
      return _reverseCache[key];
    }

    try {
      await _tungguRateLimitNominatim();

      final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
        'lat': point.latitude.toStringAsFixed(6),
        'lon': point.longitude.toStringAsFixed(6),
        'format': 'json',
        'addressdetails': '1',
        'zoom': '18',
      });

      final response = await http
          .get(uri, headers: _osmHeaders)
          .timeout(const Duration(seconds: 7));

      if (response.statusCode != 200) return null;

      final decoded = jsonDecode(response.body);
      if (decoded is! Map) return null;

      final address = decoded['address'];
      String? ringkas;
      if (address is Map) {
        final parts = <String>[
          if (address['road'] != null) '${address['road']}',
          if (address['suburb'] != null) '${address['suburb']}',
          if (address['village'] != null) '${address['village']}',
          if (address['city_district'] != null) '${address['city_district']}',
          if (address['city'] != null)
            '${address['city']}'
          else if (address['town'] != null)
            '${address['town']}',
        ].where((s) => s.trim().isNotEmpty).toSet().toList();
        if (parts.isNotEmpty) {
          ringkas = parts.join(', ');
        }
      }

      ringkas ??= decoded['display_name']?.toString();
      if (ringkas != null && ringkas.trim().isNotEmpty) {
        if (_reverseCache.length >= 80) {
          _reverseCache.remove(_reverseCache.keys.first);
        }
        _reverseCache[key] = ringkas;
      }
      return ringkas;
    } catch (_) {
      return null;
    }
  }

  /// Menghasilkan daftar saran alamat terdekat untuk titik peta (Nominatim reverse + cache).
  static Future<List<OsmNearbySuggestion>> reverseSuggestions(LatLng point) async {
    final key =
        '${point.latitude.toStringAsFixed(4)},${point.longitude.toStringAsFixed(4)}';
    if (_reverseSuggestionsCache.containsKey(key)) {
      return _reverseSuggestionsCache[key]!;
    }

    final fallback = <OsmNearbySuggestion>[
      OsmNearbySuggestion(
        nama: 'Titik Peta Dipilih',
        alamat:
            '${point.latitude.toStringAsFixed(5)}, ${point.longitude.toStringAsFixed(5)}',
        latLng: point,
        jarakMeter: 0,
      ),
    ];

    try {
      await _tungguRateLimitNominatim();

      final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
        'lat': point.latitude.toStringAsFixed(6),
        'lon': point.longitude.toStringAsFixed(6),
        'format': 'json',
        'addressdetails': '1',
        'namedetails': '1',
        'zoom': '18',
      });

      final response = await http
          .get(uri, headers: _osmHeaders)
          .timeout(const Duration(seconds: 7));

      if (response.statusCode != 200) return fallback;

      final decoded = jsonDecode(response.body);
      if (decoded is! Map) return fallback;

      final display = (decoded['display_name'] ?? '').toString().trim();
      final rawAddr = decoded['address'];
      final addr = rawAddr is Map ? rawAddr : const <dynamic, dynamic>{};

      final road = '${addr['road'] ?? addr['pedestrian'] ?? ''}'.trim();
      final house = '${addr['house_number'] ?? ''}'.trim();
      final placeName = '${decoded['name'] ?? ''}'.trim();
      final area =
          '${addr['suburb'] ?? addr['village'] ?? addr['neighbourhood'] ?? addr['city_district'] ?? ''}'
              .trim();
      final city =
          '${addr['city'] ?? addr['town'] ?? addr['county'] ?? ''}'.trim();

      final exactName = placeName.isNotEmpty
          ? placeName
          : (road.isNotEmpty
              ? (house.isNotEmpty ? '$road No. $house' : road)
              : (area.isNotEmpty ? area : 'Titik Peta Dipilih'));

      final exactParts = <String>[
        if (road.isNotEmpty) road,
        if (area.isNotEmpty) area,
        if (city.isNotEmpty) city,
      ].where((s) => s.isNotEmpty).toSet().toList();
      final exactAlamat = exactParts.isNotEmpty
          ? exactParts.join(', ')
          : (display.isNotEmpty ? display : fallback.first.alamat);

      final resultLat = double.tryParse('${decoded['lat']}') ?? point.latitude;
      final resultLng = double.tryParse('${decoded['lon']}') ?? point.longitude;
      final resultLatLng = LatLng(resultLat, resultLng);
      final meter = haversineMeter(point, resultLatLng);

      final list = <OsmNearbySuggestion>[
        OsmNearbySuggestion(
          nama: exactName,
          alamat: exactAlamat,
          latLng: point,
          jarakMeter: 0,
        ),
      ];

      if (display.isNotEmpty &&
          area.isNotEmpty &&
          area.toLowerCase() != exactName.toLowerCase()) {
        list.add(
          OsmNearbySuggestion(
            nama: area,
            alamat: city.isNotEmpty ? '$area, $city' : display,
            latLng: resultLatLng,
            jarakMeter: meter > 0 ? meter : 25,
          ),
        );
      }

      if (_reverseSuggestionsCache.length >= 60) {
        _reverseSuggestionsCache.remove(_reverseSuggestionsCache.keys.first);
      }
      _reverseSuggestionsCache[key] = list;
      return list;
    } catch (_) {
      return fallback;
    }
  }

  /// Mengambil rute jalan kaki dari OSRM (`routed-foot` utama, fallback estimasi).
  static Future<OsmRouteResult> getWalkingRoute(LatLng from, LatLng to) async {
    final key =
        '${from.latitude.toStringAsFixed(4)},${from.longitude.toStringAsFixed(4)}->'
        '${to.latitude.toStringAsFixed(4)},${to.longitude.toStringAsFixed(4)}';
    if (_routeCache.containsKey(key)) {
      return _routeCache[key]!;
    }

    final coords =
        '${from.longitude.toStringAsFixed(6)},${from.latitude.toStringAsFixed(6)};'
        '${to.longitude.toStringAsFixed(6)},${to.latitude.toStringAsFixed(6)}';

    // 1. Server OSRM khusus profil jalan kaki (routed-foot)
    try {
      final uri = Uri.parse(
        'https://routing.openstreetmap.de/routed-foot/route/v1/foot/$coords'
        '?overview=full&geometries=geojson',
      );
      final parsed = await _fetchOsrm(uri, adjustWalkingSpeed: false);
      if (parsed != null) {
        _simpanCacheRute(key, parsed);
        return parsed;
      }
    } catch (_) {}

    // 2. Fallback server demo OSRM (kecepatan dinormalisasi ke kecepatan jalan kaki ~4.5 km/jam)
    try {
      final uri = Uri.parse(
        'https://router.project-osrm.org/route/v1/foot/$coords'
        '?overview=full&geometries=geojson',
      );
      final parsed = await _fetchOsrm(uri, adjustWalkingSpeed: true);
      if (parsed != null) {
        _simpanCacheRute(key, parsed);
        return parsed;
      }
    } catch (_) {}

    // 3. Fallback garis lurus Haversine jika OSRM gagal / offline
    final distMeter = haversineMeter(from, to);
    return OsmRouteResult(
      points: [from, to],
      distanceMeters: distMeter.toDouble(),
      durationSeconds: (distMeter / 1.25).clamp(60, 86400).toDouble(),
      isFallbackStraightLine: true,
    );
  }

  static void _simpanCacheRute(String key, OsmRouteResult value) {
    if (_routeCache.length >= 60) {
      _routeCache.remove(_routeCache.keys.first);
    }
    _routeCache[key] = value;
  }

  static Future<OsmRouteResult?> _fetchOsrm(
    Uri uri, {
    required bool adjustWalkingSpeed,
  }) async {
    final res = await http
        .get(uri, headers: _osmHeaders)
        .timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) return null;

    final body = jsonDecode(res.body);
    if (body is! Map || body['code'] != 'Ok') return null;
    final routes = body['routes'];
    if (routes is! List || routes.isEmpty) return null;

    final route = Map<String, dynamic>.from(routes.first as Map);
    final geometry = route['geometry'];
    if (geometry is! Map || geometry['coordinates'] is! List) return null;

    final rawCoords = geometry['coordinates'] as List;
    final points = <LatLng>[];
    for (final c in rawCoords) {
      if (c is List && c.length >= 2) {
        final lng = (c[0] as num).toDouble();
        final lat = (c[1] as num).toDouble();
        points.add(LatLng(lat, lng));
      }
    }
    if (points.length < 2) return null;

    final distance = (route['distance'] as num?)?.toDouble() ?? 0.0;
    double duration = (route['duration'] as num?)?.toDouble() ?? 0.0;
    if (adjustWalkingSpeed || duration <= 0) {
      // 4.5 km/jam = 1.25 meter/detik
      duration = distance / 1.25;
    }

    return OsmRouteResult(
      points: points,
      distanceMeters: distance,
      durationSeconds: duration,
      isFallbackStraightLine: false,
    );
  }

  /// Ambil lokasi GPS perangkat dengan penanganan izin dan timeout yang ramah.
  static Future<GpsFetchResult> getCurrentLocation({
    bool requestPermission = true,
  }) async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const GpsFetchResult(
          status: GpsStatus.serviceDisabled,
          message: 'GPS perangkat sedang mati. Aktifkan layanan lokasi untuk hasil akurat.',
        );
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied && requestPermission) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        return const GpsFetchResult(
          status: GpsStatus.permissionDenied,
          message: 'Izin lokasi ditolak. Menampilkan area default Batam Center.',
        );
      }

      if (permission == LocationPermission.deniedForever) {
        return const GpsFetchResult(
          status: GpsStatus.permissionDeniedForever,
          message:
              'Izin lokasi ditolak permanen. Buka Pengaturan aplikasi untuk mengaktifkannya.',
        );
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );

      return GpsFetchResult(
        status: GpsStatus.success,
        position: LatLng(pos.latitude, pos.longitude),
      );
    } on TimeoutException {
      return const GpsFetchResult(
        status: GpsStatus.timeout,
        message: 'Pencarian sinyal GPS terlalu lama. Coba pindah ke area terbuka.',
      );
    } catch (_) {
      return const GpsFetchResult(
        status: GpsStatus.error,
        message: 'Gagal membaca GPS. Menampilkan area default Batam Center.',
      );
    }
  }

  /// Jarak Haversine dalam meter.
  static int haversineMeter(LatLng a, LatLng b) {
    const double r = 6371000;
    final dLat = _degToRad(b.latitude - a.latitude);
    final dLng = _degToRad(b.longitude - a.longitude);
    final sinLat = math.sin(dLat / 2);
    final sinLng = math.sin(dLng / 2);
    final h = sinLat * sinLat +
        math.cos(_degToRad(a.latitude)) *
            math.cos(_degToRad(b.latitude)) *
            sinLng *
            sinLng;
    return (2 * r * math.asin(math.sqrt(h))).round();
  }

  static double _degToRad(double deg) => deg * (math.pi / 180.0);

  static String formatJarak(int meter) {
    if (meter < 1000) return '$meter m';
    final km = meter / 1000.0;
    return '${km.toStringAsFixed(1).replaceAll('.', ',')} km';
  }

  static int estimasiJalanMenit(int meter) => math.max(1, (meter / 75).ceil());

  static String formatDurasiJalan(int detik) {
    final menit = math.max(1, (detik / 60).round());
    if (menit < 60) return '$menit mnt jalan kaki';
    final jam = menit ~/ 60;
    final sisa = menit % 60;
    return sisa == 0 ? '$jam jam jalan kaki' : '$jam jam $sisa mnt';
  }

  /// Membuka aplikasi peta eksternal (geo intent -> Google Maps walking -> OSM).
  static Future<bool> openExternalMaps(LatLng target, {String? label}) async {
    final lat = target.latitude.toStringAsFixed(6);
    final lng = target.longitude.toStringAsFixed(6);
    final encodedLabel = Uri.encodeComponent(label ?? 'Lokasi Toko LastBite');

    final candidates = <Uri>[
      Uri.parse('geo:$lat,$lng?q=$lat,$lng($encodedLabel)'),
      Uri.parse(
        'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=walking',
      ),
      Uri.parse(
        'https://www.openstreetmap.org/directions?to=$lat%2C$lng#map=17/$lat/$lng',
      ),
    ];

    for (final uri in candidates) {
      try {
        if (await canLaunchUrl(uri)) {
          final launched = await launchUrl(
            uri,
            mode: LaunchMode.externalApplication,
          );
          if (launched) return true;
        }
      } catch (_) {}
    }
    return false;
  }
}

class OsmSearchPlace {
  final String displayName;
  final String shortName;
  final double lat;
  final double lng;

  const OsmSearchPlace({
    required this.displayName,
    required this.shortName,
    required this.lat,
    required this.lng,
  });

  LatLng get latLng => LatLng(lat, lng);

  factory OsmSearchPlace.fromJson(Map<String, dynamic> json) {
    final display = (json['display_name'] ?? '').toString();
    final parts = display.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    final ringkas = parts.take(3).join(', ');
    return OsmSearchPlace(
      displayName: display,
      shortName: ringkas.isNotEmpty ? ringkas : display,
      lat: double.tryParse('${json['lat']}') ?? 0.0,
      lng: double.tryParse('${json['lon']}') ?? 0.0,
    );
  }
}

class OsmNearbySuggestion {
  final String nama;
  final String alamat;
  final LatLng latLng;
  final int jarakMeter;

  const OsmNearbySuggestion({
    required this.nama,
    required this.alamat,
    required this.latLng,
    required this.jarakMeter,
  });

  String get jarakLabel => OsmService.formatJarak(jarakMeter);
}

class OsmRouteResult {
  final List<LatLng> points;
  final double distanceMeters;
  final double durationSeconds;
  final bool isFallbackStraightLine;

  const OsmRouteResult({
    required this.points,
    required this.distanceMeters,
    required this.durationSeconds,
    required this.isFallbackStraightLine,
  });
}

enum GpsStatus {
  success,
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  timeout,
  error,
}

class GpsFetchResult {
  final GpsStatus status;
  final LatLng? position;
  final String? message;

  const GpsFetchResult({
    required this.status,
    this.position,
    this.message,
  });

  bool get isOk => status == GpsStatus.success && position != null;
}
