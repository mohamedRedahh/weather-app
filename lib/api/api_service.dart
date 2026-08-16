// lib/api/api_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:weather_app/models/weather_model.dart';
import 'package:weather_app/utils/constants.dart'; // تأكد من أن هذا الملف موجود ومضاف إلى .gitignore

class ApiService {
  Future<WeatherModel> fetchCurrentWeather(String cityName) async {
    final url = Uri.parse(
        '$OPEN_WEATHER_BASE_URL/weather?q=$cityName&appid=$OPEN_WEATHER_API_KEY');

    try {
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        return WeatherModel.fromJson(data);
      } else if (response.statusCode == 404) {
        throw Exception('المدينة غير موجودة. يرجى التحقق من الاسم.');
      } else if (response.statusCode == 401) {
        throw Exception('خطأ في مفتاح API. يرجى التحقق من مفتاحك.');
      } else {
        throw Exception(
            'فشل في تحميل بيانات الطقس: ${response.statusCode} ${response.reasonPhrase}');
      }
    } on http.ClientException catch (e) {
      throw Exception('فشل في الاتصال بالإنترنت: ${e.message}');
    } catch (e) {
      throw Exception('حدث خطأ غير متوقع: ${e.toString()}');
    }
  }

  // يمكن إضافة دوال أخرى هنا، مثل fetchWeatherByCoordinates إذا احتجت إليها.
}