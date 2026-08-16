// lib/providers/favorites_provider.dart
import 'dart:convert';
import 'package:flutter/material.dart'; // <--- تم التصحيح هنا
import 'package:shared_preferences/shared_preferences.dart';
import 'package:weather_app/models/city_model.dart';

class FavoritesProvider with ChangeNotifier {
  List<CityModel> _favoriteCities = [];
  List<CityModel> get favoriteCities => _favoriteCities;

  FavoritesProvider() {
    _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final String? favoritesJson = prefs.getString('favoriteCities');
    if (favoritesJson != null) {
      final List<dynamic> decodedList = json.decode(favoritesJson);
      _favoriteCities = decodedList.map((json) => CityModel.fromJson(json)).toList();
    }
    notifyListeners();
  }

  Future<void> _saveFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final String encodedList = json.encode(_favoriteCities.map((city) => city.toJson()).toList());
    await prefs.setString('favoriteCities', encodedList);
  }

  bool isFavorite(String cityName) {
    return _favoriteCities.any((city) => city.name.toLowerCase() == cityName.toLowerCase());
  }

  void addFavorite(CityModel city) {
    if (!isFavorite(city.name)) {
      _favoriteCities.add(city);
      _saveFavorites();
      notifyListeners();
    }
  }

  void removeFavorite(String cityName) {
    _favoriteCities.removeWhere((city) => city.name.toLowerCase() == cityName.toLowerCase());
    _saveFavorites();
    notifyListeners();
  }
}