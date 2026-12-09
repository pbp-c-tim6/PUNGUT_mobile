import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../../core/theme.dart';

class LocationSelection {
  const LocationSelection({
    required this.latitude,
    required this.longitude,
    required this.name,
  });

  final double latitude;
  final double longitude;
  final String name;
}

class LocationPickerPage extends StatefulWidget {
  const LocationPickerPage({
    super.key,
    this.initialLatitude,
    this.initialLongitude,
    this.initialName = '',
    this.readOnly = false,
  });

  final double? initialLatitude;
  final double? initialLongitude;
  final String initialName;
  final bool readOnly;

  @override
  State<LocationPickerPage> createState() => _LocationPickerPageState();
}

class _LocationPickerPageState extends State<LocationPickerPage> {
  static const _jakarta = LatLng(-6.2000, 106.8167);

  final _queryController = TextEditingController();
  final _mapController = MapController();
  final _geocoder = _NominatimClient();
  late final NetworkTileProvider _tileProvider = NetworkTileProvider(
    headers: kIsWeb
        ? <String, String>{}
        : <String, String>{'User-Agent': 'PUNGUT Mobile/1.0'},
  );
  Timer? _reverseTimer;
  LatLng? _selectedPoint;
  String _selectedName = '';
  List<_PlaceResult> _results = const [];
  String? _error;
  bool _searching = false;
  bool _resolvingName = false;

  LatLng get _initialCenter {
    final lat = widget.initialLatitude;
    final lon = widget.initialLongitude;
    if (lat == null || lon == null || lat.abs() > 90 || lon.abs() > 180) {
      return _jakarta;
    }
    return LatLng(lat, lon);
  }

  @override
  void initState() {
    super.initState();
    _queryController.text = widget.initialName;
    _selectedName = widget.initialName;
    if (widget.initialLatitude != null && widget.initialLongitude != null) {
      _selectedPoint = _initialCenter;
    }
  }

  @override
  void dispose() {
    _reverseTimer?.cancel();
    _queryController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _searchPlaces() async {
    final query = _queryController.text.trim();
    if (widget.readOnly || _searching || query.length < 3) {
      if (query.length < 3 && mounted) {
        setState(
          () => _error = 'Ketik minimal 3 karakter untuk mencari tempat.',
        );
      }
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _searching = true;
      _error = null;
      _results = const [];
    });
    try {
      final places = await _geocoder.search(query);
      if (!mounted) return;
      setState(() {
        _results = places;
        if (places.isEmpty) {
          _error = 'Tempat belum ditemukan. Coba nama jalan atau area yang lebih spesifik.';
        }
      });
    } on _LocationServiceException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Pencarian lokasi belum berhasil. Periksa koneksi lalu coba lagi.',
        );
      }
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  void _chooseResult(_PlaceResult place) {
    final point = LatLng(place.latitude, place.longitude);
    setState(() {
      _selectedPoint = point;
      _selectedName = place.name;
      _queryController.text = place.name;
      _results = const [];
      _error = null;
      _resolvingName = false;
    });
    _mapController.move(point, 16);
  }

  void _chooseMapPoint(LatLng point) {
    if (widget.readOnly) return;
    _reverseTimer?.cancel();
    setState(() {
      _selectedPoint = point;
      _selectedName = '';
      _results = const [];
      _error = null;
      _resolvingName = true;
    });
    _reverseTimer = Timer(const Duration(milliseconds: 700), () {
      _resolvePointName(point);
    });
  }

  Future<void> _resolvePointName(LatLng point) async {
    try {
      final name = await _geocoder.reverse(point.latitude, point.longitude);
      if (!mounted || !_samePoint(point, _selectedPoint)) return;
      setState(() {
        _selectedName = name;
        _queryController.text = name;
        _resolvingName = false;
      });
    } catch (_) {
      if (!mounted || !_samePoint(point, _selectedPoint)) return;
      setState(() => _resolvingName = false);
    }
  }

  void _confirmSelection() {
    final point = _selectedPoint;
    if (point == null || widget.readOnly) return;
    Navigator.of(context).pop(
      LocationSelection(
        latitude: point.latitude,
        longitude: point.longitude,
        name: _selectedName.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final point = _selectedPoint;
    return Scaffold(
      appBar: AppBar(title: Text(widget.readOnly ? 'Lokasi' : 'Pilih lokasi')),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            if (!widget.readOnly)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _queryController,
                        textInputAction: TextInputAction.search,
                        onSubmitted: (_) => _searchPlaces(),
                        decoration: const InputDecoration(
                          hintText: 'Cari nama tempat atau alamat',
                          prefixIcon: Icon(Icons.search_rounded),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      height: 52,
                      width: 52,
                      child: FilledButton(
                        onPressed: _searching ? null : _searchPlaces,
                        style: FilledButton.styleFrom(
                          padding: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: _searching
                            ? const SizedBox(
                                width: 19,
                                height: 19,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.search_rounded),
                      ),
                    ),
                  ],
                ),
              ),
            if (_error != null && !widget.readOnly)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _error!,
                    style: const TextStyle(
                      color: PungutColors.muted,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            if (_results.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: Material(
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: const BorderSide(color: PungutColors.line),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: SizedBox(
                    height: 166,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      itemCount: _results.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final place = _results[index];
                        return ListTile(
                          dense: true,
                          leading: const Icon(
                            Icons.location_on_outlined,
                            color: PungutColors.green,
                          ),
                          title: Text(
                            place.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            place.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: () => _chooseResult(place),
                        );
                      },
                    ),
                  ),
                ),
              ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: _initialCenter,
                      initialZoom: point == null ? 12 : 16,
                      minZoom: 3,
                      maxZoom: 19,
                      backgroundColor: PungutColors.background,
                      onTap: widget.readOnly
                          ? null
                          : (tapPosition, selected) =>
                                _chooseMapPoint(selected),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        tileProvider: _tileProvider,
                        userAgentPackageName: 'id.pungut.mobile',
                      ),
                      if (point != null)
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: point,
                              width: 48,
                              height: 54,
                              alignment: Alignment.topCenter,
                              child: const Icon(
                                Icons.location_on_rounded,
                                color: PungutColors.green,
                                size: 48,
                                shadows: [
                                  Shadow(color: Colors.white, blurRadius: 4),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ExpandableAttributionLayer(
                        initialExpansionDuration: null,
                        alignment: Alignment.bottomRight,
                        expandedBuilder: (_) =>
                            const Text('© OpenStreetMap contributors'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            _selectionPanel(point),
          ],
        ),
      ),
    );
  }

  Widget _selectionPanel(LatLng? point) => Container(
    width: double.infinity,
    margin: const EdgeInsets.fromLTRB(16, 10, 16, 12),
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: PungutColors.line),
      boxShadow: [
        BoxShadow(
          color: PungutColors.green.withValues(alpha: .06),
          blurRadius: 18,
          offset: const Offset(0, 5),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            const Icon(
              Icons.place_rounded,
              color: PungutColors.green,
              size: 20,
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                point == null
                    ? 'Pilih titik pada peta'
                    : _selectedName.isNotEmpty
                    ? _selectedName
                    : _resolvingName
                    ? 'Mencari nama lokasi…'
                    : 'Titik lokasi terpilih',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: PungutColors.ink,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          point == null
              ? widget.readOnly
                    ? 'Lokasi belum memiliki koordinat.'
                    : 'Cari alamat di atas atau ketuk peta untuk meletakkan pin.'
              : '${point.latitude.toStringAsFixed(6)}, ${point.longitude.toStringAsFixed(6)}',
          style: const TextStyle(color: PungutColors.muted, fontSize: 12),
        ),
        if (!widget.readOnly) ...[
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: point == null ? null : _confirmSelection,
              icon: const Icon(Icons.check_rounded),
              label: const Text('Gunakan lokasi ini'),
            ),
          ),
        ],
      ],
    ),
  );

  bool _samePoint(LatLng a, LatLng? b) =>
      b != null && a.latitude == b.latitude && a.longitude == b.longitude;
}

class _PlaceResult {
  const _PlaceResult({
    required this.name,
    required this.displayName,
    required this.latitude,
    required this.longitude,
  });

  final String name;
  final String displayName;
  final double latitude;
  final double longitude;

  factory _PlaceResult.fromJson(Map json) {
    final displayName = '${json['display_name'] ?? ''}'.trim();
    final rawName = '${json['name'] ?? ''}'.trim();
    return _PlaceResult(
      name: _shortName(rawName.isEmpty ? displayName : rawName),
      displayName: displayName,
      latitude: double.parse('${json['lat']}'),
      longitude: double.parse('${json['lon']}'),
    );
  }
}

class _NominatimClient {
  static const Duration _minimumInterval = Duration(milliseconds: 1100);
  static Future<void> _queue = Future<void>.value();
  static DateTime? _lastRequestAt;

  Future<List<_PlaceResult>> search(String query) async {
    final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
      'format': 'jsonv2',
      'q': '$query, Indonesia',
      'countrycodes': 'id',
      'addressdetails': '1',
      'limit': '6',
    });
    final response = await _get(uri);
    final decoded = jsonDecode(response.body);
    if (decoded is! List) return const [];
    final places = <_PlaceResult>[];
    for (final entry in decoded) {
      if (entry is! Map) continue;
      try {
        places.add(_PlaceResult.fromJson(entry));
      } on FormatException {
        continue;
      }
    }
    return places;
  }

  Future<String> reverse(double latitude, double longitude) async {
    final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
      'format': 'jsonv2',
      'lat': '$latitude',
      'lon': '$longitude',
      'zoom': '18',
      'addressdetails': '1',
    });
    final response = await _get(uri);
    final decoded = jsonDecode(response.body);
    if (decoded is! Map) return '';
    final displayName = '${decoded['name'] ?? decoded['display_name'] ?? ''}';
    return _shortName(displayName);
  }

  Future<http.Response> _get(Uri uri) async {
    await _waitForTurn();
    try {
      final response = await http
          .get(
            uri,
            headers: {
              'Accept': 'application/json',
              if (!kIsWeb) 'User-Agent': 'PUNGUT Mobile/1.0',
            },
          )
          .timeout(const Duration(seconds: 12));
      if (response.statusCode == 429 || response.statusCode == 403) {
        throw const _LocationServiceException(
          'Pencarian lokasi sedang dibatasi. Tunggu sebentar lalu coba lagi.',
        );
      }
      if (response.statusCode != 200) {
        throw const _LocationServiceException(
          'Layanan peta belum merespons. Coba lagi sebentar.',
        );
      }
      return response;
    } on _LocationServiceException {
      rethrow;
    } on TimeoutException {
      throw const _LocationServiceException(
        'Pencarian lokasi terlalu lama. Periksa koneksi lalu coba lagi.',
      );
    } on http.ClientException {
      throw const _LocationServiceException(
        'Peta belum dapat dihubungi. Periksa koneksi internet.',
      );
    }
  }

  Future<void> _waitForTurn() async {
    final turn = Completer<void>();
    _queue = _queue.then((_) async {
      final last = _lastRequestAt;
      if (last != null) {
        final remaining = last.add(_minimumInterval).difference(DateTime.now());
        if (remaining > Duration.zero) await Future<void>.delayed(remaining);
      }
      _lastRequestAt = DateTime.now();
      turn.complete();
    });
    await turn.future;
  }
}

class _LocationServiceException implements Exception {
  const _LocationServiceException(this.message);

  final String message;
}

String _shortName(String raw) {
  final name = raw.split(',').first.trim();
  if (name.length <= 200) return name;
  return '${name.substring(0, 197).trimRight()}…';
}
