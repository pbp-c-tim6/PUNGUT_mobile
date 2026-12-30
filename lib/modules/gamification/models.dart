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

class ModerationReport {
  const ModerationReport({
    required this.id,
    required this.title,
    required this.locationName,
    required this.note,
    required this.categoryLabel,
    required this.urgency,
    required this.urgencyLabel,
    required this.reporter,
    required this.weightKg,
    required this.photoUrl,
    required this.createdAt,
    required this.reviewedBy,
  });

  final int id;
  final String title;
  final String locationName;
  final String note;
  final String categoryLabel;
  final String urgency;
  final String urgencyLabel;
  final String reporter;
  final double? weightKg;
  final String? photoUrl;
  final DateTime createdAt;
  final String? reviewedBy;

  factory ModerationReport.fromJson(Map<String, dynamic> json) {
    // Urutan cadangannya sama dengan halaman moderasi di web.
    String firstFilled(List<String> keys) => keys
        .map((key) => (json[key] as String?) ?? '')
        .firstWhere((value) => value.isNotEmpty, orElse: () => '');

    final title = firstFilled(['title', 'location_name']);
    final photo = firstFilled(['photo_url']);
    return ModerationReport(
      id: json['id'] as int,
      title: title.isEmpty ? 'Tanpa judul' : title,
      locationName: firstFilled(['location_name']),
      note: firstFilled(['cleanup_notes', 'description']),
      categoryLabel: json['category_label'] as String,
      urgency: json['urgency'] as String,
      urgencyLabel: json['urgency_label'] as String,
      reporter: json['reporter'] as String,
      weightKg: (json['collected_weight_kg'] as num?)?.toDouble(),
      photoUrl: photo.isEmpty ? null : photo,
      createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
      reviewedBy: json['reviewed_by'] as String?,
    );
  }

  static List<ModerationReport> listFromJson(Object? json) => [
        for (final row in json as List) ModerationReport.fromJson(row as Map<String, dynamic>),
      ];
}

class ModerationQueue {
  const ModerationQueue({
    required this.status,
    required this.sort,
    required this.counts,
    required this.averageAge,
    required this.reviewedToday,
    required this.isQueue,
    required this.reports,
  });

  final String status;
  final String sort;
  final Map<String, int> counts;
  final String averageAge;
  final int reviewedToday;
  final bool isQueue; // true = laporan di tab ini masih bisa diputuskan
  final List<ModerationReport> reports;

  factory ModerationQueue.fromJson(Map<String, dynamic> json) => ModerationQueue(
        status: json['status'] as String,
        sort: json['sort'] as String,
        counts: Map<String, int>.from(json['counts'] as Map),
        averageAge: json['average_age'] as String,
        reviewedToday: json['reviewed_today'] as int,
        isQueue: json['is_queue'] as bool,
        reports: ModerationReport.listFromJson(json['results']),
      );
}

class AdminCount {
  const AdminCount({required this.label, required this.count, this.percent, this.isToday = false});

  final String label;
  final int count;
  final int? percent; // hanya untuk status laporan
  final bool isToday; // hanya untuk grafik 7 hari

  static List<AdminCount> listFromJson(Object? json) => [
        for (final row in (json as List).cast<Map<String, dynamic>>())
          AdminCount(
            label: row['label'] as String,
            count: row['count'] as int,
            percent: row['percent'] as int?,
            isToday: (row['is_today'] as bool?) ?? false,
          ),
      ];
}

/// Satu baris di halaman Konten admin (aktivitas, komentar, atau komentar event).
class AdminContent {
  const AdminContent({
    required this.id,
    required this.text,
    required this.detail,
    required this.where,
    required this.authorUsername,
    required this.authorName,
    required this.createdAt,
    required this.canDelete,
  });

  final int id;
  final String text;
  final String detail;
  final String where;
  final String authorUsername;
  final String authorName;
  final DateTime createdAt;
  final bool canDelete;

  factory AdminContent.fromJson(Map<String, dynamic> json) => AdminContent(
        id: json['id'] as int,
        text: json['text'] as String,
        detail: (json['detail'] as String?) ?? '',
        where: json['where'] as String,
        authorUsername: json['author_username'] as String,
        authorName: json['author_name'] as String,
        createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
        canDelete: json['can_delete'] as bool,
      );
}

/// Data: GET /api/gamification/admin/content/?type=&q=&page=
class AdminContentPage {
  const AdminContentPage({
    required this.type,
    required this.kinds,
    required this.reasons,
    required this.page,
    required this.numPages,
    required this.items,
  });

  final String type;
  final List<({String key, String label, int count})> kinds;
  final Map<String, String> reasons; // kunci -> label alasan hapus
  final int page;
  final int numPages;
  final List<AdminContent> items;

  bool get hasMore => page < numPages;

  factory AdminContentPage.fromJson(Map<String, dynamic> json) => AdminContentPage(
        type: json['type'] as String,
        kinds: [
          for (final k in (json['kinds'] as List).cast<Map<String, dynamic>>())
            (key: k['key'] as String, label: k['label'] as String, count: k['count'] as int),
        ],
        reasons: Map<String, String>.from(json['reasons'] as Map),
        page: json['page'] as int,
        numPages: json['num_pages'] as int,
        items: [
          for (final row in (json['results'] as List).cast<Map<String, dynamic>>()) AdminContent.fromJson(row),
        ],
      );
}

class AdminSummary {
  const AdminSummary({
    required this.activeMembers,
    required this.newMembers,
    required this.openReports,
    required this.newReports,
    required this.upcomingEvents,
    required this.newEvents,
    required this.resolutionRate,
    required this.totalReports,
    required this.week,
    required this.reportStatus,
    required this.attention,
  });

  final int activeMembers;
  final int newMembers;
  final int openReports;
  final int newReports;
  final int upcomingEvents;
  final int newEvents;
  final int resolutionRate;
  final int totalReports;
  final List<AdminCount> week;
  final List<AdminCount> reportStatus;
  final List<ModerationReport> attention;

  factory AdminSummary.fromJson(Map<String, dynamic> json) => AdminSummary(
        activeMembers: json['active_members'] as int,
        newMembers: json['new_members'] as int,
        openReports: json['open_reports'] as int,
        newReports: json['new_reports'] as int,
        upcomingEvents: json['upcoming_events'] as int,
        newEvents: json['new_events'] as int,
        resolutionRate: json['resolution_rate'] as int,
        totalReports: json['total_reports'] as int,
        week: AdminCount.listFromJson(json['week']),
        reportStatus: AdminCount.listFromJson(json['report_status']),
        attention: ModerationReport.listFromJson(json['attention']),
      );
}

class AdminUser {
  const AdminUser({
    required this.id,
    required this.username,
    required this.displayName,
    required this.email,
    required this.neighborhood,
    required this.isActive,
    required this.isStaff,
    required this.dateJoined,
    required this.reportCount,
    required this.eventCount,
  });

  final int id;
  final String username;
  final String displayName;
  final String email;
  final String neighborhood;
  final bool isActive;
  final bool isStaff;
  final DateTime dateJoined;
  final int reportCount;
  final int eventCount;

  String get name => displayName.isEmpty ? username : displayName;

  factory AdminUser.fromJson(Map<String, dynamic> json) => AdminUser(
        id: json['id'] as int,
        username: json['username'] as String,
        displayName: (json['display_name'] as String?) ?? '',
        email: (json['email'] as String?) ?? '',
        neighborhood: (json['neighborhood'] as String?) ?? '',
        isActive: json['is_active'] as bool,
        isStaff: json['is_staff'] as bool,
        dateJoined: DateTime.parse(json['date_joined'] as String).toLocal(),
        reportCount: json['report_count'] as int,
        eventCount: json['event_count'] as int,
      );
}

class AdminUserPage {
  const AdminUserPage({
    required this.status,
    required this.query,
    required this.counts,
    required this.page,
    required this.numPages,
    required this.users,
  });

  final String status;
  final String query;
  final Map<String, int> counts; // total, active, banned
  final int page;
  final int numPages;
  final List<AdminUser> users;

  bool get hasMore => page < numPages;

  factory AdminUserPage.fromJson(Map<String, dynamic> json) => AdminUserPage(
        status: json['status'] as String,
        query: json['query'] as String,
        counts: Map<String, int>.from(json['counts'] as Map),
        page: json['page'] as int,
        numPages: json['num_pages'] as int,
        users: [
          for (final row in (json['results'] as List).cast<Map<String, dynamic>>()) AdminUser.fromJson(row),
        ],
      );
}
