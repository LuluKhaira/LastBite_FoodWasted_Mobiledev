import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:lastbite_foodwasted_mobiledev/features/pelanggan/peta/model_toko_peta.dart';
import 'package:lastbite_foodwasted_mobiledev/services/osm_service.dart';

void main() {
  group('OsmService & TokoPeta', () {
    test('Haversine menghitung jarak meter secara akurat', () {
      const a = LatLng(1.1300, 104.0500);
      const b = LatLng(1.1342, 104.0478);
      final meter = OsmService.haversineMeter(a, b);
      expect(meter, inInclusiveRange(500, 560));
      expect(OsmService.formatJarak(meter), '$meter m');
      expect(OsmService.formatJarak(1230), '1,2 km');
      expect(OsmService.formatJarak(1500), '1,5 km');
      expect(OsmService.estimasiJalanMenit(527), 8);
    });

    test('OsmSearchPlace parsing Nominatim JSON berjalan baik', () {
      final place = OsmSearchPlace.fromJson({
        'display_name': 'Mega Mall Batam Centre, Jl. Engku Putri, Teluk Tering, Batam',
        'lat': '1.12945',
        'lon': '104.05312',
      });
      expect(place.lat, closeTo(1.12945, 0.0001));
      expect(place.lng, closeTo(104.05312, 0.0001));
      expect(place.shortName, 'Mega Mall Batam Centre, Jl. Engku Putri, Teluk Tering');
    });

    test('TokoPeta parsing dan konversi ke BahanItem mempertahankan data penting', () {
      final toko = TokoPeta.fromJson({
        'id_mitra': 22,
        'nama_usaha': 'Dapur Nusa Catering',
        'inisial': 'DN',
        'alamat': 'Jl. Ahmad Yani, Batam Kota',
        'latitude': 1.1342,
        'longitude': 104.0478,
        'jarak_km': 0.53,
        'jarak_meter': 527,
        'estimasi_jalan_menit': 8,
        'rating': 4.8,
        'jumlah_produk_aktif': 1,
        'total_stok': 2,
        'cepat_habis': true,
        'produk_aktif': [
          {
            'id': 20,
            'nama': 'Nasi Ayam Hemat',
            'kategori': 'Siap Santap',
            'tipe': 'dimakan',
            'harga': 10000,
            'harga_asli': 25000,
            'stok': 2,
            'kuota': 10,
            'satuan': '/paket',
            'waktu': '16:00 - 20:00 WIB',
            'batas_ambil': 'Batas 20:00 WIB',
            'cepat_habis': true,
            'rating': 4.8,
            'skema_harga': 'diskon',
          },
        ],
      });

      expect(toko.cepatHabis, isTrue);
      expect(toko.produkUnggulan?.nama, 'Nasi Ayam Hemat');
      expect(toko.produkUnggulan?.diskonPersen, 60);
      expect(toko.produkUnggulan?.batasAmbil, 'Batas 20:00 WIB');
      final bahanList = toko.toBahanItems();
      expect(bahanList.length, 1);
      expect(bahanList.first.penjual, 'Dapur Nusa Catering');
    });

    test('OsmNearbySuggestion memformat label jarak dengan benar', () {
      const s = OsmNearbySuggestion(
        nama: 'Batam Center',
        alamat: 'Jl. Ahmad Yani, Batam Kota',
        latLng: LatLng(1.1300, 104.0500),
        jarakMeter: 45,
      );
      expect(s.jarakLabel, '45 m');

      const sKm = OsmNearbySuggestion(
        nama: 'Mega Mall',
        alamat: 'Teluk Tering',
        latLng: LatLng(1.1295, 104.0531),
        jarakMeter: 1350,
      );
      expect(sKm.jarakLabel, '1,4 km');
    });
  });
}
