class CleanupEvent {
  const CleanupEvent({
    required this.id,
    required this.title,
    this.description = '',
    this.locationName = '',
    this.latitude,
    this.longitude,
    this.eventDate,
    this.eventEnd,
    this.quota = 0,
    this.category = 'other',
    this.categoryLabel = 'Lainnya',
    this.status = 'published',
    this.statusLabel = 'Published',
    this.coverImage,
    this.organizerNotes = '',
    this.lifecycleStatus = 'not_started',
    this.lifecycleStatusLabel = 'Belum Dimulai',
    this.organizer = '',
    this.organizerDisplayName = '',
    this.participantCount = 0,
    this.isJoined = false,
    this.isOwner = false,
    this.canJoin = false,
    this.canCancelJoin = false,
    this.isArchived = false,
  });

  final int id;
  final String title;
  final String description;
  final String locationName;
  final double? latitude;
  final double? longitude;
  final DateTime? eventDate;
  final DateTime? eventEnd;
  final int quota;
  final String category;
  final String categoryLabel;
  final String status;
  final String statusLabel;
  final String? coverImage;
  final String organizerNotes;
  final String lifecycleStatus;
  final String lifecycleStatusLabel;
  final String organizer;
  final String organizerDisplayName;
  final int participantCount;
  final bool isJoined;
  final bool isOwner;
  final bool canJoin;
  final bool canCancelJoin;
  final bool isArchived;

  factory CleanupEvent.fromJson(Object? value) {
    final json = _asMap(value, 'Data event dari server bukan objek JSON.');
    final category = _readText(json['category']) ?? 'other';
    final lifecycle = _readText(json['lifecycle_status']) ?? 'not_started';
    final status = _readText(json['status']) ?? 'published';
    return CleanupEvent(
      id:
          _readInt(json['id']) ??
          (throw const FormatException('ID event tidak tersedia.')),
      title: _readText(json['title']) ?? 'Event tanpa judul',
      description: _readText(json['description']) ?? '',
      locationName: _readText(json['location_name']) ?? '',
      latitude: _readDouble(json['latitude']),
      longitude: _readDouble(json['longitude']),
      eventDate: _readDate(json['event_date']),
      quota: _readInt(json['quota']) ?? 0,
      organizer:
          _readText(json['creator_name']) ?? _readText(json['organizer']),
      categoryLabel:
          _readText(json['category_label']) ?? _categoryName(category),
      status: status,
      statusLabel: _readText(json['status_label']) ?? _statusName(status),
      coverImage: _readText(json['cover_image']),
      organizerNotes: _readText(json['organizer_notes']) ?? '',
      lifecycleStatus: lifecycle,
      lifecycleStatusLabel:
          _readText(json['lifecycle_status_label']) ??
          _lifecycleName(lifecycle),
      organizer: _readText(json['organizer']) ?? '',
      organizerDisplayName:
          _readText(json['organizer_display_name']) ??
          _readText(json['organizer']) ??
          '',
      participantCount: _readInt(json['participant_count']) ?? 0,
      isJoined: json['is_joined'] == true,
      isOwner: json['is_owner'] == true,
      canJoin: json['can_join'] == true,
      canCancelJoin: json['can_cancel_join'] == true,
      isArchived: json['is_archived'] == true,
    );
  }

  static List<CleanupEvent> listFromJson(Object? value) {
    final rows = _listPayload(
      value,
      'Format daftar event dari server tidak sesuai.',
    );
    return [for (final row in rows) CleanupEvent.fromJson(row)];
  }
}

class LocationReport {
  const LocationReport({
    required this.id,
    required this.title,
    this.reporter = '',
    this.reporterDisplayName = '',
    this.isOwner = false,
    this.locationName = '',
    this.description = '',
    this.category = 'mixed',
    this.categoryLabel = 'Sampah Umum',
    this.urgency = 'medium',
    this.urgencyLabel = 'Segera',
    this.latitude,
    this.longitude,
    this.photo,
    this.photoFile,
    this.cleanupStatus = 'reported',
    this.cleanupStatusLabel = 'Belum dibersihkan',
    this.collectedWeightKg,
    this.cleanupNotes = '',
    this.verificationStatus = 'pending',
    this.verificationStatusLabel = 'Pending',
    this.reviewedAt,
    this.submissionKey = '',
    this.isVerifiedContribution = false,
    this.createdAt,
  });

  final int id;
  final String title;
  final String reporter;
  final String reporterDisplayName;
  final bool isOwner;
  final String locationName;
  final String description;
  final String category;
  final String categoryLabel;
  final String urgency;
  final String urgencyLabel;
  final double? latitude;
  final double? longitude;
  final String? photo;
  final String? photoFile;
  final String cleanupStatus;
  final String cleanupStatusLabel;
  final double? collectedWeightKg;
  final String cleanupNotes;
  final String verificationStatus;
  final String verificationStatusLabel;
  final DateTime? reviewedAt;
  final String submissionKey;
  final bool isVerifiedContribution;
  final DateTime? createdAt;

  factory LocationReport.fromJson(Object? value) {
    final json = _asMap(value, 'Data laporan dari server bukan objek JSON.');
    final category = _readText(json['category']) ?? 'mixed';
    final urgency = _readText(json['urgency']) ?? 'medium';
    final cleanupStatus = _readText(json['cleanup_status']) ?? 'reported';
    final verificationStatus =
        _readText(json['verification_status']) ?? 'pending';
    return LocationReport(
      id:
          _readInt(json['id']) ??
          (throw const FormatException('ID laporan tidak tersedia.')),
      title: _readText(json['title']) ?? _categoryName(category),
      reporter: _readText(json['reporter']) ?? '',
      reporterDisplayName:
          _readText(json['reporter_display_name']) ??
          _readText(json['reporter']) ??
          '',
      isOwner: json['is_owner'] == true,
      locationName: _readText(json['location_name']) ?? '',
      description: _readText(json['description']) ?? '',
      category: category,
      categoryLabel:
          _readText(json['category_label']) ?? _categoryName(category),
      urgency: urgency,
      urgencyLabel: _readText(json['urgency_label']) ?? _urgencyName(urgency),
      latitude: _readDouble(json['latitude']),
      longitude: _readDouble(json['longitude']),
      photo: _readText(json['photo']),
      photoFile: _readText(json['photo_file']),
      cleanupStatus: cleanupStatus,
      cleanupStatusLabel:
          _readText(json['cleanup_status_label']) ??
          _cleanupName(cleanupStatus),
      collectedWeightKg: _readDouble(json['collected_weight_kg']),
      cleanupNotes: _readText(json['cleanup_notes']) ?? '',
      verificationStatus: verificationStatus,
      verificationStatusLabel:
          _readText(json['verification_status_label']) ??
          _verificationName(verificationStatus),
      reviewedAt: _readDate(json['reviewed_at']),
      submissionKey: _readText(json['submission_key']) ?? '',
      isVerifiedContribution: json['is_verified_contribution'] == true,
      createdAt: _readDate(json['created_at']),
    );
  }

  static List<LocationReport> listFromJson(Object? value) {
    final rows = _listPayload(
      value,
      'Format daftar laporan dari server tidak sesuai.',
    );
    return [for (final row in rows) LocationReport.fromJson(row)];
  }
}

class EventComment {
  const EventComment({
    required this.id,
    required this.content,
    this.user = '',
    this.authorDisplayName = '',
    this.createdAt,
    this.likeCount = 0,
    this.isLiked = false,
  });

  final int id;
  final String user;
  final String authorDisplayName;
  final String content;
  final DateTime? createdAt;
  final int likeCount;
  final bool isLiked;

  factory EventComment.fromJson(Object? value) {
    final json = _asMap(value, 'Data komentar dari server bukan objek JSON.');
    return EventComment(
      id:
          _readInt(json['id']) ??
          (throw const FormatException('ID komentar tidak tersedia.')),
      user: _readText(json['user']) ?? '',
      authorDisplayName:
          _readText(json['author_display_name']) ??
          _readText(json['user']) ??
          '',
      content: _readText(json['content']) ?? '',
      createdAt: _readDate(json['created_at']),
      likeCount: _readInt(json['like_count']) ?? 0,
      isLiked: json['is_liked'] == true,
    );
  }

  EventComment copyWith({bool? isLiked, int? likeCount}) => EventComment(
    id: id,
    user: user,
    authorDisplayName: authorDisplayName,
    content: content,
    createdAt: createdAt,
    likeCount: likeCount ?? this.likeCount,
    isLiked: isLiked ?? this.isLiked,
  );

  static List<EventComment> listFromJson(Object? value) {
    final rows = _listPayload(
      value,
      'Format daftar komentar dari server tidak sesuai.',
    );
    return [for (final row in rows) EventComment.fromJson(row)];
  }
}

Map<String, dynamic> _asMap(Object? value, String message) {
  if (value is! Map) throw FormatException(message);
  return Map<String, dynamic>.from(value);
}

List<dynamic> _listPayload(Object? value, String message) {
  if (value is List) return value;
  if (value is Map && value['results'] is List) {
    return value['results'] as List<dynamic>;
  }
  throw FormatException(message);
}

String? _readText(Object? value) {
  if (value is! String) return null;
  final text = value.trim();
  return text.isEmpty ? null : text;
}

int? _readInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

double? _readDouble(Object? value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}

DateTime? _readDate(Object? value) {
  if (value is! String || value.trim().isEmpty) return null;
  return DateTime.tryParse(value);
}

String _categoryName(String value) => switch (value) {
  'beach' => 'Pantai',
  'river' => 'Sungai',
  'park' => 'Taman kota',
  'forest' => 'Hutan',
  'plastic' => 'Sampah Plastik',
  'hazardous' => 'Berbahaya',
  'waterway' => 'Sungai / Pantai',
  'organic' => 'Organik',
  'other' => 'Lainnya',
  _ => 'Sampah Umum',
};

String _statusName(String value) =>
    value == 'draft' ? 'Draf' : 'Dipublikasikan';

String _lifecycleName(String value) => switch (value) {
  'ongoing' => 'Sedang Berlangsung',
  'completed' => 'Selesai',
  _ => 'Belum Dimulai',
};

String _urgencyName(String value) => switch (value) {
  'low' => 'Biasa',
  'high' => 'Mendesak',
  _ => 'Segera',
};

String _cleanupName(String value) =>
    value == 'cleaned' ? 'Sudah dilakukan clean-up' : 'Belum dibersihkan';

String _verificationName(String value) => switch (value) {
  'verified' => 'Verified',
  'rejected' => 'Rejected',
  _ => 'Pending',
};
