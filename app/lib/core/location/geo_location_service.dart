import 'dart:async';

import 'package:geolocator/geolocator.dart';

import '../error/failure.dart';
import '../result/result.dart';
import 'location_service.dart';

/// Vraie position de l'appareil.
///
/// Le reste de l'application ne connaît que le contrat [LocationService] :
/// ce fichier est le seul à importer `geolocator`. Les refus et les pannes du
/// téléphone sont traduits en [Failure] ici, à la frontière des données.
class GeoLocationService implements LocationService {
  const GeoLocationService();

  @override
  Future<Result<GeoPosition>> currentPosition() async {
    try {
      final service = await Geolocator.isLocationServiceEnabled();
      if (!service) {
        return const Err(
          ServerFailure('Activez la position de votre téléphone.'),
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return const Err(
          ServerFailure(
            'Autorisez l’accès à votre position dans les réglages.',
          ),
        );
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      return Ok(
        GeoPosition(
          latitude: position.latitude,
          longitude: position.longitude,
          accuracy: position.accuracy.round(),
        ),
      );
    } on TimeoutException {
      return const Err(
        ServerFailure('La position met trop de temps à arriver. Réessayez.'),
      );
    } catch (_) {
      return const Err(
        ServerFailure('Impossible de lire la position du téléphone.'),
      );
    }
  }
}
