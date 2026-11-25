import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import 'models.dart';
import 'widgets/add_location_dialog.dart';
import 'widgets/point_detail_sheet.dart';

class MapsPage extends StatefulWidget {
  const MapsPage({super.key});

  @override
  State<MapsPage> createState() => _MapsPageState();
}

class _MapsPageState extends State<MapsPage> {
  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();

  List<MapPoint> _allPoints = [];
  bool _isLoading = true;
  String? _errorMessage;

  // Filters
  String _searchQuery = '';
  MapPointType? _selectedType;
  String? _selectedCleanupStatus; // 'cleaned', 'uncleaned'
  String? _selectedCategory; // 'plastic', 'organic', 'beach', etc.

  // Selected custom tapped coordinate
  LatLng? _tappedCoordinate;

  static const LatLng _defaultCenter = LatLng(-6.2088, 106.8456); // Jakarta

  @override
  void initState() {
    super.initState();
    _fetchPoints();
  }

  @override
  void dispose() {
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
        });

        // Center map to points if available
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
      // Search text filter
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final matchTitle = p.title.toLowerCase().contains(q);
        final matchDesc = p.description.toLowerCase().contains(q);
        final matchLoc = p.locationName?.toLowerCase().contains(q) ?? false;
        final matchCat = p.category?.toLowerCase().contains(q) ?? false;
        if (!matchTitle && !matchDesc && !matchLoc && !matchCat) return false;
      }

      // Type filter
      if (_selectedType != null && p.type != _selectedType) {
        return false;
      }

      // Cleanup status filter (only relevant for reports)
      if (_selectedCleanupStatus != null) {
        if (p.type == MapPointType.report) {
          final isCleaned = p.isCleaned;
          if (_selectedCleanupStatus == 'cleaned' && !isCleaned) return false;
          if (_selectedCleanupStatus == 'uncleaned' && isCleaned) return false;
        } else {
          return false;
        }
      }

      // Category filter
      if (_selectedCategory != null) {
        final cat = p.category?.toLowerCase() ?? '';
        if (!cat.contains(_selectedCategory!.toLowerCase())) return false;
      }

      return true;
    }).toList();
  }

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

  void _onMarkerTapped(MapPoint point) {
    setState(() {
      _tappedCoordinate = null;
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
  }

  Future<void> _openAddLocationDialog({double? initialLat, double? initialLng}) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => AddLocationDialog(
        initialLatitude: initialLat ?? _tappedCoordinate?.latitude,
        initialLongitude: initialLng ?? _tappedCoordinate?.longitude,
      ),
    );

    if (result == true) {
      setState(() {
        _tappedCoordinate = null;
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
    });
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredPoints;

    return Scaffold(
      body: Stack(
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
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.pungut.pungut',
              ),
              MarkerLayer(
                markers: [
                  // Tapped Coordinate Indicator Pin
                  if (_tappedCoordinate != null)
                    Marker(
                      point: _tappedCoordinate!,
                      width: 50,
                      height: 50,
                      child: GestureDetector(
                        onTap: () => _openAddLocationDialog(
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

                  // Point Markers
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
                            border: Border.all(color: pt.markerColor, width: 2.5),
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

          // 2. Top Header & Search/Filter Controls
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Search Bar Card
                  Card(
                    elevation: 3,
                    shadowColor: Colors.black26,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                      child: Row(
                        children: [
                          const Icon(Icons.search, color: PungutColors.green),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              decoration: const InputDecoration(
                                hintText: 'Cari event, laporan, lokasi...',
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                isDense: true,
                                fillColor: Colors.transparent,
                                contentPadding: EdgeInsets.symmetric(vertical: 10),
                              ),
                              onChanged: (val) {
                                setState(() {
                                  _searchQuery = val.trim();
                                });
                              },
                            ),
                          ),
                          if (_searchQuery.isNotEmpty)
                            IconButton(
                              icon: const Icon(Icons.close, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  _searchQuery = '';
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
                            icon: const Icon(Icons.refresh_rounded, color: PungutColors.green),
                            tooltip: 'Muat Ulang',
                            onPressed: _fetchPoints,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),

                  // Horizontal Filter Chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        // Tipe Filters
                        FilterChip(
                          label: const Text('Semua'),
                          selected: _selectedType == null && _selectedCleanupStatus == null && _selectedCategory == null,
                          onSelected: (_) => _resetFilters(),
                          backgroundColor: Colors.white,
                          selectedColor: PungutColors.softGreen,
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _selectedType == null ? PungutColors.green : PungutColors.ink,
                          ),
                        ),
                        const SizedBox(width: 6),
                        FilterChip(
                          avatar: const Icon(Icons.eco, size: 14, color: PungutColors.green),
                          label: const Text('Event Clean-Up'),
                          selected: _selectedType == MapPointType.event,
                          onSelected: (sel) {
                            setState(() {
                              _selectedType = sel ? MapPointType.event : null;
                              _selectedCleanupStatus = null;
                            });
                          },
                          backgroundColor: Colors.white,
                          selectedColor: PungutColors.softGreen,
                          labelStyle: const TextStyle(fontSize: 12),
                        ),
                        const SizedBox(width: 6),
                        FilterChip(
                          avatar: const Icon(Icons.delete_outline, size: 14, color: PungutColors.orange),
                          label: const Text('Laporan Sampah'),
                          selected: _selectedType == MapPointType.report,
                          onSelected: (sel) {
                            setState(() {
                              _selectedType = sel ? MapPointType.report : null;
                            });
                          },
                          backgroundColor: Colors.white,
                          selectedColor: PungutColors.softGreen,
                          labelStyle: const TextStyle(fontSize: 12),
                        ),
                        const SizedBox(width: 6),
                        FilterChip(
                          avatar: const Icon(Icons.location_on, size: 14, color: Color(0xFF7C3AED)),
                          label: const Text('Lokasi Tersimpan'),
                          selected: _selectedType == MapPointType.location,
                          onSelected: (sel) {
                            setState(() {
                              _selectedType = sel ? MapPointType.location : null;
                              _selectedCleanupStatus = null;
                            });
                          },
                          backgroundColor: Colors.white,
                          selectedColor: PungutColors.softGreen,
                          labelStyle: const TextStyle(fontSize: 12),
                        ),
                        const SizedBox(width: 6),

                        // Status Filters
                        FilterChip(
                          label: const Text('Belum Bersih'),
                          selected: _selectedCleanupStatus == 'uncleaned',
                          onSelected: (sel) {
                            setState(() {
                              _selectedCleanupStatus = sel ? 'uncleaned' : null;
                              if (sel) _selectedType = MapPointType.report;
                            });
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
                          },
                          backgroundColor: Colors.white,
                          selectedColor: Colors.blue.shade100,
                          labelStyle: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 3. Floating Bottom Banner when Map is Tapped
          if (_tappedCoordinate != null)
            Positioned(
              bottom: 90,
              left: 20,
              right: 20,
              child: Card(
                elevation: 4,
                color: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(
                    children: [
                      const Icon(Icons.pin_drop, color: Colors.deepPurple),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'Titik Koordinat Dipilih',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                            ),
                            Text(
                              '${_tappedCoordinate!.latitude.toStringAsFixed(5)}, ${_tappedCoordinate!.longitude.toStringAsFixed(5)}',
                              style: const TextStyle(fontSize: 11, color: PungutColors.muted),
                            ),
                          ],
                        ),
                      ),
                      ElevatedButton(
                        onPressed: () => _openAddLocationDialog(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: PungutColors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          visualDensity: VisualDensity.compact,
                        ),
                        child: const Text('Simpan Lokasi', style: TextStyle(fontSize: 12)),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 16),
                        onPressed: () => setState(() => _tappedCoordinate = null),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // 4. Floating Action Controls (Fit view & Add location)
          Positioned(
            right: 16,
            bottom: 24,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FloatingActionButton.small(
                  heroTag: 'fit_bounds',
                  onPressed: _fitAllMarkers,
                  backgroundColor: Colors.white,
                  foregroundColor: PungutColors.green,
                  tooltip: 'Pusatkan Peta',
                  child: const Icon(Icons.my_location),
                ),
                const SizedBox(height: 10),
                FloatingActionButton.extended(
                  heroTag: 'add_location',
                  onPressed: () => _openAddLocationDialog(),
                  backgroundColor: PungutColors.green,
                  foregroundColor: Colors.white,
                  icon: const Icon(Icons.add_location_alt_rounded),
                  label: const Text('Tambah Lokasi', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),

          // 5. Loading Indicator Overlay
          if (_isLoading)
            Positioned(
              top: 140,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6)],
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: PungutColors.green),
                      ),
                      SizedBox(width: 10),
                      Text('Memuat titik peta...', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ),
            ),

          // 6. Error Banner
          if (_errorMessage != null)
            Positioned(
              top: 140,
              left: 20,
              right: 20,
              child: Card(
                color: Colors.red.shade50,
                elevation: 3,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline, color: Colors.red.shade700),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: TextStyle(fontSize: 12, color: Colors.red.shade800),
                        ),
                      ),
                      TextButton(
                        onPressed: _fetchPoints,
                        child: const Text('Coba Lagi', style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // 7. Empty State Banner
          if (!_isLoading && _errorMessage == null && filtered.isEmpty)
            Positioned(
              top: 140,
              left: 24,
              right: 24,
              child: Card(
                elevation: 3,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.location_off_outlined, size: 36, color: PungutColors.muted),
                      const SizedBox(height: 8),
                      const Text(
                        'Tidak Ada Titik yang Sesuai',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Coba ubah kata kunci pencarian atau reset filter peta.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: PungutColors.muted),
                      ),
                      const SizedBox(height: 10),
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
    );
  }
}
