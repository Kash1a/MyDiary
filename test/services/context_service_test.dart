import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:my_diary/models/diary_entry.dart';
import 'package:my_diary/services/context_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('opt-in flags default to false', () async {
    final svc = ContextService();
    await svc.init();
    expect(svc.weatherAutoEnabled, isFalse);
    expect(svc.locationDetailedEnabled, isFalse);
  });

  test('opt-in flags persist', () async {
    final svc = ContextService();
    await svc.init();
    await svc.setWeatherAutoEnabled(true);
    await svc.setLocationDetailedEnabled(true);
    expect(svc.weatherAutoEnabled, isTrue);
    expect(svc.locationDetailedEnabled, isTrue);

    final again = ContextService();
    await again.init();
    expect(again.weatherAutoEnabled, isTrue);
    expect(again.locationDetailedEnabled, isTrue);
  });

  test('roundCoord rounds to 2 decimals', () {
    expect(ContextService.roundCoord(21.027763), 21.03);
    expect(ContextService.roundCoord(105.834160), 105.83);
  });

  test('conditionFromWmo maps WMO codes', () {
    expect(ContextService.conditionFromWmo(0), WeatherCondition.sunny);
    expect(ContextService.conditionFromWmo(3), WeatherCondition.cloudy);
    expect(ContextService.conditionFromWmo(45), WeatherCondition.foggy);
    expect(ContextService.conditionFromWmo(61), WeatherCondition.rainy);
    expect(ContextService.conditionFromWmo(71), WeatherCondition.snowy);
    expect(ContextService.conditionFromWmo(95), WeatherCondition.rainy);
  });

  test(
    'fetchWeatherAuto rounds lat/lon in URL and returns auto weather',
    () async {
      late Uri captured;
      final client = MockClient((request) async {
        captured = request.url;
        return http.Response(
          '{"current":{"weather_code":0,"temperature_2m":21.6}}',
          200,
        );
      });
      final svc = ContextService(httpClient: client);
      await svc.init();
      final weather = await svc.fetchWeatherAuto(21.027763, 105.834160);
      expect(weather, isNotNull);
      expect(weather!.condition, WeatherCondition.sunny);
      expect(weather.temperatureC, 22);
      expect(weather.source, WeatherSource.auto);
      expect(captured.queryParameters['latitude'], '21.03');
      expect(captured.queryParameters['longitude'], '105.83');
      expect(captured.scheme, 'https');
      expect(captured.host, 'api.open-meteo.com');
    },
  );

  test('getCurrentLocation omits address unless detailedAddress', () async {
    final svc = ContextService(
      positionProvider: () async => (lat: 21.0278, lon: 105.8342),
      geocodeProvider: (lat, lon, {required bool detailedAddress}) async => (
        name: 'Hà Nội',
        address: detailedAddress ? 'Hoàn Kiếm, Hà Nội' : null,
      ),
    );
    await svc.init();

    final coarse = await svc.getCurrentLocation();
    expect(coarse, isNotNull);
    expect(coarse!.name, 'Hà Nội');
    expect(coarse.address, isNull);
    expect(coarse.latitude, ContextService.roundCoord(21.0278));
    expect(coarse.longitude, ContextService.roundCoord(105.8342));

    final detailed = await svc.getCurrentLocation(detailedAddress: true);
    expect(detailed!.address, 'Hoàn Kiếm, Hà Nội');
  });

  test('getCurrentLocation returns null when GPS unavailable', () async {
    final svc = ContextService(positionProvider: () async => null);
    await svc.init();
    expect(await svc.getCurrentLocation(), isNull);
  });

  test('fetchCurrentLocation reports unavailable when GPS missing', () async {
    final svc = ContextService(positionProvider: () async => null);
    await svc.init();
    final result = await svc.fetchCurrentLocation();
    expect(result.location, isNull);
    expect(result.status, LocationFetchStatus.unavailable);
  });

  test('fetchCurrentLocation uses last known position after GPS timeout', () async {
    final svc = ContextService(
      positionProvider: () async => throw TimeoutException('gps'),
      lastKnownProvider: () async => (lat: 21.0278, lon: 105.8342),
      geocodeProvider: (lat, lon, {required bool detailedAddress}) async =>
          (name: 'Hà Nội', address: null),
    );
    await svc.init();
    final result = await svc.fetchCurrentLocation();
    expect(result.status, LocationFetchStatus.ok);
    expect(result.location, isNotNull);
    expect(result.location!.latitude, ContextService.roundCoord(21.0278));
    expect(result.location!.name, 'Hà Nội');
  });

  test('fetchCurrentLocation stays timeout when last known is missing', () async {
    final svc = ContextService(
      positionProvider: () async => throw TimeoutException('gps'),
      lastKnownProvider: () async => null,
    );
    await svc.init();
    final result = await svc.fetchCurrentLocation();
    expect(result.location, isNull);
    expect(result.status, LocationFetchStatus.timeout);
  });

  test('fetchCurrentLocation keeps coordinates when geocode fails', () async {
    final svc = ContextService(
      positionProvider: () async => (lat: 21.0278, lon: 105.8342),
      geocodeProvider: (lat, lon, {required bool detailedAddress}) async {
        throw StateError('geocode down');
      },
    );
    await svc.init();
    final result = await svc.fetchCurrentLocation();
    expect(result.status, LocationFetchStatus.ok);
    expect(result.location, isNotNull);
    expect(result.location!.latitude, ContextService.roundCoord(21.0278));
    expect(result.location!.name, '');
  });

  test('fetchWeatherAuto returns null on timeout', () async {
    final client = MockClient((request) async {
      await Future<void>.delayed(const Duration(seconds: 20));
      return http.Response('{}', 200);
    });
    final svc = ContextService(httpClient: client);
    await svc.init();
    final weather = await svc.fetchWeatherAuto(21.03, 105.83);
    expect(weather, isNull);
  });
}
