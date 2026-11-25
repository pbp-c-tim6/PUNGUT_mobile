import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../core/theme.dart';

enum MapPointType {
  event,
  report,
  location;

  String get label {
    switch (this) {
      case MapPointType.event:
        return 'Event Clean-Up';
      case MapPointType.report:
        return 'Laporan Sampah';
      case MapPointType.location:
        return 'Lokasi Tersimpan';
    }
  }
}

class MapPoint {
  const MapPoint({
    required this.id,
    required this.type,
    required this.title,
    required this.description,
    required this.latitude,
    required this.longitude,
    this.category,
    this.categoryDisplay,
    this.cleanupStatus,
    this.cleanupStatusDisplay,
    this.urgency,
    this.urgencyDisplay,
    this.photoUrl,
    this.createdAt,
    this.creator,
    this.quota,
    this.locationName,
  });

  final int id;
  final MapPointType type;
  final String title;
  final String description;
  final double latitude;
  final double longitude;
  final String? category;
  final String? categoryDisplay;
  final String? cleanupStatus;
  final String? cleanupStatusDisplay;
  final String? urgency;
  final String? urgencyDisplay;
  final String? photoUrl;
  final DateTime? createdAt;
  final String? creator;
  final int? quota;
  final String? locationName;

  LatLng get coordinate => LatLng(latitude, longitude);

  bool get isCleaned => cleanupStatus?.toLowerCase() == 'cleaned';

  Color get markerColor {
    switch (type) {
      case MapPointType.event:
        return PungutColors.green;
      case MapPointType.report:
        return isCleaned ? const Color(0xFF0284C7) : PungutColors.orange;
      case MapPointType.location:
        return const Color(0xFF7C3AED);
    }
  }

  IconData get markerIcon {
    switch (type) {
      case MapPointType.event:
        return Icons.eco_rounded;
      case MapPointType.report:
        return isCleaned
            ? Icons.check_circle_rounded
            : Icons.report_problem_rounded;
      case MapPointType.location:
        return Icons.location_on_rounded;
    }
  }

  String get effectiveCategory => categoryDisplay ?? category ?? 'Umum';

  String get effectiveStatus {
    switch (type) {
      case MapPointType.event:
        return 'Kegiatan Aktif';
      case MapPointType.report:
        return cleanupStatusDisplay ?? (isCleaned ? 'Selesai Bersih' : 'Belum Dibersihkan');
      case MapPointType.location:
        return 'Titik Lokasi';
    }
  }

  static double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  factory MapPoint.fromLocationJson(Map<String, dynamic> json) {
    final lat = _parseDouble(json['latitude']) ?? 0.0;
    final lng = _parseDouble(json['longitude']) ?? 0.0;
    DateTime? created;
    if (json['created_at'] != null) {
      created = DateTime.tryParse(json['created_at'].toString());
    }

    return MapPoint(
      id: (json['id'] as num?)?.toInt() ?? 0,
      type: MapPointType.location,
      title: json['name']?.toString() ?? 'Lokasi Tersimpan',
      description: json['description']?.toString() ?? '',
      latitude: lat,
      longitude: lng,
      createdAt: created,
    );
  }

  factory MapPoint.fromEventJson(Map<String, dynamic> json) {
    final lat = _parseDouble(json['latitude']) ?? 0.0;
    final lng = _parseDouble(json['longitude']) ?? 0.0;
    return MapPoint(
      id: (json['id'] as num?)?.toInt() ?? 0,
      type: MapPointType.event,
      title: json['title']?.toString() ?? 'Event Clean-up',
      description: json['description']?.toString() ?? '',
      latitude: lat,
      longitude: lng,
      category: json['category']?.toString(),
      categoryDisplay: json['category_display']?.toString(),
      quota: (json['quota'] as num?)?.toInt(),
      creator: json['creator']?.toString(),
      locationName: json['location_name']?.toString(),
      photoUrl: json['cover_image']?.toString(),
    );
  }

  factory MapPoint.fromReportJson(Map<String, dynamic> json) {
    final lat = _parseDouble(json['latitude']) ?? 0.0;
    final lng = _parseDouble(json['longitude']) ?? 0.0;
    final rawStatus = json['cleanup_status']?.toString();

    return MapPoint(
      id: (json['id'] as num?)?.toInt() ?? 0,
      type: MapPointType.report,
      title: json['location_name']?.toString() ?? 'Laporan Titik Sampah',
      description: json['description']?.toString() ?? '',
      latitude: lat,
      longitude: lng,
      category: json['category']?.toString(),
      categoryDisplay: json['category_display']?.toString(),
      cleanupStatus: rawStatus,
      cleanupStatusDisplay: json['cleanup_status_display']?.toString(),
      urgency: json['urgency']?.toString(),
      urgencyDisplay: json['urgency_display']?.toString(),
      photoUrl: json['photo_file']?.toString() ?? json['photo']?.toString(),
      locationName: json['location_name']?.toString(),
    );
  }
}
