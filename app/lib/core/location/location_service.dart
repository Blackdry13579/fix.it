import 'dart:math';

import '../result/result.dart';

/// Une position GPS.
class GeoPosition {
  const GeoPosition({
    required this.latitude,
    required this.longitude,
    required this.accuracy,
  });

  final double latitude;
  final double longitude;

  /// Précision en mètres.
  final int accuracy;
}

/// Contrat : l'app demande « où suis-je ? » sans savoir comment on le sait.
/// En mode connecté, [GeoLocationService] utilise la position de l'appareil.
abstract interface class LocationService {
  Future<Result<GeoPosition>> currentPosition();
}

/// Position inventée au centre du campus (démonstration et tests).
class FakeLocationService implements LocationService {
  FakeLocationService({this.delay = const Duration(milliseconds: 1300)});

  final Duration delay;
  final _random = Random();

  @override
  Future<Result<GeoPosition>> currentPosition() async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    return Ok(
      GeoPosition(
        latitude: 12.3714,
        longitude: -1.5197,
        accuracy: 6 + _random.nextInt(8),
      ),
    );
  }
}
