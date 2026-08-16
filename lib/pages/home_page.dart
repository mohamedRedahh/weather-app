// lib/pages/home_page.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:weather_app/providers/weather_provider.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TextEditingController _cityController = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>(); // For form validation

  void _searchWeather() {
    if (_formKey.currentState!.validate()) {
      final String cityName = _cityController.text.trim();
      if (cityName.isNotEmpty) {
        // Clear previous weather data before navigating
        Provider.of<WeatherProvider>(context, listen: false).clearWeather();
        Navigator.pushNamed(context, '/details', arguments: cityName);
      }
    }
  }

  @override
  void dispose() {
    _cityController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('البحث عن الطقس'),
        actions: [
          IconButton(
            icon: const Icon(Icons.favorite),
            onPressed: () {
              Navigator.pushNamed(context, '/favorites');
            },
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.pushNamed(context, '/settings');
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _cityController,
                decoration: InputDecoration(
                  labelText: 'اسم المدينة',
                  hintText: 'أدخل اسم المدينة (مثل: القاهرة)',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                  prefixIcon: const Icon(Icons.location_city),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'الرجاء إدخال اسم المدينة';
                  }
                  return null;
                },
                onFieldSubmitted: (_) => _searchWeather(), // Search on Enter
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: _searchWeather,
                icon: const Icon(Icons.search),
                label: const Text(
                  'البحث عن الطقس',
                  style: TextStyle(fontSize: 16),
                ),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                ),
              ),
              // يمكنك إضافة سجل البحث هنا (اختياري)
            ],
          ),
        ),
      ),
    );
  }
}