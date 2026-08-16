// lib/pages/settings_page.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:weather_app/providers/settings_provider.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الإعدادات'),
      ),
      body: Consumer<SettingsProvider>(
        builder: (context, settingsProvider, child) {
          return ListView(
            children: [
              SwitchListTile(
                title: const Text('وحدة الحرارة'),
                subtitle: Text(settingsProvider.isCelsius ? 'مئوية (°C)' : 'فهرنهايت (°F)'),
                value: settingsProvider.isCelsius,
                onChanged: (newValue) {
                  settingsProvider.toggleTemperatureUnit(newValue);
                },
              ),
              // يمكنك إضافة إعدادات أخرى هنا (مثل اختيار اللغة، استخدام GPS)
            ],
          );
        },
      ),
    );
  }
}