// lib/main.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';

// ------------------------------
// CONFIG
// ------------------------------
const String apiKey = "bad958213f6132377061b360b04a1b5b"; // <-- ضع مفتاحك هنا (OpenWeatherMap)
const int forecastPointsToShow = 12; // عدد نقاط التنبؤ التي نعرضها بشكل افتراضي

// ------------------------------
// MODELS
// ------------------------------
class WeatherModel {
  final String city;
  final double temp;
  final String description;
  final double feelsLike;
  final int humidity;
  final double wind;
  final int sunrise;
  final int sunset;
  final int timezone;
  final String icon;
  final double lat;
  final double lon;

  WeatherModel({
    required this.city,
    required this.temp,
    required this.description,
    required this.feelsLike,
    required this.humidity,
    required this.wind,
    required this.sunrise,
    required this.sunset,
    required this.timezone,
    required this.icon,
    required this.lat,
    required this.lon,
  });

  factory WeatherModel.fromJson(Map<String, dynamic> json) {
    return WeatherModel(
      city: json["name"] ?? '',
      temp: (json["main"]["temp"] as num).toDouble(),
      description: json["weather"][0]["description"] ?? '',
      feelsLike: (json["main"]["feels_like"] as num).toDouble(),
      humidity: (json["main"]["humidity"] as num).toInt(),
      wind: (json["wind"]["speed"] as num).toDouble(),
      sunrise: json["sys"]["sunrise"] ?? 0,
      sunset: json["sys"]["sunset"] ?? 0,
      timezone: json["timezone"] ?? 0,
      icon: json["weather"][0]["icon"] ?? '01d',
      lat: (json['coord'] != null) ? (json['coord']['lat'] as num).toDouble() : 0.0,
      lon: (json['coord'] != null) ? (json['coord']['lon'] as num).toDouble() : 0.0,
    );
  }
}

class ForecastPoint {
  final DateTime dt;
  final double temp;
  final String description;
  final String icon;

  ForecastPoint({
    required this.dt,
    required this.temp,
    required this.description,
    required this.icon,
  });

  factory ForecastPoint.fromJson(Map<String, dynamic> json) {
    return ForecastPoint(
      dt: DateTime.fromMillisecondsSinceEpoch((json['dt'] as int) * 1000, isUtc: true),
      temp: (json['main']['temp'] as num).toDouble(),
      description: json['weather'][0]['description'] ?? '',
      icon: json['weather'][0]['icon'] ?? '01d',
    );
  }
}

// ------------------------------
// PROVIDER
// ------------------------------
class WeatherProvider extends ChangeNotifier {
  // theme
  ThemeMode themeMode = ThemeMode.light;

  // units: 'metric' or 'imperial'
  String units = 'metric';

  // favorites stored as city names
  List<String> favorites = [];

  // current weather + forecast
  WeatherModel? current;
  List<ForecastPoint> forecast = [];

  // UI state
  bool loading = false;
  String? error;

  WeatherProvider() {
    _loadSettings();
  }

  // -------------------------
  // persistence
  // -------------------------
  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    favorites = prefs.getStringList('favorites') ?? [];
    units = prefs.getString('units') ?? 'metric';
    final themeString = prefs.getString('theme') ?? 'light';
    themeMode = themeString == 'dark' ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }

  Future<void> _saveTheme() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('theme', themeMode == ThemeMode.dark ? 'dark' : 'light');
  }

  Future<void> _saveUnits() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('units', units);
  }

  Future<void> _saveFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('favorites', favorites);
  }

  // -------------------------
  // theme & units
  // -------------------------
  void toggleTheme(bool dark) {
    themeMode = dark ? ThemeMode.dark : ThemeMode.light;
    _saveTheme();
    notifyListeners();
  }

  void changeUnits(String u) {
    units = u;
    _saveUnits();
    notifyListeners();
  }

  // -------------------------
  // favorites
  // -------------------------
  void toggleFavorite(String city) {
    if (favorites.contains(city)) {
      favorites.remove(city);
    } else {
      favorites.add(city);
    }
    _saveFavorites();
    notifyListeners();
  }

  bool isFavorite(String city) => favorites.contains(city);

  // -------------------------
  // fetching: current weather
  // -------------------------
  Future<void> fetchWeatherByCity(String city) async {
    loading = true;
    error = null;
    notifyListeners();

    try {
      final uri = Uri.parse(
          'https://api.openweathermap.org/data/2.5/weather?q=${Uri.encodeComponent(city)}&appid=$apiKey&units=$units');
      final res = await http.get(uri);
      if (res.statusCode == 200) {
        final body = json.decode(res.body) as Map<String, dynamic>;
        current = WeatherModel.fromJson(body);
        notifyListeners();
      } else if (res.statusCode == 404) {
        error = 'City not found (404)';
      } else if (res.statusCode == 401) {
        error = 'Invalid API key (401)';
      } else {
        error = 'API error: ${res.statusCode}';
      }
    } catch (e) {
      error = 'Network error: $e';
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> fetchWeatherByCoords(double lat, double lon) async {
    loading = true;
    error = null;
    notifyListeners();

    try {
      final uri = Uri.parse(
          'https://api.openweathermap.org/data/2.5/weather?lat=$lat&lon=$lon&appid=$apiKey&units=$units');
      final res = await http.get(uri);
      if (res.statusCode == 200) {
        final body = json.decode(res.body) as Map<String, dynamic>;
        current = WeatherModel.fromJson(body);
        notifyListeners();
      } else {
        error = 'API error: ${res.statusCode}';
      }
    } catch (e) {
      error = 'Network error: $e';
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  // -------------------------
  // 5-day forecast (by city or coords)
  // -------------------------
  Future<void> fetchForecastByCity(String city, {int cnt = forecastPointsToShow}) async {
    forecast = [];
    notifyListeners();
    try {
      final uri = Uri.parse(
          'https://api.openweathermap.org/data/2.5/forecast?q=${Uri.encodeComponent(city)}&appid=$apiKey&units=$units');
      final res = await http.get(uri);
      if (res.statusCode == 200) {
        final body = json.decode(res.body) as Map<String, dynamic>;
        final list = body['list'] as List<dynamic>;
        forecast = list.map((e) => ForecastPoint.fromJson(e)).toList();
        // keep first cnt points
        if (forecast.length > cnt) forecast = forecast.sublist(0, cnt);
        notifyListeners();
      } else {
        error = 'Forecast API error: ${res.statusCode}';
        notifyListeners();
      }
    } catch (e) {
      error = 'Network error: $e';
      notifyListeners();
    }
  }

  Future<void> fetchForecastByCoords(double lat, double lon, {int cnt = forecastPointsToShow}) async {
    forecast = [];
    notifyListeners();
    try {
      final uri = Uri.parse(
          'https://api.openweathermap.org/data/2.5/forecast?lat=$lat&lon=$lon&appid=$apiKey&units=$units');
      final res = await http.get(uri);
      if (res.statusCode == 200) {
        final body = json.decode(res.body) as Map<String, dynamic>;
        final list = body['list'] as List<dynamic>;
        forecast = list.map((e) => ForecastPoint.fromJson(e)).toList();
        if (forecast.length > cnt) forecast = forecast.sublist(0, cnt);
        notifyListeners();
      } else {
        error = 'Forecast API error: ${res.statusCode}';
        notifyListeners();
      }
    } catch (e) {
      error = 'Network error: $e';
      notifyListeners();
    }
  }

  // Convenience: fetch both current + forecast by coords
  Future<void> fetchByCoordsAndForecast(double lat, double lon) async {
    loading = true;
    error = null;
    notifyListeners();
    await fetchWeatherByCoords(lat, lon);
    if (current != null) {
      await fetchForecastByCoords(lat, lon);
    }
    loading = false;
    notifyListeners();
  }
}

// ------------------------------
// MAIN
// ------------------------------
void main() {
  runApp(ChangeNotifierProvider(create: (_) => WeatherProvider(), child: const MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<WeatherProvider>(builder: (context, prov, _) {
      return MaterialApp(
        title: 'Weather Multi',
        debugShowCheckedModeBanner: false,
        themeMode: prov.themeMode,
        theme: ThemeData(
          brightness: Brightness.light,
          primarySwatch: Colors.blue,
          useMaterial3: true,
        ),
        darkTheme: ThemeData(
          brightness: Brightness.dark,
          primarySwatch: Colors.blue,
          useMaterial3: true,
        ),
        initialRoute: '/',
        routes: {
          '/': (_) => const HomePage(),
          '/details': (_) => const DetailsPage(),
          '/favorites': (_) => const FavoritesPage(),
          '/settings': (_) => const SettingsPage(),
        },
      );
    });
  }
}

// ------------------------------
// HOME PAGE (search + GPS quick actions)
// ------------------------------
class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TextEditingController _controller = TextEditingController();
  bool _gettingLocation = false;

  // request permission and get current position
  Future<Position?> _determinePosition() async {
    bool serviceEnabled;
    LocationPermission permission;

    // Test if location services are enabled.
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      // Location services are not enabled
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Location services are disabled. Enable them in settings.'),
      ));
      return null;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Location permissions are denied'),
        ));
        return null;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Location permissions are permanently denied, enable from app settings'),
      ));
      return null;
    }

    // When we reach here, permissions are granted and we can get the position
    return await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
  }

  Future<void> _useGps() async {
    setState(() => _gettingLocation = true);
    final prov = Provider.of<WeatherProvider>(context, listen: false);
    final pos = await _determinePosition();
    if (pos != null) {
      await prov.fetchByCoordsAndForecast(pos.latitude, pos.longitude);
      // navigate to details if load successful
      if (prov.current != null) {
        Navigator.pushNamed(context, '/details');
      } else if (prov.error != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(prov.error!)));
      }
    }
    setState(() => _gettingLocation = false);
  }

  @override
  Widget build(BuildContext context) {
    final prov = Provider.of<WeatherProvider>(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Weather — Search'),
        actions: [
          IconButton(
            icon: const Icon(Icons.favorite),
            onPressed: () => Navigator.pushNamed(context, '/favorites'),
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.pushNamed(context, '/settings'),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            children: [
              // search bar
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (val) async {
                        final city = val.trim();
                        if (city.isEmpty) return;
                        await prov.fetchWeatherByCity(city);
                        if (prov.current != null) {
                          await prov.fetchForecastByCity(city);
                          Navigator.pushNamed(context, '/details');
                        } else if (prov.error != null) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(prov.error!)));
                        }
                      },
                      decoration: InputDecoration(
                        labelText: 'Search city',
                        hintText: 'e.g. London',
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.search),
                          onPressed: () async {
                            final city = _controller.text.trim();
                            if (city.isEmpty) return;
                            await prov.fetchWeatherByCity(city);
                            if (prov.current != null) {
                              await prov.fetchForecastByCity(city);
                              Navigator.pushNamed(context, '/details');
                            } else if (prov.error != null) {
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(prov.error!)));
                            }
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // GPS button
                  _gettingLocation || prov.loading
                      ? const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          child: SizedBox(width: 36, height: 36, child: CircularProgressIndicator(strokeWidth: 2)),
                        )
                      : IconButton(
                          tooltip: 'Use GPS',
                          icon: const Icon(Icons.my_location),
                          onPressed: _useGps,
                        ),
                ],
              ),
              const SizedBox(height: 12),

              // quick info or instruction
              if (prov.loading)
                const LinearProgressIndicator(),
              if (prov.current == null && !prov.loading)
                Expanded(
                  child: Center(
                    child: Text(
                      'No weather loaded.\nSearch a city or tap the GPS icon to use your location.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ),

              if (prov.current != null)
                Expanded(
                  child: ListView(
                    children: [
                      Card(
                        elevation: 6,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(prov.current!.city, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                                        const SizedBox(height: 4),
                                        Text(prov.current!.description, style: const TextStyle(fontSize: 16)),
                                      ],
                                    ),
                                  ),
                                  Image.network('https://openweathermap.org/img/wn/${prov.current!.icon}@2x.png', width: 72, height: 72),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text('${prov.current!.temp.toStringAsFixed(1)} ${prov.units == 'metric' ? '°C' : '°F'}',
                                  style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('Feels like ${prov.current!.feelsLike.toStringAsFixed(1)}'),
                                  Text('Humidity ${prov.current!.humidity}%'),
                                  IconButton(
                                    icon: Icon(prov.isFavorite(prov.current!.city) ? Icons.star : Icons.star_border),
                                    onPressed: () => prov.toggleFavorite(prov.current!.city),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              ElevatedButton(
                                  onPressed: () async {
                                    // open details (forecast already fetched usually)
                                    // ensure forecast exists
                                    if (prov.forecast.isEmpty) {
                                      // if current contains coords, fetch forecast by coords
                                      await prov.fetchForecastByCoords(prov.current!.lat, prov.current!.lon);
                                    }
                                    Navigator.pushNamed(context, '/details');
                                  },
                                  child: const Text('Open Details')),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),
                      // favorites quick list
                      Card(
                        elevation: 2,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                                const Text('Favorites', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                                TextButton(onPressed: () => Navigator.pushNamed(context, '/favorites'), child: const Text('Manage'))
                              ]),
                              if (prov.favorites.isEmpty) const Text('No favorites yet'),
                              if (prov.favorites.isNotEmpty)
                                Wrap(
                                  spacing: 8,
                                  children: prov.favorites
                                      .map((c) => ActionChip(
                                            label: Text(c),
                                            onPressed: () async {
                                              await prov.fetchWeatherByCity(c);
                                              await prov.fetchForecastByCity(c);
                                              Navigator.pushNamed(context, '/details');
                                            },
                                          ))
                                      .toList(),
                                )
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ------------------------------
// DETAILS PAGE (current + forecast) 
// ------------------------------
class DetailsPage extends StatelessWidget {
  const DetailsPage({super.key});

  String formatLocalTime(int utcTimestamp, int timezoneOffsetSeconds) {
    // utcTimestamp is seconds since epoch UTC
    final dtUtc = DateTime.fromMillisecondsSinceEpoch(utcTimestamp * 1000, isUtc: true);
    final local = dtUtc.add(Duration(seconds: timezoneOffsetSeconds));
    return DateFormat('yyyy-MM-dd HH:mm').format(local);
  }

  @override
  Widget build(BuildContext context) {
    final prov = Provider.of<WeatherProvider>(context);
    final w = prov.current;
    return Scaffold(
      appBar: AppBar(
        title: Text(w?.city ?? 'Details'),
        actions: [
          IconButton(
            icon: Icon(prov.isFavorite(w?.city ?? '') ? Icons.star : Icons.star_border),
            onPressed: () {
              if (w != null) prov.toggleFavorite(w.city);
            },
          )
        ],
      ),
      body: w == null
          ? const Center(child: Text('No weather data'))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Image.network('https://openweathermap.org/img/wn/${w.icon}@4x.png', width: 150, height: 150),
                          Text('${w.temp.toStringAsFixed(1)} ${prov.units == 'metric' ? '°C' : '°F'}',
                              style: const TextStyle(fontSize: 36, fontWeight: FontWeight.bold)),
                          Text(w.description, style: const TextStyle(fontSize: 18)),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              Column(children: [const Text('Feels'), Text('${w.feelsLike.toStringAsFixed(1)}')]),
                              Column(children: [const Text('Humidity'), Text('${w.humidity}%')]),
                              Column(children: [const Text('Wind'), Text('${w.wind} m/s')]),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              Column(children: [const Text('Sunrise'), Text(formatLocalTime(w.sunrise, w.timezone))]),
                              Column(children: [const Text('Sunset'), Text(formatLocalTime(w.sunset, w.timezone))]),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Forecast
                  Card(
                    elevation: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Forecast (next points)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          if (prov.forecast.isEmpty)
                            const Text('No forecast loaded.'),
                          if (prov.forecast.isNotEmpty)
                            ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: prov.forecast.length,
                              separatorBuilder: (_, __) => const Divider(),
                              itemBuilder: (context, idx) {
                                final f = prov.forecast[idx];
                                // convert UTC dt to local using current.timezone
                                final tzOffset = w.timezone;
                                final local = f.dt.toUtc().add(Duration(seconds: tzOffset));
                                final timeStr = DateFormat('EEE dd MMM, HH:mm').format(local);
                                return ListTile(
                                  leading: Image.network('https://openweathermap.org/img/wn/${f.icon}@2x.png', width: 48, height: 48),
                                  title: Text('${f.temp.toStringAsFixed(1)} ${prov.units == 'metric' ? '°C' : '°F'} - ${f.description}'),
                                  subtitle: Text(timeStr),
                                );
                              },
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

// ------------------------------
// FAVORITES PAGE
// ------------------------------
class FavoritesPage extends StatelessWidget {
  const FavoritesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final prov = Provider.of<WeatherProvider>(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Favorites')),
      body: prov.favorites.isEmpty
          ? const Center(child: Text('No favorites yet'))
          : ListView.builder(
              itemCount: prov.favorites.length,
              itemBuilder: (context, idx) {
                final city = prov.favorites[idx];
                return ListTile(
                  title: Text(city),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete),
                    onPressed: () {
                      prov.toggleFavorite(city);
                    },
                  ),
                  onTap: () async {
                    await prov.fetchWeatherByCity(city);
                    await prov.fetchForecastByCity(city);
                    if (prov.current != null) {
                      Navigator.pushNamed(context, '/details');
                    } else if (prov.error != null) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(prov.error!)));
                    }
                  },
                );
              },
            ),
    );
  }
}

// ------------------------------
// SETTINGS PAGE
// ------------------------------
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final prov = Provider.of<WeatherProvider>(context);
    final isDark = prov.themeMode == ThemeMode.dark;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            SwitchListTile(
              title: const Text('Dark theme'),
              value: isDark,
              onChanged: (v) {
                prov.toggleTheme(v);
              },
            ),
            const SizedBox(height: 8),
            ListTile(
              title: const Text('Units'),
              subtitle: Text(prov.units == 'metric' ? 'Celsius (°C)' : 'Fahrenheit (°F)'),
              trailing: DropdownButton<String>(
                value: prov.units,
                items: const [
                  DropdownMenuItem(value: 'metric', child: Text('Celsius (°C)')),
                  DropdownMenuItem(value: 'imperial', child: Text('Fahrenheit (°F)')),
                ],
                onChanged: (val) {
                  if (val != null) prov.changeUnits(val);
                },
              ),
            ),
            const SizedBox(height: 12),
            ListTile(
              title: const Text('Use GPS on Home by default'),
              subtitle: const Text('Tap GPS icon on home to get local weather quickly'),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                // clear favorites (example utility)
                showDialog(
                    context: context,
                    builder: (c) => AlertDialog(
                          title: const Text('Clear favorites?'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
                            TextButton(
                                onPressed: () {
                                  prov.favorites.clear();
                                  prov.toggleFavorite(''); // hack: call to save -> but better to call _saveFavorites
                                  prov._saveFavorites(); // allowed, internal
                                  Navigator.pop(c);
                                },
                                child: const Text('Clear')),
                          ],
                        ));
              },
              child: const Text('Clear favorites (example)'),
            )
          ],
        ),
      ),
    );
  }
}
