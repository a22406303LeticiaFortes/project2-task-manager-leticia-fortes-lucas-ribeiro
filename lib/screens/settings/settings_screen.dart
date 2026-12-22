// ============================================================================
// screens/settings/settings_screen.dart — ECRÃ DE DEFINIÇÕES
// Tema (System / Light / Dark), cidade do tempo e teste de notificações.
// Lê e altera tudo através do SettingsProvider.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/api_model.dart';
import '../../providers/settings_provider.dart';
import '../../providers/weather_provider.dart';
import '../../widgets/specific/city_search_dialog.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  // Pesquisa de cidades (API) -> guarda a escolhida nas definições
  Future<void> _chooseCity(BuildContext context) async {
    final weather = context.read<WeatherProvider>();
    final settings = context.read<SettingsProvider>();
    final city = await showDialog<City>(
      context: context,
      builder: (context) => CitySearchDialog(onSearch: weather.searchCities),
    );
    if (city != null) await settings.setCity(city);
  }

  // Título de cada secção, na cor principal do tema
  Widget _section(BuildContext context, String title) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Text(
        title,
        style: TextStyle(
          color: Theme.of(context).colorScheme.primary,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();

    return Scaffold(
      appBar: AppBar(title: Text('Settings')),
      body: ListView(
        children: [
          // ---------- Aparência (DARK MODE) ----------
          _section(context, 'Appearance'),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(
                  value: ThemeMode.system,
                  label: Text('System'),
                  icon: Icon(Icons.brightness_auto),
                ),
                ButtonSegment(
                  value: ThemeMode.light,
                  label: Text('Light'),
                  icon: Icon(Icons.light_mode),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  label: Text('Dark'),
                  icon: Icon(Icons.dark_mode),
                ),
              ],
              selected: {settings.themeMode},
              onSelectionChanged: (selection) =>
                  settings.setThemeMode(selection.first),
            ),
          ),

          // ---------- Tempo ----------
          _section(context, 'Weather'),
          ListTile(
            leading: Icon(Icons.location_city),
            title: Text('City'),
            subtitle: Text(settings.city),
            trailing: Icon(Icons.edit),
            onTap: () => _chooseCity(context),
          ),

          // ---------- Notificações ----------
          _section(context, 'Notifications'),
          ListTile(
            leading: Icon(Icons.notification_add),
            title: Text('Send a test notification'),
            onTap: settings.sendTestNotification,
          ),
        ],
      ),
    );
  }
}
