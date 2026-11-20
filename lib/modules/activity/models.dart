/// Model data modul 4 (Activity & Feed), dibentuk dari respons JSON /api/activity/.
library;

class ActivityItem {
  const ActivityItem({
    required this.id,
    required this.userId,
    required this.authorName,
    required this.authorUsername,
    required this.authorAvatarUrl,
    required this.title,
    required this.description,
    required this.location,
    required this.durationMinutes,
    required this.wasteCollected,
    required this.volunteersCount,
    required this.distanceCovered,
    required this.wasteCategory,
    required this.categoryLabel,
    required this.photoUrl,
    required this.viewsCount,
    required this.verificationStatus,
    required this.eventTitle,
    required this.likeCount,
    required this.commentCount,
    required this.isLiked,
    required this.createdAt,
  });

  final int id;
  final int userId;
  final String authorName;
  final String authorUsername;
  final String? authorAvatarUrl;
  final String title;
  final String description;
  final String location;
  final int durationMinutes;
  final double wasteCollected;
  final int volunteersCount;
  final double distanceCovered;
  final String wasteCategory;
  final String categoryLabel;
  final String? photoUrl;
  final int viewsCount;
  final String verificationStatus;
  final String? eventTitle;
  final int likeCount;
  final int commentCount;
  final bool isLiked;
  final DateTime createdAt;

  String get authorInitials {
    final parts = authorName.split(' ').where((p) => p.isNotEmpty);
    if (parts.isEmpty) return 'U';
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  factory ActivityItem.fromJson(Map<String, dynamic> json) => ActivityItem(
        id: json['id'] as int,
        userId: json['user_id'] as int,
        authorName: (json['author_name'] as String?)?.isNotEmpty == true
            ? json['author_name'] as String
            : (json['author_username'] as String? ?? 'Pengguna'),
        authorUsername: json['author_username'] as String? ?? 'pengguna',
        authorAvatarUrl: json['author_avatar_url'] as String?,
        title: (json['title'] as String?)?.isNotEmpty == true
            ? json['title'] as String
            : 'Aktivitas clean-up',
        description: (json['description'] as String?) ?? '',
        location: (json['location'] as String?)?.isNotEmpty == true
            ? json['location'] as String
            : 'Greenway Trail',
        durationMinutes: json['duration_minutes'] as int? ?? 0,
        wasteCollected: (json['waste_collected'] as num?)?.toDouble() ?? 0.0,
        volunteersCount: json['volunteers_count'] as int? ?? 1,
        distanceCovered: (json['distance_covered'] as num?)?.toDouble() ?? 0.0,
        wasteCategory: json['waste_category'] as String? ?? 'mixed',
        categoryLabel: json['category_label'] as String? ?? 'Campuran',
        photoUrl: json['photo_url'] as String?,
        viewsCount: json['views_count'] as int? ?? 0,
        verificationStatus: json['verification_status'] as String? ?? 'not_required',
        eventTitle: json['event_title'] as String?,
        likeCount: json['like_count'] as int? ?? 0,
        commentCount: json['comment_count'] as int? ?? 0,
        isLiked: json['is_liked'] as bool? ?? false,
        createdAt: DateTime.tryParse(json['created_at'] as String? ?? '')?.toLocal() ?? DateTime.now(),
      );
}
