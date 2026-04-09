import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocationService {
  static const String _defaultCity = "Bukittinggi";
  static const String _prefsKey = "last_known_city";

  static Future<String> getCurrentCity() async {
    String targetCity = _defaultCity;

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) throw Exception('GPS tidak aktif.');

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw Exception('Izin lokasi ditolak.');
        }
      }

      Position position = await Geolocator.getCurrentPosition(
        timeLimit: const Duration(seconds: 7),
      );

      List<Placemark> placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      ).timeout(const Duration(seconds: 7));

      String cityName = placemarks.first.subAdministrativeArea ?? "";
      if (cityName.isNotEmpty) {
        targetCity = cityName
            .replaceAll("Kota ", "")
            .replaceAll("Kabupaten ", "")
            .trim();

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_prefsKey, targetCity);
      }
    } catch (e) {
      final prefs = await SharedPreferences.getInstance();
      final savedCity = prefs.getString(_prefsKey);
      if (savedCity != null && savedCity.isNotEmpty) {
        targetCity = savedCity;
      }
    }

    return targetCity;
  }

  // Tambahkan fungsi ini di dalam class LocationService
  static Future<Map<String, dynamic>> getFullLocationData() async {
    String targetCity = _defaultCity;
    double? lat;
    double? lng;

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) throw Exception('GPS tidak aktif.');

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw Exception('Izin lokasi ditolak.');
        }
      }

      // 1. Ambil Koordinat Asli
      Position position = await Geolocator.getCurrentPosition(
        timeLimit: const Duration(seconds: 7),
      );
      lat = position.latitude;
      lng = position.longitude;

      // 2. Terjemahkan ke Nama Kota
      List<Placemark> placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      ).timeout(const Duration(seconds: 7));

      String cityName = placemarks.first.subAdministrativeArea ?? "";
      if (cityName.isNotEmpty) {
        targetCity = cityName
            .replaceAll("Kota ", "")
            .replaceAll("Kabupaten ", "")
            .trim();
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_prefsKey, targetCity);
      }
    } catch (e) {
      // Jika GPS gagal, ambil riwayat kota terakhir dari memori
      final prefs = await SharedPreferences.getInstance();
      final savedCity = prefs.getString(_prefsKey);
      if (savedCity != null && savedCity.isNotEmpty) {
        targetCity = savedCity;
      }
    }

    // Kembalikan Map berisi Kota dan Koordinatnya (jika ada)
    return {'city': targetCity, 'latitude': lat, 'longitude': lng};
  }
}
