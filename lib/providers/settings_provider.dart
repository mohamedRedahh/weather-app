// lib/providers/settings_provider.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsProvider with ChangeNotifier {
  bool _isCelsius = true; // Default to Celsius
  bool get isCelsius => _isCelsius;

  SettingsProvider() {
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _isCelsius = prefs.getBool('isCelsius') ?? true; // Default to true if not found
    notifyListeners();
  }

  Future<void> toggleTemperatureUnit(bool value) async {
    _isCelsius = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isCelsius', _isCelsius);
    notifyListeners();
  }
}