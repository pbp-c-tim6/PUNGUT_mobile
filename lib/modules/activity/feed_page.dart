import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../widgets/pungut_logo.dart';
import 'models.dart';

enum _ActivitySort {
  newest('Terbaru'),
  oldest('Terlama'),
  mostLiked('Terbanyak Disukai'),
  mostViewed('Terbanyak Dilihat');

  const _ActivitySort(this.label);
  final String label;
}

enum _DateRangeFilter {
  all('Semua Waktu'),
  today('Hari Ini'),
  week('7 Hari Terakhir'),
  month('30 Hari Terakhir');

  const _DateRangeFilter(this.label);
  final String label;
}

class _FeedFilter {
  const _FeedFilter({
    this.sort = _ActivitySort.newest,
    this.dateRange = _DateRangeFilter.all,
    this.onlyWithPhoto = false,
    this.minOneLike = false,
  });

  final _ActivitySort sort;
  final _DateRangeFilter dateRange;
  final bool onlyWithPhoto;
  final bool minOneLike;

  int get activeFilterCount {
    var count = 0;
    if (dateRange != _DateRangeFilter.all) count++;
    if (onlyWithPhoto) count++;
    if (minOneLike) count++;
    return count;
  }

  bool get isModified =>
      sort != _ActivitySort.newest || activeFilterCount > 0;

  List<ActivityItem> apply(List<ActivityItem> items) {
    final now = DateTime.now();
    final startOfToday = DateTime(now.year, now.month, now.day);

    final filtered = items.where((item) {
      if (onlyWithPhoto && (item.photoUrl == null || item.photoUrl!.isEmpty)) {
        return false;
      }
      if (minOneLike && item.likeCount < 1) {
        return false;
      }
      switch (dateRange) {
        case _DateRangeFilter.all:
          break;
        case _DateRangeFilter.today:
          if (item.createdAt.isBefore(startOfToday)) return false;
        case _DateRangeFilter.week:
          if (item.createdAt.isBefore(now.subtract(const Duration(days: 7)))) {
            return false;
          }
        case _DateRangeFilter.month:
          if (item.createdAt.isBefore(now.subtract(const Duration(days: 30)))) {
            return false;
          }
      }
      return true;
    }).toList();

    filtered.sort((a, b) {
      switch (sort) {
        case _ActivitySort.newest:
          return b.createdAt.compareTo(a.createdAt);
        case _ActivitySort.oldest:
          return a.createdAt.compareTo(b.createdAt);
        case _ActivitySort.mostLiked:
          final cmp = b.likeCount.compareTo(a.likeCount);
          return cmp != 0 ? cmp : b.createdAt.compareTo(a.createdAt);
        case _ActivitySort.mostViewed:
          final cmp = b.viewsCount.compareTo(a.viewsCount);
          return cmp != 0 ? cmp : b.createdAt.compareTo(a.createdAt);
      }
    });

    return filtered;
  }
}

/// Modul 4 - Activity Tracking & Community Feed (PIC: Kevin Ryan Ezekiel).
/// Menampilkan lini masa aktivitas bersih-bersih dari API Django /api/activity/.
class FeedPage extends StatefulWidget {
  const FeedPage({super.key});

  @override
  State<FeedPage> createState() => _FeedPageState();
}

class _FeedPageState extends State<FeedPage> {
  Future<List<ActivityItem>>? _future;
  _FeedFilter _filter = const _FeedFilter();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= _fetchActivities();
  }

  Future<List<ActivityItem>> _fetchActivities() async {
    final api = context.read<Session>().api;
    final data = await api.get('/api/activity/') as List<dynamic>;
    return [
      for (final item in data)
        ActivityItem.fromJson(item as Map<String, dynamic>),
    ];
  }

  Future<void> _refresh() async {
    setState(() {
      _future = _fetchActivities();
    });
    await _future;
  }

  Future<void> _openFilterSheet() async {
    final result = await showModalBottomSheet<_FeedFilter>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _FilterBottomSheet(initial: _filter),
    );
    if (result != null && mounted) {
      setState(() => _filter = result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Feed Aktivitas',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Lihat aksi bersih-bersih terbaru dari relawan komunitas.',
                  style: TextStyle(color: PungutColors.muted, height: 1.35),
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<ActivityItem>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  final error = snapshot.error;
                  final message = error is ApiException
                      ? error.message
                      : 'Gagal memuat aktivitas. Periksa koneksi internet.';
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.error_outline, size: 48, color: theme.colorScheme.error),
                          const SizedBox(height: 12),
                          Text(message, textAlign: TextAlign.center),
                          const SizedBox(height: 16),
                          FilledButton.tonal(
                            onPressed: _refresh,
                            child: const Text('Coba lagi'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final rawActivities = snapshot.data ?? const [];
                if (rawActivities.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const PungutLogo(size: 56),
                          const SizedBox(height: 12),
                          Text(
                            'Belum ada aktivitas',
                            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Jadilah relawan pertama yang membagikan cerita clean-up!',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: PungutColors.muted),
                          ),
                          const SizedBox(height: 16),
                          OutlinedButton.icon(
                            onPressed: _refresh,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Muat ulang'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final activities = _filter.apply(rawActivities);

                return ScrollConfiguration(
                  behavior: ScrollConfiguration.of(context).copyWith(overscroll: false),
                  child: RefreshIndicator(
                    color: PungutColors.green,
                    backgroundColor: Colors.white,
                    onRefresh: _refresh,
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: ClampingScrollPhysics(),
                      ),
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      itemCount: activities.isEmpty ? 2 : activities.length + 2,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          return _FeedSubHeader(
                            activityCount: activities.length,
                            filter: _filter,
                            onTapFilter: _openFilterSheet,
                          );
                        }
                        if (activities.isEmpty) {
                          return _FilteredEmptyState(
                            onReset: () => setState(() => _filter = const _FeedFilter()),
                          );
                        }
                        if (index == activities.length + 1) {
                          return const _FeedEndFooter();
                        }
                        return _ActivityCard(item: activities[index - 1]);
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FeedSubHeader extends StatelessWidget {
  const _FeedSubHeader({
    required this.activityCount,
    required this.filter,
    required this.onTapFilter,
  });

  final int activityCount;
  final _FeedFilter filter;
  final VoidCallback onTapFilter;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final activeCount = filter.activeFilterCount;
    final label = activeCount > 0
        ? 'Filter ($activeCount) · ${filter.sort.label}'
        : 'Filter · ${filter.sort.label}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            filter.activeFilterCount > 0
                ? '$activityCount hasil ditemukan'
                : '$activityCount aktivitas',
            style: text.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: PungutColors.ink,
            ),
          ),
          InkWell(
            onTap: onTapFilter,
            borderRadius: BorderRadius.circular(999),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: filter.isModified ? PungutColors.softGreen : Colors.white,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: filter.isModified ? PungutColors.green : PungutColors.line,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.tune,
                    size: 14,
                    color: filter.isModified ? PungutColors.deepGreen : PungutColors.ink,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      color: filter.isModified ? PungutColors.deepGreen : PungutColors.ink,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterBottomSheet extends StatefulWidget {
  const _FilterBottomSheet({required this.initial});

  final _FeedFilter initial;

  @override
  State<_FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<_FilterBottomSheet> {
  late _ActivitySort _sort = widget.initial.sort;
  late _DateRangeFilter _dateRange = widget.initial.dateRange;
  late bool _onlyWithPhoto = widget.initial.onlyWithPhoto;
  late bool _minOneLike = widget.initial.minOneLike;

  void _reset() {
    setState(() {
      _sort = _ActivitySort.newest;
      _dateRange = _DateRangeFilter.all;
      _onlyWithPhoto = false;
      _minOneLike = false;
    });
  }

  Widget _buildChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      backgroundColor: Colors.white,
      selectedColor: PungutColors.deepGreen,
      side: BorderSide(
        color: selected ? PungutColors.deepGreen : PungutColors.line,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: selected ? Colors.white : PungutColors.ink,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: PungutColors.line,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Filter & Eksplorasi',
              style: text.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Text(
              'Rentang Waktu Post',
              style: text.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: PungutColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final range in _DateRangeFilter.values)
                  _buildChip(
                    label: range.label,
                    selected: _dateRange == range,
                    onTap: () => setState(() => _dateRange = range),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Urutkan Berdasarkan',
              style: text.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: PungutColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final sort in _ActivitySort.values)
                  _buildChip(
                    label: sort.label,
                    selected: _sort == sort,
                    onTap: () => setState(() => _sort = sort),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Opsi Tambahan',
              style: text.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: PungutColors.ink,
              ),
            ),
            CheckboxListTile(
              value: _onlyWithPhoto,
              onChanged: (v) => setState(() => _onlyWithPhoto = v ?? false),
              title: const Text('Hanya yang memiliki foto', style: TextStyle(fontSize: 14)),
              activeColor: PungutColors.deepGreen,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              dense: true,
            ),
            CheckboxListTile(
              value: _minOneLike,
              onChanged: (v) => setState(() => _minOneLike = v ?? false),
              title: const Text('Minimal memiliki 1 suka', style: TextStyle(fontSize: 14)),
              activeColor: PungutColors.deepGreen,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              dense: true,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                OutlinedButton(
                  onPressed: _reset,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: PungutColors.ink,
                    side: const BorderSide(color: PungutColors.line),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Reset'),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(
                      _FeedFilter(
                        sort: _sort,
                        dateRange: _dateRange,
                        onlyWithPhoto: _onlyWithPhoto,
                        minOneLike: _minOneLike,
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: PungutColors.deepGreen,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Terapkan Filter'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FilteredEmptyState extends StatelessWidget {
  const _FilteredEmptyState({required this.onReset});

  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
      child: Column(
        children: [
          const Icon(Icons.filter_alt_off_outlined, size: 48, color: PungutColors.muted),
          const SizedBox(height: 12),
          const Text(
            'Tidak ada aktivitas yang cocok dengan filter.',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.w600, color: PungutColors.ink),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: onReset,
            child: const Text('Reset Filter'),
          ),
        ],
      ),
    );
  }
}

class _FeedEndFooter extends StatelessWidget {
  const _FeedEndFooter();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 16),
      child: Row(
        children: [
          Expanded(child: Divider(color: PungutColors.line)),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              'Kamu telah mencapai akhir halaman',
              style: TextStyle(fontSize: 12, color: PungutColors.muted),
            ),
          ),
          Expanded(child: Divider(color: PungutColors.line)),
        ],
      ),
    );
  }
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({required this.item});

  final ActivityItem item;

  String _relativeTime(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 1) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m lalu';
    if (diff.inHours < 24) return '${diff.inHours}j lalu';
    if (diff.inDays < 7) return '${diff.inDays}h lalu';
    if (diff.inDays < 30) return '${diff.inDays ~/ 7} mgg lalu';
    if (diff.inDays < 365) return '${diff.inDays ~/ 30} bln lalu';
    return '${diff.inDays ~/ 365} thn lalu';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: PungutColors.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Penulis
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: const Color(0xFFA7DEC9),
                  backgroundImage: item.authorAvatarUrl != null
                      ? NetworkImage(item.authorAvatarUrl!)
                      : null,
                  child: item.authorAvatarUrl == null
                      ? Text(
                          item.authorInitials,
                          style: const TextStyle(
                            color: PungutColors.ink,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.authorName,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: PungutColors.ink,
                        ),
                      ),
                      Text(
                        '@${item.authorUsername} · ${_relativeTime(item.createdAt)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: PungutColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (item.wasteCollected > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: PungutColors.deepGreen,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${item.wasteCollected} kg',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 12),

            // Foto Aktivitas (jika ada)
            if (item.photoUrl != null) ...[
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      item.photoUrl!,
                      height: 180,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                  if (item.eventTitle != null)
                    Positioned(
                      top: 10,
                      left: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: PungutColors.ink.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          item.eventTitle!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
            ],

            // Judul & Deskripsi
            Text(
              item.title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: PungutColors.ink,
              ),
            ),
            if (item.description.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                item.description,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: PungutColors.muted,
                  height: 1.4,
                ),
              ),
            ],

            const SizedBox(height: 12),

            // Info Durasi, Lokasi, Relawan
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _InfoPill(
                  icon: Icons.timer_outlined,
                  label: '${item.durationMinutes} menit',
                ),
                _InfoPill(
                  icon: Icons.place_outlined,
                  label: item.location,
                ),
                _InfoPill(
                  icon: Icons.group_outlined,
                  label: '${item.volunteersCount} relawan',
                ),
              ],
            ),

            const Divider(height: 24, color: PungutColors.line),

            // Footer Interaksi (Suka & Komentar)
            Row(
              children: [
                Icon(
                  item.isLiked ? Icons.favorite : Icons.favorite_border,
                  size: 18,
                  color: item.isLiked ? PungutColors.orange : PungutColors.muted,
                ),
                const SizedBox(width: 6),
                Text(
                  '${item.likeCount} suka',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: item.isLiked ? PungutColors.ink : PungutColors.muted,
                    fontWeight: item.isLiked ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
                const SizedBox(width: 18),
                const Icon(Icons.chat_bubble_outline, size: 17, color: PungutColors.muted),
                const SizedBox(width: 6),
                Text(
                  '${item.commentCount} komentar',
                  style: theme.textTheme.bodySmall?.copyWith(color: PungutColors.muted),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: PungutColors.softGreen,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: PungutColors.deepGreen),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: PungutColors.deepGreen,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
