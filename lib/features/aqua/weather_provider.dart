import 'dart:async';
import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import '../../core/app_strings.dart';

class WeatherData {
  final double tempC;
  final double feelsLike;
  final int humidity;
  final double uvIndex;
  final String description;
  final String cityName;

  const WeatherData({
    required this.tempC,
    required this.feelsLike,
    required this.humidity,
    required this.uvIndex,
    required this.description,
    required this.cityName,
  });
}

enum WeatherFailReason {
  permissionDenied,
  permissionDeniedForever,
  serviceDisabled,
  fetchError,
}

class WeatherState {
  final WeatherData? data;
  final bool isLoading;
  final WeatherFailReason? failReason;

  const WeatherState({
    this.data,
    this.isLoading = false,
    this.failReason,
  });

  bool get hasData => data != null;
  bool get isPermissionIssue =>
      failReason == WeatherFailReason.permissionDenied ||
          failReason == WeatherFailReason.permissionDeniedForever;

  WeatherState copyWith({
    WeatherData? data,
    bool? isLoading,
    WeatherFailReason? failReason,
    bool clearFail = false,
  }) => WeatherState(
    data: data ?? this.data,
    isLoading: isLoading ?? this.isLoading,
    failReason: clearFail ? null : (failReason ?? this.failReason),
  );
}

class WeatherNotifier extends StateNotifier<WeatherState> {
  WeatherNotifier() : super(const WeatherState());

  static const _apiKey = '4eca938c82c70802f55f4468aa952a12';

  Future<WeatherData?> fetchWeather({bool silent = false}) async {
    state = state.copyWith(isLoading: true, clearFail: true);

    try {
      // 1. Konum servisi açık mı?
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        state = state.copyWith(
          isLoading: false,
          failReason: WeatherFailReason.serviceDisabled,
        );
        return null;
      }

      // 2. İzin kontrolü
      LocationPermission perm = await Geolocator.checkPermission();

      if (perm == LocationPermission.denied) {
        if (silent) {
          state = state.copyWith(
            isLoading: false,
            failReason: WeatherFailReason.permissionDenied,
          );
          return null;
        }
        perm = await Geolocator.requestPermission();
      }

      if (perm == LocationPermission.deniedForever) {
        state = state.copyWith(
          isLoading: false,
          failReason: WeatherFailReason.permissionDeniedForever,
        );
        return null;
      }

      if (perm == LocationPermission.denied) {
        state = state.copyWith(
          isLoading: false,
          failReason: WeatherFailReason.permissionDenied,
        );
        return null;
      }

      // 3. Konum al — önce cache dene, sonra canlı (8sn hard timeout)
      Position? pos = await Geolocator.getLastKnownPosition();

      if (pos == null) {
        try {
          final completer = Completer<Position?>();
          final timer = Timer(const Duration(seconds: 8), () {
            if (!completer.isCompleted) completer.complete(null);
          });
          Geolocator.getCurrentPosition(
            desiredAccuracy: LocationAccuracy.low,
          ).then((p) {
            timer.cancel();
            if (!completer.isCompleted) completer.complete(p);
          }).catchError((e) {
            timer.cancel();
            if (!completer.isCompleted) completer.complete(null);
          });
          pos = await completer.future;
        } catch (_) {
          pos = null;
        }
      }

      if (pos == null) {
        state = state.copyWith(
          isLoading: false,
          failReason: WeatherFailReason.serviceDisabled,
        );
        return null;
      }

      // 4. OpenWeatherMap API
      final url = Uri.parse(
        'https://api.openweathermap.org/data/2.5/weather'
            '?lat=${pos.latitude}&lon=${pos.longitude}'
            '&appid=$_apiKey&units=metric'
            '&lang=${AppStrings.isTurkish ? 'tr' : 'en'}',
      );

      final res = await http.get(url).timeout(const Duration(seconds: 10));

      if (res.statusCode != 200) {
        debugPrint('WEATHER ERROR: ${res.statusCode} ${res.body}');
        state = state.copyWith(
          isLoading: false,
          failReason: WeatherFailReason.fetchError,
        );
        return null;
      }

      final j = jsonDecode(res.body);
      final weather = WeatherData(
        tempC: (j['main']['temp'] as num).toDouble(),
        feelsLike: (j['main']['feels_like'] as num).toDouble(),
        humidity: j['main']['humidity'] as int,
        uvIndex: 0,
        description: j['weather'][0]['description'] as String,
        cityName: j['name'] as String,
      );

      state = state.copyWith(data: weather, isLoading: false, clearFail: true);
      return weather;
    } catch (e, st) {
      debugPrint('WEATHER CATCH: $e\n$st');
      state = state.copyWith(
        isLoading: false,
        failReason: WeatherFailReason.fetchError,
      );
      return null;
    }
  }

  Future<bool> hasPermission() async {
    final perm = await Geolocator.checkPermission();
    return perm == LocationPermission.always ||
        perm == LocationPermission.whileInUse;
  }
}

final weatherProvider =
StateNotifierProvider<WeatherNotifier, WeatherState>(
      (ref) => WeatherNotifier(),
);