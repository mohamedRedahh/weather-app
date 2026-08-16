// lib/pages/weather_details_page.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:weather_app/models/city_model.dart';
import 'package:weather_app/providers/favorites_provider.dart';
import 'package:weather_app/providers/settings_provider.dart';
import 'package:weather_app/providers/weather_provider.dart';
import 'package:weather_app/utils/constants.dart';

class WeatherDetailsPage extends StatefulWidget {
  final String? cityName;

  const WeatherDetailsPage({super.key, this.cityName});

  @override
  State<WeatherDetailsPage> createState() => _WeatherDetailsPageState();
}

class _WeatherDetailsPageState extends State<WeatherDetailsPage> {
  bool _fetchedOnce = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_fetchedOnce) return;

    final args = ModalRoute.of(context)?.settings.arguments;
    final String? argCity = args is String ? args : null;

    final String? city = widget.cityName ?? argCity;

    if (city != null) {
      Provider.of<WeatherProvider>(context, listen: false)
          .fetchWeatherForCity(city);
      _fetchedOnce = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    final String? argCity = args is String ? args : null;
    final String? cityName = widget.cityName ?? argCity;

    if (cityName == null) {
      return Scaffold(
        appBar: AppBar(title: const Text("خطأ")),
        body: const Center(child: Text("لم يتم تحديد مدينة.")),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text("طقس $cityName"),
        actions: [
          Consumer<FavoritesProvider>(
            builder: (context, fav, child) {
              final bool isFav = fav.isFavorite(cityName);

              return IconButton(
                icon: Icon(
                  isFav ? Icons.favorite : Icons.favorite_border,
                  color: isFav ? Colors.red : Colors.white,
                ),
                onPressed: () {
                  if (isFav) {
                    fav.removeFavorite(cityName);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text("تمت إزالة $cityName من المفضلة")),
                    );
                  } else {
                    fav.addFavorite(CityModel(name: cityName));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text("تمت إضافة $cityName إلى المفضلة")),
                    );
                  }
                },
              );
            },
          ),
        ],
      ),

      body: Consumer<WeatherProvider>(
        builder: (context, wp, child) {
          if (wp.status == WeatherStatus.loading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (wp.status == WeatherStatus.error) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error, color: Colors.red, size: 50),
                    const SizedBox(height: 10),
                    Text(
                      wp.errorMessage ?? "فشل في جلب البيانات",
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 16),
                    ),
                    const SizedBox(height: 15),
                    ElevatedButton(
                      onPressed: () {
                        wp.fetchWeatherForCity(cityName);
                      },
                      child: const Text("إعادة المحاولة"),
                    )
                  ],
                ),
              ),
            );
          }

          if (wp.status == WeatherStatus.loaded &&
              wp.currentWeather != null) {
            return _buildWeatherDisplay(context, wp.currentWeather!);
          }

          return const Center(child: CircularProgressIndicator());
        },
      ),
    );
  }

  // ===================== WEATHER UI ======================

  Widget _buildWeatherDisplay(BuildContext context, dynamic weather) {
    final settings = Provider.of<SettingsProvider>(context);
    final bool isCelsius = settings.isCelsius;

    // Safe access to fields
    final String city = weather.cityName ?? weather.name ?? "—";
    final String desc = weather.description ?? "—";

    final double? temp = weather.temp;
    final double? feels = weather.feelsLike;
    final int? humidity = weather.humidity;
    final double? wind = weather.windSpeed;

    final String iconCode = weather.icon ?? "";

    final String iconUrl =
        iconCode.isNotEmpty ? "$OPEN_WEATHER_ICONS_BASE_URL/$iconCode@2x.png" : "";

    String formatTemp(double? t) {
      if (t == null) return "—";
      double v = isCelsius ? t : (t * 9 / 5) + 32;
      return "${v.round()}°${isCelsius ? 'C' : 'F'}";
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Text(city, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
          const SizedBox(height: 15),

          iconUrl.isNotEmpty
              ? Image.network(iconUrl, width: 120, height: 120)
              : const Icon(Icons.cloud, size: 120, color: Colors.blueGrey),

          const SizedBox(height: 10),

          Text(
            formatTemp(temp),
            style: const TextStyle(fontSize: 60, fontWeight: FontWeight.w300),
          ),

          Text(
            desc.toUpperCase(),
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 25),

          _buildRow(Icons.thermostat, "الإحساس بالحرارة", formatTemp(feels)),
          _buildRow(Icons.water_drop, "الرطوبة", humidity != null ? "$humidity%" : "—"),
          _buildRow(Icons.air, "سرعة الرياح", wind != null ? "${wind.round()} m/s" : "—"),
        ],
      ),
    );
  }

  Widget _buildRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(children: [
            Icon(icon, color: Colors.blueGrey),
            const SizedBox(width: 8),
            Text(label, style: const TextStyle(fontSize: 18)),
          ]),
          Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
