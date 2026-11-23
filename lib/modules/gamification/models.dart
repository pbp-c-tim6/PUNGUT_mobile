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

class StreakInfo {
  const StreakInfo({
    required this.current,
    required this.building,
    required this.longest,
    required this.minWeeks,
    required this.activeThisWeek,
    required this.stageLabel,
    required this.nextLabel,
    required this.weeksToNext,
  });

  final int current;
  final int building;
  final int longest;
  final int minWeeks;
  final bool activeThisWeek;
  final String stageLabel;
  final String nextLabel;
  final int weeksToNext;

  factory StreakInfo.fromJson(Map<String, dynamic> json) => StreakInfo(
        current: json['current'] as int,
        building: json['building'] as int,
        longest: json['longest'] as int,
        minWeeks: json['min_weeks'] as int,
        activeThisWeek: json['active_this_week'] as bool,
        stageLabel: json['stage_label'] as String,
        nextLabel: json['next_label'] as String,
        weeksToNext: json['weeks_to_next'] as int,
      );
}

class BadgeInfo {
  const BadgeInfo({
    required this.name,
    required this.description,
    required this.target,
    required this.current,
    required this.unit,
    required this.earned,
  });

  final String name;
  final String description;
  final int target;
  final double? current; // null = datanya belum tersedia di server
  final String? unit;
  final bool earned;

  double get progress => earned ? 1 : ((current ?? 0) / target).clamp(0, 1).toDouble();

  factory BadgeInfo.fromJson(Map<String, dynamic> json) => BadgeInfo(
        name: json['name'] as String,
        description: json['description'] as String,
        target: json['target'] as int,
        current: (json['current'] as num?)?.toDouble(),
        unit: json['unit'] as String?,
        earned: json['earned'] as bool,
      );
}

class BadgeOverview {
  const BadgeOverview({
    required this.earnedCount,
    required this.totalCount,
    required this.nextBadge,
    required this.streak,
    required this.badges,
  });

  final int earnedCount;
  final int totalCount;
  final BadgeInfo? nextBadge;
  final StreakInfo streak;
  final List<BadgeInfo> badges;

  factory BadgeOverview.fromJson(Map<String, dynamic> json) => BadgeOverview(
        earnedCount: json['earned_count'] as int,
        totalCount: json['total_count'] as int,
        nextBadge: json['next_badge'] == null
            ? null
            : BadgeInfo.fromJson(json['next_badge'] as Map<String, dynamic>),
        streak: StreakInfo.fromJson(json['streak'] as Map<String, dynamic>),
        badges: [
          for (final row in json['results'] as List)
            BadgeInfo.fromJson(row as Map<String, dynamic>),
        ],
      );
}

class DashboardItem {
  const DashboardItem({required this.title, required this.date, required this.note});

  final String title;
  final DateTime date;
  final String note;
}

class MyDashboard {
  const MyDashboard({
    required this.totalKg,
    required this.cleanups,
    required this.pendingReports,
    required this.joinedCount,
    required this.rank,
    required this.leaderCount,
    required this.streak,
    required this.earnedCount,
    required this.badgeTotal,
    required this.earnedBadges,
    required this.upcomingEvents,
    required this.recentActivities,
  });

  final double totalKg;
  final int cleanups;
  final int pendingReports;
  final int joinedCount;
  final int? rank;
  final int leaderCount;
  final StreakInfo streak;
  final int earnedCount;
  final int badgeTotal;
  final List<BadgeInfo> earnedBadges;
  final List<DashboardItem> upcomingEvents;
  final List<DashboardItem> recentActivities;

  static const _activityStatus = {'pending': 'Menunggu verifikasi', 'rejected': 'Ditolak'};

  factory MyDashboard.fromJson(Map<String, dynamic> json) => MyDashboard(
        totalKg: (json['total_kg'] as num).toDouble(),
        cleanups: json['cleanups'] as int,
        pendingReports: json['pending_reports'] as int,
        joinedCount: json['joined_count'] as int,
        rank: json['rank'] as int?,
        leaderCount: json['leader_count'] as int,
        streak: StreakInfo.fromJson(json['streak'] as Map<String, dynamic>),
        earnedCount: json['earned_count'] as int,
        badgeTotal: json['badge_total'] as int,
        earnedBadges: [
          for (final row in json['earned_badges'] as List)
            BadgeInfo.fromJson(row as Map<String, dynamic>),
        ],
        upcomingEvents: [
          for (final row in (json['upcoming_events'] as List).cast<Map<String, dynamic>>())
            DashboardItem(
              title: row['title'] as String,
              date: DateTime.parse(row['event_date'] as String).toLocal(),
              note: (row['location_name'] as String?) ?? '',
            ),
        ],
        recentActivities: [
          for (final row in (json['recent_activities'] as List).cast<Map<String, dynamic>>())
            DashboardItem(
              title: ((row['title'] as String?) ?? '').isEmpty
                  ? 'Aktivitas clean-up'
                  : row['title'] as String,
              date: DateTime.parse(row['created_at'] as String).toLocal(),
              note: [
                '${row['duration_minutes']} menit',
                ?_activityStatus[row['verification_status']],
              ].join(' · '),
            ),
        ],
      );
}
