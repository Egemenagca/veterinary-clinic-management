import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

class LocationService {
  /// Cihazın konum servislerinin açık olup olmadığını ve uygulamanın
  /// gerekli izinlere sahip olup olmadığını kontrol eder. Eğer her şey
  /// uygunsa mevcut konumu döner.
  static Future<Position?> getCurrentPosition() async {
    bool serviceEnabled;
    LocationPermission permission;

    // 1. Konum servisleri açık mı?
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      // Konum servisleri kapalıysa kullanıcıdan açmasını isteyebiliriz.
      return null;
    }

    // 2. İzin kontrolü
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        // İzin verilmedi
        return null;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      // Kalıcı olarak reddedildi, ayarlardan açması gerek
      return null;
    }

    // 3. Konumu al
    try {
      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
    } catch (e) {
      return null;
    }
  }

  /// İki koordinat (lat, lng) arasındaki mesafeyi KM cinsinden hesaplar
  static double calculateDistanceInKm(
    double startLat,
    double startLng,
    double endLat,
    double endLng,
  ) {
    // Distance sınıfı latlong2 paketinden geliyor
    const distance = Distance();
    final meter = distance.as(
      LengthUnit.Meter,
      LatLng(startLat, startLng),
      LatLng(endLat, endLng),
    );
    return meter / 1000.0;
  }
}
