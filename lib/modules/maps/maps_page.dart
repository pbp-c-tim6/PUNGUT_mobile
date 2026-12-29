import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../widgets/location_autocomplete_field.dart';
import '../../widgets/page_intro_header.dart';
import 'models.dart';
import 'widgets/add_location_dialog.dart';
import 'widgets/point_detail_sheet.dart';

typedef MapLocationSelection = ({
  double latitude,
  double longitude,
  String? name,
});

class MapsPage extends StatefulWidget {
  const MapsPage({super.key, this.onLocationSelected});

  final ValueChanged<MapLocationSelection>? onLocationSelected;

  @override
  State<MapsPage> createState() => _MapsPageState();
}

class _MapsPageState extends State<MapsPage> {
  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();
  final NetworkTileProvider _tileProvider = NetworkTileProvider(
    headers: <String, String>{},
  );

  List<MapPoint> _allPoints = [];
  bool _isLoading = true;
  String? _errorMessage;

  // Filters
  String _searchQuery = '';
  MapPointType? _selectedType;
  String? _selectedCleanupStatus; // 'cleaned', 'uncleaned'
  String? _selectedCategory; // 'beach', 'river', 'park', 'plastic', etc.

  // Map layer & area highlight
  MapTileLayerStyle _tileStyle = MapTileLayerStyle.osmStandard;
  LatLng? _highlightedAreaCenter;
  bool _isGeocodingSearch = false;
  Timer? _searchDebounce;
  int _searchSeq = 0;
  List<PlaceSuggestion> _areaSuggestions = const [];

  // Selected custom tapped coordinate + reverse geocoded name
  LatLng? _tappedCoordinate;
  String? _tappedAddressName;
  bool _isReverseGeocoding = false;
  bool _dismissEmptyBanner = false;

  static const LatLng _defaultCenter = LatLng(-6.2088, 106.8456); // Jakarta

  bool get _isSelectionMode => widget.onLocationSelected != null;

  static const List<MapEntry<String, String>> _categoryOptions = [
    MapEntry('beach', 'Pantai'),
    MapEntry('river', 'Sungai'),
    MapEntry('park', 'Taman'),
    MapEntry('forest', 'Hutan'),
    MapEntry('plastic', 'Plastik'),
    MapEntry('organic', 'Organik'),
  ];

  @override
  void initState() {
    super.initState();
    _fetchPoints();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _mapController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchPoints() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final api = context.read<Session>().api;
    final List<MapPoint> points = [];

    try {
      // 1. Fetch Location list from /api/maps/locations/ (or fallback /maps/api/locations/)
      try {
        final locRes = await api.get('/api/maps/locations/');
        if (locRes is List) {
          for (final item in locRes) {
            if (item is Map<String, dynamic>) {
              points.add(MapPoint.fromLocationJson(item));
            }
          }
        }
      } on ApiException catch (e) {
        if (e.statusCode == 404) {
          try {
            final fallback = await api.get('/maps/api/locations/');
            if (fallback is List) {
              for (final item in fallback) {
                if (item is Map<String, dynamic>) {
                  points.add(MapPoint.fromLocationJson(item));
                }
              }
            }
          } catch (_) {}
        }
      }

      // 2. Fetch Events from /api/events/ if available
      try {
        final eventRes = await api.get('/api/events/');
        if (eventRes is List) {
          for (final item in eventRes) {
            if (item is Map<String, dynamic>) {
              final lat = item['latitude'];
              final lng = item['longitude'];
              if (lat != null && lng != null) {
                points.add(MapPoint.fromEventJson(item));
              }
            }
          }
        }
      } catch (_) {}

      // 3. Fetch Reports from /api/events/reports/ if available
      try {
        final repRes = await api.get('/api/events/reports/');
        if (repRes is List) {
          for (final item in repRes) {
            if (item is Map<String, dynamic>) {
              final lat = item['latitude'];
              final lng = item['longitude'];
              if (lat != null && lng != null) {
                points.add(MapPoint.fromReportJson(item));
              }
            }
          }
        }
      } catch (_) {}

      if (mounted) {
        setState(() {
          _allPoints = points;
          _isLoading = false;
          _dismissEmptyBanner = false;
        });

        WidgetsBinding.instance.addPostFrameCallback((_) {
          _fitAllMarkers();
        });
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.message;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Gagal memuat data peta. Periksa koneksi internet.';
          _isLoading = false;
        });
      }
    }
  }

  List<MapPoint> get _filteredPoints {
    return _allPoints.where((p) {
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final matchTitle = p.title.toLowerCase().contains(q);
        final matchDesc = p.description.toLowerCase().contains(q);
        final matchLoc = p.locationName?.toLowerCase().contains(q) ?? false;
        final matchCat = p.category?.toLowerCase().contains(q) ?? false;
        if (!matchTitle && !matchDesc && !matchLoc && !matchCat) return false;
      }

      if (_selectedType != null && p.type != _selectedType) {
        return false;
      }

      if (_selectedCleanupStatus != null) {
        if (p.type == MapPointType.report) {
          final isCleaned = p.isCleaned;
          if (_selectedCleanupStatus == 'cleaned' && !isCleaned) return false;
          if (_selectedCleanupStatus == 'uncleaned' && isCleaned) return false;
        } else {
          return false;
        }
      }

      if (_selectedCategory != null) {
        final cat = p.category?.toLowerCase() ?? '';
        if (!cat.contains(_selectedCategory!.toLowerCase())) return false;
      }

      return true;
    }).toList();
  }

  int get _eventCount =>
      _allPoints.where((p) => p.type == MapPointType.event).length;

  int get _reportCount =>
      _allPoints.where((p) => p.type == MapPointType.report).length;

  int get _cleanedCount => _allPoints
      .where((p) => p.type == MapPointType.report && p.isCleaned)
      .length;

  int get _savedLocationCount =>
      _allPoints.where((p) => p.type == MapPointType.location).length;

  void _fitAllMarkers() {
    final pts = _filteredPoints;
    if (pts.isEmpty) return;

    if (pts.length == 1) {
      _mapController.move(pts.first.coordinate, 14);
      return;
    }

    double minLat = 90.0, maxLat = -90.0;
    double minLng = 180.0, maxLng = -180.0;

    for (final p in pts) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLng) minLng = p.longitude;
      if (p.longitude > maxLng) maxLng = p.longitude;
    }

    final centerLat = (minLat + maxLat) / 2;
    final centerLng = (minLng + maxLng) / 2;
    _mapController.move(LatLng(centerLat, centerLng), 12);
  }

  void _onSearchChanged(String val) {
    final trimmed = val.trim();
    setState(() {
      _searchQuery = trimmed;
    });
    _searchDebounce?.cancel();
    if (trimmed.length < 3) {
      if (_areaSuggestions.isNotEmpty || _isGeocodingSearch) {
        setState(() {
          _areaSuggestions = const [];
          _isGeocodingSearch = false;
        });
      }
      return;
    }
    _searchDebounce = Timer(const Duration(milliseconds: 550), () {
      _fetchAreaSuggestions(trimmed);
    });
  }

  Future<void> _fetchAreaSuggestions(String query) async {
    final seq = ++_searchSeq;
    setState(() => _isGeocodingSearch = true);
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
        'format': 'json',
        'addressdetails': '1',
        'countrycodes': 'id',
        'limit': '5',
        'q': query,
      });
      final response = await http
          .get(
            uri,
            headers: const {
              'User-Agent': 'PUNGUT-Mobile/1.0 (https://pungut.cs.ui.ac.id)',
              'Accept-Language': 'id,en',
            },
          )
          .timeout(const Duration(seconds: 8));
      if (!mounted || seq != _searchSeq) return;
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
            _areaSuggestions = results;
            _isGeocodingSearch = false;
          });
          return;
        }
      }
      setState(() {
        _areaSuggestions = const [];
        _isGeocodingSearch = false;
      });
    } catch (_) {
      if (!mounted || seq != _searchSeq) return;
      setState(() {
        _areaSuggestions = const [];
        _isGeocodingSearch = false;
      });
    }
  }

  List<MapPoint> get _matchingPoints {
    final q = _searchQuery.trim().toLowerCase();
    if (q.length < 2) return const [];
    return _allPoints
        .where((p) {
          final title = p.title.toLowerCase();
          final loc = (p.locationName ?? '').toLowerCase();
          return title.contains(q) || loc.contains(q);
        })
        .take(5)
        .toList();
  }

  void _selectSearchPoint(MapPoint point) {
    _searchDebounce?.cancel();
    _searchSeq++;
    FocusScope.of(context).unfocus();
    setState(() {
      _areaSuggestions = const [];
      _isGeocodingSearch = false;
      _searchQuery = '';
    });
    _searchController.clear();
    _onMarkerTapped(point);
  }

  void _openPointsListSheet() {
    final points = _filteredPoints;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.72,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: PungutColors.line,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Daftar Titik (${points.length})',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: PungutColors.ink,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      icon: const Icon(Icons.close, size: 20),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: PungutColors.line),
              Expanded(
                child: ListView.separated(
                  itemCount: points.length,
                  separatorBuilder: (_, _) =>
                      const Divider(height: 1, color: PungutColors.line),
                  itemBuilder: (_, index) {
                    final point = points[index];
                    final (typeLabel, typeColor, typeIcon) =
                        switch (point.type) {
                          MapPointType.event => (
                            'Event',
                            PungutColors.green,
                            Icons.eco,
                          ),
                          MapPointType.report => (
                            point.isCleaned ? 'Bersih' : 'Laporan',
                            point.isCleaned ? Colors.blue : PungutColors.orange,
                            Icons.delete_outline,
                          ),
                          MapPointType.location => (
                            'Tersimpan',
                            const Color(0xFF7C3AED),
                            Icons.location_on,
                          ),
                        };
                    return ListTile(
                      leading: CircleAvatar(
                        radius: 18,
                        backgroundColor: typeColor.withValues(alpha: 0.14),
                        child: Icon(typeIcon, size: 18, color: typeColor),
                      ),
                      title: Text(
                        point.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: PungutColors.ink,
                        ),
                      ),
                      subtitle: Text(
                        point.locationName?.isNotEmpty == true
                            ? point.locationName!
                            : typeLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: PungutColors.muted,
                        ),
                      ),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: typeColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          typeLabel,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: typeColor,
                          ),
                        ),
                      ),
                      onTap: () {
                        Navigator.of(sheetContext).pop();
                        _onMarkerTapped(point);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _selectAreaSuggestion(PlaceSuggestion place) {
    _searchDebounce?.cancel();
    _searchSeq++;
    FocusScope.of(context).unfocus();
    final target = LatLng(place.latitude, place.longitude);
    _searchController.value = TextEditingValue(
      text: place.displayName,
      selection: TextSelection.collapsed(offset: place.displayName.length),
    );
    setState(() {
      _searchQuery = place.displayName;
      _areaSuggestions = const [];
      _isGeocodingSearch = false;
      _highlightedAreaCenter = target;
    });
    _mapController.move(target, 14);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.place_outlined, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Expanded(child: Text('Berfokus ke daerah: ${place.title}')),
          ],
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _searchAreaNominatim(String query) async {
    _searchDebounce?.cancel();
    _searchSeq++;
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _highlightedAreaCenter = null;
        _areaSuggestions = const [];
      });
      _fitAllMarkers();
      return;
    }

    setState(() {
      _isGeocodingSearch = true;
      _areaSuggestions = const [];
    });

    try {
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/search?format=json&q=${Uri.encodeQueryComponent(trimmed)}&countrycodes=id&limit=1',
      );
      final response = await http
          .get(uri, headers: {'User-Agent': 'PungutMobile/1.0'})
          .timeout(const Duration(seconds: 8));

      if (!mounted) return;

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is List && decoded.isNotEmpty) {
          final place = decoded.first as Map<String, dynamic>;
          final lat = double.tryParse(place['lat']?.toString() ?? '');
          final lon = double.tryParse(place['lon']?.toString() ?? '');
          if (lat != null && lon != null) {
            final target = LatLng(lat, lon);
            setState(() {
              _highlightedAreaCenter = target;
            });
            _mapController.move(target, 14);

            final displayName = place['display_name']?.toString() ?? trimmed;
            final shortName = displayName.split(',').take(2).join(', ').trim();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    const Icon(
                      Icons.place_outlined,
                      color: Colors.white,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text('Berfokus ke daerah: $shortName')),
                  ],
                ),
                duration: const Duration(seconds: 2),
              ),
            );
            return;
          }
        }
      }

      if (_filteredPoints.isNotEmpty) {
        _fitAllMarkers();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Daerah atau titik "$trimmed" tidak ditemukan.'),
          ),
        );
      }
    } catch (_) {
      if (mounted && _filteredPoints.isNotEmpty) {
        _fitAllMarkers();
      }
    } finally {
      if (mounted) {
        setState(() {
          _isGeocodingSearch = false;
        });
      }
    }
  }

  Future<void> _reverseGeocode(LatLng point) async {
    setState(() {
      _isReverseGeocoding = true;
      _tappedAddressName = 'Mendeteksi nama lokasi...';
    });

    try {
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse?format=json&lat=${point.latitude}&lon=${point.longitude}',
      );
      final response = await http
          .get(uri, headers: {'User-Agent': 'PungutMobile/1.0'})
          .timeout(const Duration(seconds: 8));

      if (!mounted) return;
      if (_tappedCoordinate != point) return;

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data is Map<String, dynamic> && data['display_name'] != null) {
          final shortName = data['display_name']
              .toString()
              .split(',')
              .take(3)
              .join(', ')
              .trim();
          setState(() {
            _tappedAddressName = shortName;
            _isReverseGeocoding = false;
          });
          return;
        }
      }

      setState(() {
        _tappedAddressName =
            'Titik Koordinat (${point.latitude.toStringAsFixed(5)}, ${point.longitude.toStringAsFixed(5)})';
        _isReverseGeocoding = false;
      });
    } catch (_) {
      if (mounted && _tappedCoordinate == point) {
        setState(() {
          _tappedAddressName =
              'Titik Koordinat (${point.latitude.toStringAsFixed(5)}, ${point.longitude.toStringAsFixed(5)})';
          _isReverseGeocoding = false;
        });
      }
    }
  }

  void _onMarkerTapped(MapPoint point) {
    final onLocationSelected = widget.onLocationSelected;
    if (onLocationSelected != null) {
      final locationName = point.locationName?.trim();
      onLocationSelected((
        latitude: point.latitude,
        longitude: point.longitude,
        name: locationName?.isNotEmpty == true ? locationName : point.title,
      ));
      return;
    }

    setState(() {
      _tappedCoordinate = null;
      _tappedAddressName = null;
    });
    _mapController.move(point.coordinate, math.max(13.5, 14.0));

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PointDetailSheet(
        point: point,
        onAddLocationNearby: () => _openAddLocationDialog(
          initialLat: point.latitude,
          initialLng: point.longitude,
        ),
      ),
    );
  }

  void _onMapTapped(TapPosition tapPosition, LatLng point) {
    setState(() {
      _tappedCoordinate = point;
    });
    _reverseGeocode(point);
  }

  void _confirmTappedLocation() {
    final point = _tappedCoordinate;
    final onLocationSelected = widget.onLocationSelected;
    if (point == null || onLocationSelected == null) return;

    final locationName = _isReverseGeocoding
        ? null
        : _tappedAddressName?.trim();
    final address = locationName?.startsWith('Titik Koordinat (') == true
        ? null
        : locationName;
    onLocationSelected((
      latitude: point.latitude,
      longitude: point.longitude,
      name: address?.isNotEmpty == true ? address : null,
    ));
  }

  Future<void> _openAddLocationDialog({
    String? initialName,
    double? initialLat,
    double? initialLng,
  }) async {
    final resolvedName =
        initialName ??
        (_tappedCoordinate != null && !_isReverseGeocoding
            ? _tappedAddressName
            : null);

    final result = await showDialog<bool>(
      context: context,
      builder: (_) => AddLocationDialog(
        initialName: resolvedName,
        initialLatitude: initialLat ?? _tappedCoordinate?.latitude,
        initialLongitude: initialLng ?? _tappedCoordinate?.longitude,
      ),
    );

    if (result == true) {
      setState(() {
        _tappedCoordinate = null;
        _tappedAddressName = null;
      });
      _fetchPoints();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Lokasi baru berhasil disimpan!'),
            backgroundColor: PungutColors.green,
          ),
        );
      }
    }
  }

  void _resetFilters() {
    setState(() {
      _searchController.clear();
      _searchQuery = '';
      _selectedType = null;
      _selectedCleanupStatus = null;
      _selectedCategory = null;
      _tappedCoordinate = null;
      _tappedAddressName = null;
      _highlightedAreaCenter = null;
    });
    _fitAllMarkers();
  }

  void _showLayerPicker() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pilih Tampilan Peta',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: PungutColors.ink,
                  ),
                ),
                const SizedBox(height: 10),
                for (final style in MapTileLayerStyle.values)
                  Material(
                    color: Colors.transparent,
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        _tileStyle == style
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off,
                        color: PungutColors.green,
                      ),
                      title: Text(
                        style.label,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onTap: () {
                        setState(() {
                          _tileStyle = style;
                        });
                        Navigator.of(ctx).pop();
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredPoints;

    return Scaffold(
      appBar: _isSelectionMode
          ? AppBar(title: const Text('Pilih Lokasi'))
          : null,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PageIntroHeader(
            title: 'Peta',
            subtitle:
                'Pantau titik timbulan sampah, temukan kegiatan komunitas di sekitarmu, atau tentukan titik aksi baru.',
          ),
          Expanded(
            child: Stack(
              children: [
          // 1. Interactive Map Canvas
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _defaultCenter,
              initialZoom: 12.0,
              onTap: _onMapTapped,
            ),
            children: [
              TileLayer(
                urlTemplate: _tileStyle.urlTemplate,
                tileProvider: _tileProvider,
                userAgentPackageName: 'com.pungut.pungut',
              ),

              // Area Highlight Circle (from Nominatim Search)
              if (_highlightedAreaCenter != null)
                CircleLayer(
                  circles: [
                    CircleMarker(
                      point: _highlightedAreaCenter!,
                      radius: 1200,
                      useRadiusInMeter: true,
                      color: const Color(0xFF89CDBC).withValues(alpha: 0.22),
                      borderColor: PungutColors.deepGreen,
                      borderStrokeWidth: 2,
                    ),
                  ],
                ),

              // Tapped Coordinate Radius Circle
              if (_tappedCoordinate != null)
                CircleLayer(
                  circles: [
                    CircleMarker(
                      point: _tappedCoordinate!,
                      radius: 55,
                      useRadiusInMeter: true,
                      color: const Color(0xFFA78BFA).withValues(alpha: 0.3),
                      borderColor: const Color(0xFF7C3AED),
                      borderStrokeWidth: 2,
                    ),
                  ],
                ),

              MarkerLayer(
                markers: [
                  if (_tappedCoordinate != null)
                    Marker(
                      point: _tappedCoordinate!,
                      width: 50,
                      height: 50,
                      child: GestureDetector(
                        onTap: _isSelectionMode
                            ? _confirmTappedLocation
                            : () => _openAddLocationDialog(
                                initialLat: _tappedCoordinate!.latitude,
                                initialLng: _tappedCoordinate!.longitude,
                              ),
                        child: const AnimatedScale(
                          scale: 1.1,
                          duration: Duration(milliseconds: 200),
                          child: Icon(
                            Icons.location_pin,
                            size: 46,
                            color: Colors.deepPurple,
                          ),
                        ),
                      ),
                    ),

                  for (final pt in filtered)
                    Marker(
                      point: pt.coordinate,
                      width: 44,
                      height: 44,
                      child: GestureDetector(
                        onTap: () => _onMarkerTapped(pt),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: pt.markerColor,
                              width: 2.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: pt.markerColor.withValues(alpha: 0.35),
                                blurRadius: 6,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Icon(
                            pt.markerIcon,
                            size: 22,
                            color: pt.markerColor,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),

          // 2. Top Header, Impact Bar, & Search/Filter Controls
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Impact Summary Bar
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: PungutColors.deepGreen,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: const [
                        BoxShadow(color: Colors.black12, blurRadius: 4),
                      ],
                    ),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _ImpactStat(label: 'Event', value: '$_eventCount'),
                          const SizedBox(width: 14),
                          _ImpactStat(label: 'Laporan', value: '$_reportCount'),
                          const SizedBox(width: 14),
                          _ImpactStat(label: 'Bersih', value: '$_cleanedCount'),
                          const SizedBox(width: 14),
                          _ImpactStat(
                            label: 'Tersimpan',
                            value: '$_savedLocationCount',
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),

                  // Search Bar Card
                  Card(
                    elevation: 3,
                    shadowColor: Colors.black26,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 2,
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.search, color: PungutColors.green),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              textInputAction: TextInputAction.search,
                              decoration: const InputDecoration(
                                hintText: 'Cari daerah, event, atau lokasi...',
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                isDense: true,
                                fillColor: Colors.transparent,
                                contentPadding: EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                              ),
                              onChanged: _onSearchChanged,
                              onSubmitted: _searchAreaNominatim,
                            ),
                          ),
                          if (_isGeocodingSearch)
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 6),
                              child: SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: PungutColors.green,
                                ),
                              ),
                            ),
                          if (_searchQuery.isNotEmpty)
                            IconButton(
                              icon: const Icon(Icons.close, size: 18),
                              onPressed: () {
                                _searchDebounce?.cancel();
                                _searchSeq++;
                                _searchController.clear();
                                setState(() {
                                  _searchQuery = '';
                                  _areaSuggestions = const [];
                                  _isGeocodingSearch = false;
                                  _highlightedAreaCenter = null;
                                });
                              },
                            ),
                          Container(
                            height: 24,
                            width: 1,
                            color: PungutColors.line,
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.refresh_rounded,
                              color: PungutColors.green,
                            ),
                            tooltip: 'Muat Ulang',
                            onPressed: _fetchPoints,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_matchingPoints.isNotEmpty || _areaSuggestions.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: PungutColors.line),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x18000000),
                            blurRadius: 10,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 220),
                        child: ListView(
                          shrinkWrap: true,
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          children: [
                            for (final point in _matchingPoints) ...[
                              InkWell(
                                onTap: () => _selectSearchPoint(point),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 9,
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        point.type == MapPointType.event
                                            ? Icons.eco
                                            : point.type == MapPointType.report
                                            ? Icons.delete_outline
                                            : Icons.location_on,
                                        size: 18,
                                        color: point.type == MapPointType.event
                                            ? PungutColors.green
                                            : point.type == MapPointType.report
                                            ? PungutColors.orange
                                            : const Color(0xFF7C3AED),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              point.title,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                                fontSize: 13,
                                                color: PungutColors.ink,
                                              ),
                                            ),
                                            if (point.locationName?.isNotEmpty ==
                                                true)
                                              Text(
                                                point.locationName!,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  color: PungutColors.muted,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        point.type == MapPointType.event
                                            ? 'Event'
                                            : point.type == MapPointType.report
                                            ? 'Laporan'
                                            : 'Tersimpan',
                                        style: const TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: PungutColors.deepGreen,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const Divider(height: 1, color: PungutColors.line),
                            ],
                            for (var i = 0; i < _areaSuggestions.length; i++) ...[
                              InkWell(
                                onTap: () =>
                                    _selectAreaSuggestion(_areaSuggestions[i]),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 9,
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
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
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              _areaSuggestions[i].title,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                                fontSize: 13,
                                                color: PungutColors.ink,
                                              ),
                                            ),
                                            if (_areaSuggestions[i]
                                                .subtitle
                                                .isNotEmpty) ...[
                                              const SizedBox(height: 2),
                                              Text(
                                                _areaSuggestions[i].subtitle,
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
                              ),
                              if (i < _areaSuggestions.length - 1)
                                const Divider(
                                  height: 1,
                                  color: PungutColors.line,
                                ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 6),

                  // Horizontal Filter Chips (Type, Status, Category)
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        FilterChip(
                          label: const Text('Semua'),
                          selected:
                              _selectedType == null &&
                              _selectedCleanupStatus == null &&
                              _selectedCategory == null,
                          onSelected: (_) => _resetFilters(),
                          backgroundColor: Colors.white,
                          selectedColor: PungutColors.softGreen,
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _selectedType == null
                                ? PungutColors.green
                                : PungutColors.ink,
                          ),
                        ),
                        const SizedBox(width: 6),
                        FilterChip(
                          avatar: const Icon(
                            Icons.eco,
                            size: 14,
                            color: PungutColors.green,
                          ),
                          label: const Text('Event Clean-Up'),
                          selected: _selectedType == MapPointType.event,
                          onSelected: (sel) {
                            setState(() {
                              _selectedType = sel ? MapPointType.event : null;
                              _selectedCleanupStatus = null;
                            });
                            _fitAllMarkers();
                          },
                          backgroundColor: Colors.white,
                          selectedColor: PungutColors.softGreen,
                          labelStyle: const TextStyle(fontSize: 12),
                        ),
                        const SizedBox(width: 6),
                        FilterChip(
                          avatar: const Icon(
                            Icons.delete_outline,
                            size: 14,
                            color: PungutColors.orange,
                          ),
                          label: const Text('Laporan Sampah'),
                          selected: _selectedType == MapPointType.report,
                          onSelected: (sel) {
                            setState(() {
                              _selectedType = sel ? MapPointType.report : null;
                            });
                            _fitAllMarkers();
                          },
                          backgroundColor: Colors.white,
                          selectedColor: PungutColors.softGreen,
                          labelStyle: const TextStyle(fontSize: 12),
                        ),
                        const SizedBox(width: 6),
                        FilterChip(
                          avatar: const Icon(
                            Icons.location_on,
                            size: 14,
                            color: Color(0xFF7C3AED),
                          ),
                          label: const Text('Lokasi Tersimpan'),
                          selected: _selectedType == MapPointType.location,
                          onSelected: (sel) {
                            setState(() {
                              _selectedType = sel
                                  ? MapPointType.location
                                  : null;
                              _selectedCleanupStatus = null;
                            });
                            _fitAllMarkers();
                          },
                          backgroundColor: Colors.white,
                          selectedColor: PungutColors.softGreen,
                          labelStyle: const TextStyle(fontSize: 12),
                        ),
                        const SizedBox(width: 6),
                        FilterChip(
                          label: const Text('Belum Bersih'),
                          selected: _selectedCleanupStatus == 'uncleaned',
                          onSelected: (sel) {
                            setState(() {
                              _selectedCleanupStatus = sel ? 'uncleaned' : null;
                              if (sel) _selectedType = MapPointType.report;
                            });
                            _fitAllMarkers();
                          },
                          backgroundColor: Colors.white,
                          selectedColor: Colors.red.shade100,
                          labelStyle: const TextStyle(fontSize: 12),
                        ),
                        const SizedBox(width: 6),
                        FilterChip(
                          label: const Text('Sudah Bersih'),
                          selected: _selectedCleanupStatus == 'cleaned',
                          onSelected: (sel) {
                            setState(() {
                              _selectedCleanupStatus = sel ? 'cleaned' : null;
                              if (sel) _selectedType = MapPointType.report;
                            });
                            _fitAllMarkers();
                          },
                          backgroundColor: Colors.white,
                          selectedColor: Colors.blue.shade100,
                          labelStyle: const TextStyle(fontSize: 12),
                        ),
                        for (final cat in _categoryOptions) ...[
                          const SizedBox(width: 6),
                          FilterChip(
                            label: Text(cat.value),
                            selected: _selectedCategory == cat.key,
                            onSelected: (sel) {
                              setState(() {
                                _selectedCategory = sel ? cat.key : null;
                              });
                              _fitAllMarkers();
                            },
                            backgroundColor: Colors.white,
                            selectedColor: PungutColors.softGreen,
                            labelStyle: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (!_isSelectionMode && _filteredPoints.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Material(
                        color: Colors.white,
                        elevation: 2,
                        borderRadius: BorderRadius.circular(20),
                        child: InkWell(
                          onTap: _openPointsListSheet,
                          borderRadius: BorderRadius.circular(20),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.format_list_bulleted_rounded,
                                  size: 16,
                                  color: PungutColors.deepGreen,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Daftar (${_filteredPoints.length} titik)',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: PungutColors.ink,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // 3. Floating Bottom Banner when Map is Tapped
          if (_tappedCoordinate != null)
            Positioned(
              bottom: 90,
              left: 16,
              right: 16,
              child: Card(
                elevation: 4,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.pin_drop, color: Colors.deepPurple),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _tappedAddressName ?? 'Titik Koordinat Dipilih',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '${_tappedCoordinate!.latitude.toStringAsFixed(5)}, ${_tappedCoordinate!.longitude.toStringAsFixed(5)}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: PungutColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      ElevatedButton(
                        onPressed: _isSelectionMode
                            ? _confirmTappedLocation
                            : () => _openAddLocationDialog(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: PungutColors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                        child: Text(
                          _isSelectionMode ? 'Pilih titik' : 'Simpan',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 16),
                        onPressed: () => setState(() {
                          _tappedCoordinate = null;
                          _tappedAddressName = null;
                        }),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // 4. Floating Action Controls (Layer Switcher, Fit view & Add location)
          Positioned(
            right: 16,
            bottom: 24,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                FloatingActionButton.small(
                  heroTag: 'map_layers',
                  onPressed: _showLayerPicker,
                  backgroundColor: Colors.white,
                  foregroundColor: PungutColors.ink,
                  tooltip: 'Ganti Tampilan Peta',
                  child: const Icon(Icons.layers_outlined),
                ),
                const SizedBox(height: 8),
                FloatingActionButton.small(
                  heroTag: 'fit_bounds',
                  onPressed: _fitAllMarkers,
                  backgroundColor: Colors.white,
                  foregroundColor: PungutColors.green,
                  tooltip: 'Pusatkan Peta',
                  child: const Icon(Icons.my_location),
                ),
                if (!_isSelectionMode) ...[
                  const SizedBox(height: 10),
                  FloatingActionButton.extended(
                    heroTag: 'add_location',
                    onPressed: () => _openAddLocationDialog(),
                    backgroundColor: PungutColors.green,
                    foregroundColor: Colors.white,
                    icon: const Icon(Icons.add_location_alt_rounded),
                    label: const Text(
                      'Tambah Lokasi',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // 5. Loading Indicator Overlay
          if (_isLoading)
            Positioned(
              top: 175,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const [
                      BoxShadow(color: Colors.black12, blurRadius: 6),
                    ],
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: PungutColors.green,
                        ),
                      ),
                      SizedBox(width: 10),
                      Text(
                        'Memuat titik peta...',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // 6. Error Banner
          if (_errorMessage != null)
            Positioned(
              top: 175,
              left: 20,
              right: 20,
              child: Card(
                color: Colors.red.shade50,
                elevation: 3,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline, color: Colors.red.shade700),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.red.shade800,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _fetchPoints,
                        child: const Text(
                          'Coba Lagi',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // 7. Empty State Banner
          if (!_isSelectionMode &&
              !_isLoading &&
              _errorMessage == null &&
              filtered.isEmpty &&
              !_dismissEmptyBanner)
            Positioned(
              top: 175,
              left: 24,
              right: 24,
              child: Card(
                elevation: 3,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          const Spacer(),
                          const Icon(
                            Icons.location_off_outlined,
                            size: 32,
                            color: PungutColors.muted,
                          ),
                          const Spacer(),
                          IconButton(
                            icon: const Icon(Icons.close, size: 18),
                            visualDensity: VisualDensity.compact,
                            onPressed: () =>
                                setState(() => _dismissEmptyBanner = true),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _allPoints.isEmpty
                            ? 'Belum Ada Titik Lokasi'
                            : 'Tidak Ada Titik yang Sesuai',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _allPoints.isEmpty
                            ? 'Belum ada lokasi tersimpan di server. Ketuk peta atau tekan tombol di bawah untuk menambah titik baru.'
                            : 'Coba ubah kata kunci pencarian atau reset filter peta.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12,
                          color: PungutColors.muted,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (_allPoints.isEmpty)
                        ElevatedButton.icon(
                          onPressed: () => _openAddLocationDialog(),
                          icon: const Icon(Icons.add_location_alt, size: 18),
                          label: const Text('Tambah Lokasi Pertama'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: PungutColors.green,
                            foregroundColor: Colors.white,
                          ),
                        )
                      else
                        OutlinedButton(
                          onPressed: _resetFilters,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: PungutColors.green,
                            side: const BorderSide(color: PungutColors.green),
                          ),
                          child: const Text('Reset Filter'),
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
          ),
        ],
      ),
    );
  }
}

class _ImpactStat extends StatelessWidget {
  const _ImpactStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$label: ',
          style: const TextStyle(
            fontSize: 11,
            color: Color(0xFFC1D1C2),
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
