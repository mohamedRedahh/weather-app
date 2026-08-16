// lib/models/weather_model.dart
import 'package:intl/intl.dart';

class WeatherModel {
  final String cityName;
  final double temperature;
  final String weatherDescription;
  final String weatherIconCode;
  final double feelsLike;
  final int humidity;
  final double windSpeed;
  final DateTime sunrise;
  final DateTime sunset;
  final int timezoneOffset; // offset in seconds from UTC

  WeatherModel({
    required this.cityName,
    required this.temperature,
    required this.weatherDescription,
    required this.weatherIconCode,
    required this.feelsLike,
    required this.humidity,
    required this.windSpeed,
    required this.sunrise,
    required this.sunset,
    required this.timezoneOffset,
  });

  factory WeatherModel.fromJson(Map<String, dynamic> json) {
    // Convert Kelvin to Celsius or Fahrenheit for internal storage as Celsius
    double tempK = json['main']['temp'].toDouble();
    double feelsLikeK = json['main']['feels_like'].toDouble();

    // OpenWeatherMap provides sunrise/sunset in UTC UNIX timestamp
    // We need to convert them to DateTime objects
    final sunriseTimestamp = json['sys']['sunrise'];
    final sunsetTimestamp = json['sys']['sunset'];

    // --- هذا هو الجزء الهام الذي تم إصلاحه ---
    // 'weather' هو قائمة، لذا نحتاج للوصول إلى العنصر الأول منها (عادةً هو الوحيد).
    final List weatherData = json['weather'];
    if (weatherData.isEmpty) {
      throw Exception('بيانات الطقس غير متوفرة في الاستجابة.');
    }
    final Map<String, dynamic> firstWeatherData = weatherData[0];
    // ----------------------------------------

    return WeatherModel(
      cityName: json['name'],
      temperature: tempK, // Store in Kelvin, convert for display
      weatherDescription: firstWeatherData['description'], // تم التصحيح
      weatherIconCode: firstWeatherData['icon'],         // تم التصحيح
      feelsLike: feelsLikeK, // Store in Kelvin, convert for display
      humidity: json['main']['humidity'],
      windSpeed: json['wind']['speed'].toDouble(),
      sunrise: DateTime.fromMillisecondsSinceEpoch(sunriseTimestamp * 1000, isUtc: true),
      sunset: DateTime.fromMillisecondsSinceEpoch(sunsetTimestamp * 1000, isUtc: true),
      timezoneOffset: json['timezone'], // Offset in seconds
    );
  }

  // Helpers for display
  String getFormattedTemperature(bool isCelsius) {
    double temp = temperature - 273.15; // Convert Kelvin to Celsius
    if (!isCelsius) {
      temp = (temp * 9 / 5) + 32; // Convert Celsius to Fahrenheit
    }
    return '${temp.round()}°${isCelsius ? 'C' : 'F'}';
  }

  String getFormattedFeelsLike(bool isCelsius) {
    double temp = feelsLike - 273.15; // Convert Kelvin to Celsius
    if (!isCelsius) {
      temp = (temp * 9 / 5) + 32; // Convert Celsius to Fahrenheit
    }
    return '${temp.round()}°${isCelsius ? 'C' : 'F'}';
  }

  String getFormattedTime(DateTime dateTime, int offsetSeconds) {
    final utcOffset = Duration(seconds: offsetSeconds);
    final localTime = dateTime.toUtc().add(utcOffset);
    return DateFormat('h:mm a').format(localTime);
  }

  String getFormattedLocalTime() {
    final utcTime = DateTime.now().toUtc();
    final localTime = utcTime.add(Duration(seconds: timezoneOffset));
    return DateFormat('h:mm a').format(localTime);
  }
}
// lib/models/city_model.dart
class CityModel {
  final String name;

  CityModel({required this.name});

  factory CityModel.fromJson(Map<String, dynamic> json) {
    return CityModel(
      name: json['name'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
    };
  }
}