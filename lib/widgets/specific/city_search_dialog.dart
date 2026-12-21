// ============================================================================
// widgets/specific/city_search_dialog.dart — ESCOLHER A CIDADE DO TEMPO
// Pesquisa cidades pelo nome (endpoint 2 da Open-Meteo: geocoding).
// Recebe a função de pesquisa por parâmetro e devolve a City escolhida
// (ou null se cancelar) com Navigator.pop.
// ============================================================================

import 'package:flutter/material.dart';

import '../../models/api_model.dart';

class CitySearchDialog extends StatefulWidget {
  final Future<List<City>> Function(String name) onSearch;

  const CitySearchDialog({super.key, required this.onSearch});

  @override
  State<CitySearchDialog> createState() => _CitySearchDialogState();
}

class _CitySearchDialogState extends State<CitySearchDialog> {
  final _controller = TextEditingController();
  Future<List<City>>? _results;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _search() {
    final name = _controller.text.trim();
    if (name.length < 2) return;
    // Chavetas: o setState só guarda o Future, não o devolve
    setState(() {
      _results = widget.onSearch(name);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Choose a city'),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _controller,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'e.g. Porto',
                suffixIcon: IconButton(
                  icon: Icon(Icons.search),
                  onPressed: _search,
                ),
              ),
              onSubmitted: (_) => _search(),
            ),
            SizedBox(height: 12),
            if (_results != null)
              FutureBuilder<List<City>>(
                future: _results,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Padding(
                      padding: EdgeInsets.all(16),
                      child: CircularProgressIndicator(),
                    );
                  }
                  if (snapshot.hasError) {
                    return Text(snapshot.error.toString());
                  }
                  final cities = snapshot.data ?? [];
                  if (cities.isEmpty) return Text('No cities found.');
                  return Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        for (final city in cities)
                          ListTile(
                            leading: Icon(Icons.location_city),
                            title: Text(city.name),
                            subtitle: Text(city.label),
                            onTap: () => Navigator.pop(context, city),
                          ),
                      ],
                    ),
                  );
                },
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Cancel'),
        ),
      ],
    );
  }
}
