/// Model data modul 5, dibentuk dari JSON /api/gamification/.
library;

class LeaderboardEntry {
  const LeaderboardEntry({
    required this.rank,
    required this.userId,
    required this.username,
    required this.name,
    required this.avatarUrl,
    required this.cleanups,
    required this.impactKg,
    required this.points,
  });

  final int rank;
  final int userId;
  final String username;
  final String name;
  final String? avatarUrl;
  final int cleanups;
  final double impactKg;
  final int points;

  String get initials => name
      .split(' ')
      .where((p) => p.isNotEmpty)
      .take(2)
      .map((p) => p[0].toUpperCase())
      .join();

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) => LeaderboardEntry(
        rank: json['rank'] as int,
        userId: json['user_id'] as int,
        username: json['username'] as String,
        name: json['name'] as String,
        avatarUrl: json['avatar_url'] as String?,
        cleanups: json['cleanups'] as int,
        impactKg: (json['impact_kg'] as num).toDouble(),
        points: json['points'] as int,
      );
}

class Leaderboard {
  const Leaderboard({
    required this.period,
    required this.needsNeighborhood,
    required this.participantCount,
    required this.totalWasteKg,
    required this.totalPoints,
    required this.entries,
  });

  final String period;
  final bool needsNeighborhood;
  final int participantCount;
  final double totalWasteKg;
  final int totalPoints;
  final List<LeaderboardEntry> entries;

  factory Leaderboard.fromJson(Map<String, dynamic> json) => Leaderboard(
        period: json['period'] as String,
        needsNeighborhood: json['needs_neighborhood'] as bool,
        participantCount: json['participant_count'] as int,
        totalWasteKg: (json['total_waste_kg'] as num).toDouble(),
        totalPoints: json['total_points'] as int,
        entries: [
          for (final row in json['results'] as List)
            LeaderboardEntry.fromJson(row as Map<String, dynamic>),
        ],
      );
}

class AppNotification {
  AppNotification({
    required this.id,
    required this.category,
    required this.categoryLabel,
    required this.title,
    required this.message,
    required this.isRead,
    required this.createdAt,
  });

  final int id;
  final String category;
  final String categoryLabel;
  final String title;
  final String message;
  bool isRead;
  final DateTime createdAt;

  factory AppNotification.fromJson(Map<String, dynamic> json) => AppNotification(
        id: json['id'] as int,
        category: json['category'] as String,
        categoryLabel: json['category_label'] as String,
        title: json['title'] as String,
        message: (json['message'] as String?) ?? '',
        isRead: json['is_read'] as bool,
        createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
      );
}
