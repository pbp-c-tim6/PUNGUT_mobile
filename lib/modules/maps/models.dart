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

enum MapTileLayerStyle {
  osmStandard(
    'OpenStreetMap (Resmi)',
    'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
  ),
  esriStreets(
    'Esri Street Map (Modern)',
    'https://server.arcgisonline.com/ArcGIS/rest/services/World_Street_Map/MapServer/tile/{z}/{y}/{x}',
  ),
  osmHot(
    'Humanitarian OSM (Kontras)',
    'https://a.tile.openstreetmap.fr/hot/{z}/{x}/{y}.png',
  );

  const MapTileLayerStyle(this.label, this.urlTemplate);

  final String label;
  final String urlTemplate;
}

class EventActivityItem {
  const EventActivityItem({
    required this.id,
    required this.user,
    this.userId,
    required this.title,
    required this.durationMinutes,
    required this.description,
    required this.date,
    required this.verificationStatus,
  });

  final int id;
  final String user;
  final int? userId;
  final String title;
  final int durationMinutes;
  final String description;
  final String date;
  final String verificationStatus;

  factory EventActivityItem.fromJson(Map<String, dynamic> json) {
    return EventActivityItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      user: json['user']?.toString() ?? 'Relawan',
      userId: (json['user_id'] as num?)?.toInt(),
      title: json['title']?.toString() ?? 'Aktivitas Clean-Up',
      durationMinutes: (json['duration_minutes'] as num?)?.toInt() ?? 0,
      description: json['description']?.toString() ?? '',
      date: json['date']?.toString() ?? '',
      verificationStatus: json['verification_status']?.toString() ?? 'Tercatat',
    );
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
    this.eventDate,
    this.lifecycleStatusDisplay,
    this.activityCount,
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
  final String? eventDate;
  final String? lifecycleStatusDisplay;
  final int? activityCount;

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
        return lifecycleStatusDisplay ?? 'Kegiatan Aktif';
      case MapPointType.report:
        return cleanupStatusDisplay ??
            (isCleaned ? 'Selesai Bersih' : 'Belum Dibersihkan');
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
      eventDate: json['event_date']?.toString(),
      lifecycleStatusDisplay: json['lifecycle_status_display']?.toString(),
      activityCount: (json['activity_count'] as num?)?.toInt(),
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
