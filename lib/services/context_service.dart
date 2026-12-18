import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart' as geo;
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/diary_entry.dart';
import 'auth_service.dart';

typedef GpsPosition = ({double lat, double lon});
typedef GeocodeResult = ({String name, String? address});

typedef PositionProvider = Future<GpsPosition?> Function();
typedef GeocodeProvider = Future<GeocodeResult?> Function(
  double lat,
  double lon, {
  required bool detailedAddress,
});

enum LocationFetchStatus {
  ok,
  denied,
  deniedForever,
  serviceDisabled,
  timeout,
  unavailable,
}

class LocationFetchResult {
  const LocationFetchResult({required this.status, this.location});

  final LocationFetchStatus status;
  final Location? location;
}

/// GPS, reverse-geocoding, and Open-Meteo weather (opt-in).
///
/// Never logs coordinates or addresses.
class ContextService {
  static const weatherAutoKey = 'weather_auto_enabled';
  static const locationDetailedKey = 'location_detailed_enabled';

  ContextService({
    http.Client? httpClient,
    this._positionProvider,
    this._lastKnownProvider,
    this._geocodeProvider,
    this.auth,
  }) : _http = httpClient ?? http.Client();

  final http.Client _http;
  final PositionProvider? _positionProvider;
  final PositionProvider? _lastKnownProvider;
  final GeocodeProvider? _geocodeProvider;
  final AuthService? auth;

  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  bool get weatherAutoEnabled => _prefs?.getBool(weatherAutoKey) ?? false;

  bool get locationDetailedEnabled =>
      _prefs?.getBool(locationDetailedKey) ?? false;

  Future<void> setWeatherAutoEnabled(bool value) async {
    await init();
    await _prefs!.setBool(weatherAutoKey, value);
  }

  Future<void> setLocationDetailedEnabled(bool value) async {
    await init();
    await _prefs!.setBool(locationDetailedKey, value);
  }

  static double roundCoord(double value) => (value * 100).round() / 100;

  static WeatherCondition conditionFromWmo(int code) {
    if (code == 0 || code == 1) return WeatherCondition.sunny;
    if (code == 2 || code == 3) return WeatherCondition.cloudy;
    if (code == 45 || code == 48) return WeatherCondition.foggy;
    if (code >= 71 && code <= 77) return WeatherCondition.snowy;
    if (code == 85 || code == 86) return WeatherCondition.snowy;
    if (code >= 51 && code <= 67) return WeatherCondition.rainy;
    if (code >= 80 && code <= 82) return WeatherCondition.rainy;
    if (code >= 95 && code <= 99) return WeatherCondition.rainy;
    return WeatherCondition.cloudy;
  }

  static const weatherTimeout = Duration(seconds: 8);
  static const gpsTimeout = Duration(seconds: 14);

  Future<Weather?> fetchWeatherAuto(double lat, double lon) async {
    final rLat = roundCoord(lat);
    final rLon = roundCoord(lon);
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': rLat.toStringAsFixed(2),
      'longitude': rLon.toStringAsFixed(2),
      'current': 'weather_code,temperature_2m',
    });
    try {
      final response = await _http.get(uri).timeout(weatherTimeout);
      if (response.statusCode != 200) return null;
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final current = json['current'] as Map<String, dynamic>?;
      if (current == null) return null;
      final code = (current['weather_code'] as num?)?.toInt() ?? 0;
      final temp = (current['temperature_2m'] as num?)?.round();
      return Weather(
        condition: conditionFromWmo(code),
        temperatureC: temp,
        source: WeatherSource.auto,
      );
    } on TimeoutException {
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<Location?> getCurrentLocation({bool detailedAddress = false}) async {
    final result = await fetchCurrentLocation(detailedAddress: detailedAddress);
    return result.location;
  }

  Future<LocationFetchResult> fetchCurrentLocation({
    bool detailedAddress = false,
  }) async {
    try {
      GpsPosition? pos;
      var status = LocationFetchStatus.ok;
      final injected = _positionProvider;
      if (injected != null) {
        try {
          pos = await injected();
          if (pos == null) status = LocationFetchStatus.unavailable;
        } on TimeoutException {
          pos = await _fallbackLastKnown();
          status = pos == null
              ? LocationFetchStatus.timeout
              : LocationFetchStatus.ok;
        } catch (_) {
          pos = await _fallbackLastKnown();
          status = pos == null
              ? LocationFetchStatus.unavailable
              : LocationFetchStatus.ok;
        }
      } else {
        final device = await _readDevicePosition();
        pos = device.pos;
        status = device.status;
      }
      if (pos == null) {
        return LocationFetchResult(status: status);
      }
      final lat = roundCoord(pos.lat);
      final lon = roundCoord(pos.lon);
      GeocodeResult? geoResult;
      try {
        geoResult = await (_geocodeProvider ?? _defaultGeocode)(
          lat,
          lon,
          detailedAddress: detailedAddress,
        );
      } catch (_) {
        geoResult = null;
      }
      return LocationFetchResult(
        status: LocationFetchStatus.ok,
        location: Location(
          name: geoResult?.name ?? '',
          address: detailedAddress ? geoResult?.address : null,
          latitude: lat,
          longitude: lon,
        ),
      );
    } on TimeoutException {
      return const LocationFetchResult(status: LocationFetchStatus.timeout);
    } catch (_) {
      return const LocationFetchResult(status: LocationFetchStatus.unavailable);
    }
  }

  Future<({GpsPosition? pos, LocationFetchStatus status})>
  _readDevicePosition() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        final authService = auth;
        permission = authService == null
            ? await Geolocator.requestPermission()
            : await authService.runWithLockSuppressed(
                Geolocator.requestPermission,
              );
      }
      if (permission == LocationPermission.denied) {
        return (pos: null, status: LocationFetchStatus.denied);
      }
      if (permission == LocationPermission.deniedForever) {
        return (pos: null, status: LocationFetchStatus.deniedForever);
      }
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        return (pos: null, status: LocationFetchStatus.serviceDisabled);
      }
      final p = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: !kIsWeb && defaultTargetPlatform == TargetPlatform.android
              ? LocationAccuracy.low
              : LocationAccuracy.medium,
          timeLimit: gpsTimeout,
        ),
      );
      return (
        pos: (lat: p.latitude, lon: p.longitude),
        status: LocationFetchStatus.ok,
      );
    } on TimeoutException {
      final last = await _fallbackLastKnown();
      if (last != null) {
        return (pos: last, status: LocationFetchStatus.ok);
      }
      return (pos: null, status: LocationFetchStatus.timeout);
    } catch (_) {
      final last = await _fallbackLastKnown();
      if (last != null) {
        return (pos: last, status: LocationFetchStatus.ok);
      }
      return (pos: null, status: LocationFetchStatus.unavailable);
    }
  }

  Future<GpsPosition?> _fallbackLastKnown() async {
    try {
      final injected = _lastKnownProvider;
      if (injected != null) return await injected();
      if (kIsWeb) return null;
      final last = await Geolocator.getLastKnownPosition();
      if (last == null) return null;
      return (lat: last.latitude, lon: last.longitude);
    } catch (_) {
      return null;
    }
  }

  Future<GeocodeResult?> _defaultGeocode(
    double lat,
    double lon, {
    required bool detailedAddress,
  }) async {
    if (!kIsWeb) {
      try {
        final places = await geo.placemarkFromCoordinates(lat, lon);
        if (places.isNotEmpty) {
          final p = places.first;
          final nameParts = [
            if ((p.subAdministrativeArea ?? '').isNotEmpty)
              p.subAdministrativeArea,
            if ((p.administrativeArea ?? '').isNotEmpty) p.administrativeArea,
            if ((p.country ?? '').isNotEmpty) p.country,
          ];
          final name = nameParts.whereType<String>().join(', ');
          String? address;
          if (detailedAddress) {
            final street = [
              p.street,
              p.subThoroughfare,
              p.thoroughfare,
            ].whereType<String>().where((s) => s.isNotEmpty).join(' ');
            address = street.isEmpty ? p.name : street;
          }
          if (name.isNotEmpty) {
            return (name: name, address: address);
          }
        }
      } catch (_) {}
    }
    return _httpReverseGeocode(lat, lon, detailedAddress: detailedAddress);
  }

  Future<GeocodeResult?> _httpReverseGeocode(
    double lat,
    double lon, {
    required bool detailedAddress,
  }) async {
    final fallback = '${lat.toStringAsFixed(2)}, ${lon.toStringAsFixed(2)}';
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
        'format': 'jsonv2',
        'lat': lat.toString(),
        'lon': lon.toString(),
        'zoom': detailedAddress ? '18' : '10',
      });
      final response = await _http
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(weatherTimeout);
      if (response.statusCode != 200) {
        return (name: fallback, address: null);
      }
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final address = json['address'] as Map<String, dynamic>?;
      final nameParts = [
        address?['city'] ?? address?['town'] ?? address?['village'],
        address?['state'],
        address?['country'],
      ];
      final name = nameParts
          .whereType<String>()
          .where((s) => s.isNotEmpty)
          .join(', ');
      final display = (json['display_name'] as String?) ?? '';
      return (
        name: name.isNotEmpty
            ? name
            : (display.isNotEmpty ? display : fallback),
        address: detailedAddress && display.isNotEmpty ? display : null,
      );
    } catch (_) {
      return (name: fallback, address: null);
    }
  }
}
