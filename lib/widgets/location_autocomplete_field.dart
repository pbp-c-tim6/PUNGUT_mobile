import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../core/theme.dart';

class PlaceSuggestion {
  const PlaceSuggestion({
    required this.title,
    required this.subtitle,
    required this.displayName,
    required this.latitude,
    required this.longitude,
    this.cityName,
  });

  final String title;
  final String subtitle;
  final String displayName;
  final double latitude;
  final double longitude;
  final String? cityName;

  factory PlaceSuggestion.fromNominatim(Map<String, dynamic> json) {
    final rawDisplay = (json['display_name'] as String? ?? '').trim();
    final parts = rawDisplay
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final name = (json['name'] as String? ?? '').trim();
    final title = name.isNotEmpty
        ? name
        : (parts.isNotEmpty ? parts.first : rawDisplay);
    final subtitle = parts.length > 1
        ? parts.skip(1).take(3).join(', ')
        : '';
    final concise = parts.take(3).join(', ');
    final addr = json['address'];
    String? city;
    if (addr is Map) {
      for (final key in const [
        'city',
        'county',
        'municipality',
        'town',
        'state_district',
      ]) {
        final v = addr[key]?.toString().trim();
        if (v != null && v.isNotEmpty) {
          city = v;
          break;
        }
      }
    }
    return PlaceSuggestion(
      title: title,
      subtitle: subtitle,
      displayName: concise.isNotEmpty ? concise : rawDisplay,
      latitude: double.tryParse(json['lat']?.toString() ?? '') ?? 0,
      longitude: double.tryParse(json['lon']?.toString() ?? '') ?? 0,
      cityName: city,
    );
  }
}

/// TextFormField dengan dropdown rekomendasi lokasi dari Nominatim OpenStreetMap.
class LocationAutocompleteField extends StatefulWidget {
  const LocationAutocompleteField({
    super.key,
    required this.controller,
    required this.decoration,
    this.validator,
    this.maxLength,
    this.textInputAction,
    this.onSelected,
    this.onChanged,
    this.client,
  });

  final TextEditingController controller;
  final InputDecoration decoration;
  final FormFieldValidator<String>? validator;
  final int? maxLength;
  final TextInputAction? textInputAction;
  final ValueChanged<PlaceSuggestion>? onSelected;
  final ValueChanged<String>? onChanged;
  final http.Client? client;

  @override
  State<LocationAutocompleteField> createState() =>
      _LocationAutocompleteFieldState();
}

class _LocationAutocompleteFieldState extends State<LocationAutocompleteField> {
  Timer? _debounce;
  int _requestSeq = 0;
  bool _loading = false;
  bool _suppressNextSearch = false;
  List<PlaceSuggestion> _suggestions = const [];

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _onTextChanged(String value) {
    widget.onChanged?.call(value);
    if (_suppressNextSearch) {
      _suppressNextSearch = false;
      return;
    }
    _debounce?.cancel();
    final trimmed = value.trim();
    if (trimmed.length < 3) {
      if (_suggestions.isNotEmpty || _loading) {
        setState(() {
          _suggestions = const [];
          _loading = false;
        });
      }
      return;
    }

    _debounce = Timer(const Duration(milliseconds: 550), () {
      _search(trimmed);
    });
  }

  Future<void> _search(String query) async {
    final seq = ++_requestSeq;
    setState(() => _loading = true);
    final httpClient = widget.client ?? http.Client();
    final shouldClose = widget.client == null;
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
        'format': 'json',
        'addressdetails': '1',
        'countrycodes': 'id',
        'limit': '5',
        'q': query,
      });
      final response = await httpClient
          .get(
            uri,
            headers: const {
              'User-Agent': 'PUNGUT-Mobile/1.0 (https://pungut.cs.ui.ac.id)',
              'Accept-Language': 'id,en',
            },
          )
          .timeout(const Duration(seconds: 8));
      if (!mounted || seq != _requestSeq) return;
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is List) {
          final results = decoded
              .whereType<Map>()
              .map(
                (item) => PlaceSuggestion.fromNominatim(
                  Map<String, dynamic>.from(item),
                ),
              )
              .where((s) => s.displayName.isNotEmpty)
              .toList();
          setState(() {
            _suggestions = results;
            _loading = false;
          });
          return;
        }
      }
      setState(() {
        _suggestions = const [];
        _loading = false;
      });
    } catch (_) {
      if (!mounted || seq != _requestSeq) return;
      setState(() {
        _suggestions = const [];
        _loading = false;
      });
    } finally {
      if (shouldClose) httpClient.close();
    }
  }

  void _selectSuggestion(PlaceSuggestion item) {
    _debounce?.cancel();
    _requestSeq++;
    _suppressNextSearch = true;
    widget.controller.value = TextEditingValue(
      text: item.displayName,
      selection: TextSelection.collapsed(offset: item.displayName.length),
    );
    setState(() {
      _suggestions = const [];
      _loading = false;
    });
    widget.onSelected?.call(item);
  }

  @override
  Widget build(BuildContext context) {
    final effectiveDecoration = widget.decoration.copyWith(
      suffixIcon: _loading
          ? const Padding(
              padding: EdgeInsets.all(12),
              child: SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: PungutColors.green,
                ),
              ),
            )
          : widget.decoration.suffixIcon,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        TextFormField(
          controller: widget.controller,
          maxLength: widget.maxLength,
          textInputAction: widget.textInputAction,
          decoration: effectiveDecoration,
          validator: widget.validator,
          onChanged: _onTextChanged,
        ),
        if (_suggestions.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: PungutColors.line),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x14000000),
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 220),
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(vertical: 4),
              itemCount: _suggestions.length,
              separatorBuilder: (_, _) =>
                  const Divider(height: 1, color: PungutColors.line),
              itemBuilder: (context, index) {
                final item = _suggestions[index];
                return InkWell(
                  onTap: () => _selectSuggestion(item),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Icon(
                            Icons.place_outlined,
                            size: 18,
                            color: PungutColors.green,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                  color: PungutColors.ink,
                                ),
                              ),
                              if (item.subtitle.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  item.subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: PungutColors.muted,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            ),
          ),
      ],
    );
  }
}
