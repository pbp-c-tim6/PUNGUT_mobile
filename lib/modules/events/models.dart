class CleanupEvent {
  const CleanupEvent({
    this.title,
    this.description,
    this.locationName,
    this.eventDate,
    this.quota,
    this.organizer,
    this.categoryLabel,
    this.lifecycleStatusLabel,
  });

  final String? title;
  final String? description;
  final String? locationName;
  final DateTime? eventDate;
  final int? quota;
  final String? organizer;
  final String? categoryLabel;
  final String? lifecycleStatusLabel;

  factory CleanupEvent.fromJson(Object? value) {
    if (value is! Map) {
      throw const FormatException('Data event dari server bukan objek JSON.');
    }
    final json = Map<String, dynamic>.from(value);

    return CleanupEvent(
      title: _readText(json['title']),
      description: _readText(json['description']),
      locationName: _readText(json['location_name']),
      eventDate: _readDate(json['event_date']),
      quota: _readInt(json['quota']),
      organizer:
          _readText(json['creator_name']) ?? _readText(json['organizer']),
      categoryLabel:
          _readText(json['category_label']) ?? _readText(json['category']),
      lifecycleStatusLabel:
          _readText(json['lifecycle_status_label']) ??
          _readText(json['lifecycle_status']),
    );
  }

  static List<CleanupEvent> listFromJson(Object? value) {
    final Object? rows;
    if (value is List) {
      rows = value;
    } else if (value is Map && value['results'] is List) {
      // Menerima format pagination DRF jika konfigurasi backend berubah.
      rows = value['results'];
    } else {
      throw const FormatException(
        'Format daftar event dari server tidak sesuai.',
      );
    }

    return [for (final row in rows as List) CleanupEvent.fromJson(row)];
  }

  static String? _readText(Object? value) {
    if (value is! String) return null;
    final text = value.trim();
    return text.isEmpty ? null : text;
  }

  static DateTime? _readDate(Object? value) {
    if (value is! String || value.trim().isEmpty) return null;
    return DateTime.tryParse(value);
  }

  static int? _readInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }
}
