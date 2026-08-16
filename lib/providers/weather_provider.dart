// lib/providers/weather_provider.dart
import 'package:flutter/material.dart'; // <--- تم التصحيح هنا
import 'package:weather_app/api/api_service.dart';
import 'package:weather_app/models/weather_model.dart';

enum WeatherStatus { initial, loading, loaded, error }

class WeatherProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();
  WeatherModel? _currentWeather;
  WeatherStatus _status = WeatherStatus.initial;
  String? _errorMessage;

  WeatherModel? get currentWeather => _currentWeather;
  WeatherStatus get status => _status;
  String? get errorMessage => _errorMessage;

  Future<void> fetchWeatherForCity(String cityName) async {
    _status = WeatherStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      _currentWeather = await _apiService.fetchCurrentWeather(cityName);
      _status = WeatherStatus.loaded;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', ''); // Remove 'Exception: ' prefix
      _status = WeatherStatus.error;
      _currentWeather = null;
    } finally {
      notifyListeners();
    }
  }

  void clearWeather() {
    _currentWeather = null;
    _status = WeatherStatus.initial;
    _errorMessage = null;
    notifyListeners();
  }
}