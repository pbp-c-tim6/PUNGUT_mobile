import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/config.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../widgets/page_intro_header.dart';
import '../../widgets/pungut_logo.dart';
import '../accounts/screens/login_page.dart';
import '../accounts/screens/profile_page.dart';
import 'activity_detail_page.dart';
import 'create_activity_page.dart';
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

enum _ScopeFilter {
  all('Semua Aktivitas'),
  following('Mengikuti');

  const _ScopeFilter(this.label);
  final String label;
}

class _FeedFilter {
  const _FeedFilter({
    this.scope = _ScopeFilter.all,
    this.sort = _ActivitySort.newest,
    this.dateRange = _DateRangeFilter.all,
    this.onlyWithPhoto = false,
    this.minOneLike = false,
    this.minWaste = 0,
    this.query = '',
  });

  final _ScopeFilter scope;
  final _ActivitySort sort;
  final _DateRangeFilter dateRange;
  final bool onlyWithPhoto;
  final bool minOneLike;
  final double minWaste;
  final String query;

  int get activeFilterCount {
    var count = 0;
    if (scope != _ScopeFilter.all) count++;
    if (dateRange != _DateRangeFilter.all) count++;
    if (onlyWithPhoto) count++;
    if (minOneLike) count++;
    if (minWaste > 0) count++;
    if (query.trim().isNotEmpty) count++;
    return count;
  }

  bool get isModified => sort != _ActivitySort.newest || activeFilterCount > 0;

  _FeedFilter copyWith({
    _ScopeFilter? scope,
    _ActivitySort? sort,
    _DateRangeFilter? dateRange,
    bool? onlyWithPhoto,
    bool? minOneLike,
    double? minWaste,
    String? query,
  }) {
    return _FeedFilter(
      scope: scope ?? this.scope,
      sort: sort ?? this.sort,
      dateRange: dateRange ?? this.dateRange,
      onlyWithPhoto: onlyWithPhoto ?? this.onlyWithPhoto,
      minOneLike: minOneLike ?? this.minOneLike,
      minWaste: minWaste ?? this.minWaste,
      query: query ?? this.query,
    );
  }

  List<ActivityItem> apply(List<ActivityItem> items) {
    final now = DateTime.now();
    final startOfToday = DateTime(now.year, now.month, now.day);
    final q = query.trim().toLowerCase();

    final filtered = items.where((item) {
      if (q.isNotEmpty) {
        final matches =
            item.title.toLowerCase().contains(q) ||
            item.location.toLowerCase().contains(q) ||
            item.description.toLowerCase().contains(q) ||
            item.authorName.toLowerCase().contains(q);
        if (!matches) return false;
      }
      if (minWaste > 0 && item.wasteCollected < minWaste) {
        return false;
      }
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
  List<ActivityItem>? _items;
  _FeedFilter _filter = const _FeedFilter();
  int _tabIndex = 0; // 0 = Home, 1 = Likes
  final Set<int> _likingIds = {};
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= _fetchActivities();
  }

  Future<List<ActivityItem>> _fetchActivities() async {
    final api = context.read<Session>().api;
    final query = _filter.scope == _ScopeFilter.following
        ? {'scope': 'following'}
        : null;
    final data = await api.get('/api/activity/', query: query) as List<dynamic>;
    final list = [
      for (final item in data)
        ActivityItem.fromJson(item as Map<String, dynamic>),
    ];
    if (mounted) {
      _items = list;
    }
    return list;
  }

  Future<void> _refresh() async {
    setState(() {
      _items = null;
      _future = _fetchActivities();
    });
    await _future;
  }

  Future<void> _openFilterSheet() async {
    final isLoggedIn = context.read<Session>().isLoggedIn;
    final previousScope = _filter.scope;
    final result = await showModalBottomSheet<_FeedFilter>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) =>
          _FilterBottomSheet(initial: _filter, isLoggedIn: isLoggedIn),
    );
    if (result != null && mounted) {
      setState(() => _filter = result);
      if (result.scope != previousScope) {
        await _refresh();
      }
    }
  }

  Future<void> _openCreateActivity() async {
    final session = context.read<Session>();
    if (!session.isLoggedIn) {
      final loggedIn = await Navigator.of(context)
          .push<bool>(MaterialPageRoute(builder: (_) => const LoginPage()));
      if (loggedIn != true || !mounted) return;
    }
    final created = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const CreateActivityPage()));
    if (created == true && mounted) {
      await _refresh();
    }
  }

  Future<void> _openDetail(ActivityItem item) async {
    final result = await Navigator.of(context).push<Object?>(
      MaterialPageRoute(builder: (_) => ActivityDetailPage(initialItem: item)),
    );
    if (!mounted || _items == null) return;
    if (result == 'deleted') {
      setState(() {
        _items = _items!.where((a) => a.id != item.id).toList();
      });
    } else if (result is ActivityItem) {
      setState(() {
        _items = [for (final a in _items!) a.id == result.id ? result : a];
      });
    }
  }

  Future<void> _toggleLike(ActivityItem item) async {
    final session = context.read<Session>();
    if (!session.isLoggedIn) {
      await Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => const LoginPage()));
      return;
    }
    if (_likingIds.contains(item.id)) return;
    setState(() => _likingIds.add(item.id));
    try {
      final res = await session.api.post(
        '/api/activity/${item.id}/like/',
      ) as Map<String, dynamic>;
      if (!mounted || _items == null) return;
      final updated = item.copyWith(
        isLiked: res['liked'] as bool? ?? !item.isLiked,
        likeCount: res['total_likes'] as int? ?? item.likeCount,
      );
      setState(() {
        _items = [for (final a in _items!) a.id == updated.id ? updated : a];
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _likingIds.remove(item.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'create_activity',
        tooltip: 'Buat Aktivitas',
        onPressed: _openCreateActivity,
        backgroundColor: PungutColors.green,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text(
          'Buat Aktivitas',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PageIntroHeader(
            title: 'Feed Aktivitas',
            subtitle: 'Cerita dan kontribusi relawan dalam menjaga lingkungan.',
          ),
          _FeedTopTabs(
            selectedIndex: _tabIndex,
            onSelect: (index) => setState(() => _tabIndex = index),
          ),
          Expanded(
            child: FutureBuilder<List<ActivityItem>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    _items == null) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError && _items == null) {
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
                          Icon(
                            Icons.error_outline,
                            size: 48,
                            color: theme.colorScheme.error,
                          ),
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

                final rawActivities = _items ?? snapshot.data ?? const [];
                if (rawActivities.isEmpty &&
                    !_filter.isModified &&
                    _tabIndex == 0) {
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
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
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

                final baseActivities = _tabIndex == 1
                    ? rawActivities.where((a) => a.isLiked).toList()
                    : rawActivities;
                final activities = _filter.apply(baseActivities);

                return ScrollConfiguration(
                  behavior: ScrollConfiguration.of(context)
                      .copyWith(overscroll: false),
                  child: RefreshIndicator(
                    color: PungutColors.green,
                    backgroundColor: Colors.white,
                    onRefresh: _refresh,
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: ClampingScrollPhysics(),
                      ),
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                      itemCount: activities.isEmpty ? 2 : activities.length + 2,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          return _FeedSubHeader(
                            activityCount: activities.length,
                            filter: _filter,
                            searchController: _searchCtrl,
                            onSearchChanged: (value) {
                              setState(() {
                                _filter = _filter.copyWith(query: value);
                              });
                            },
                            onTapFilter: _openFilterSheet,
                          );
                        }
                        if (activities.isEmpty) {
                          final isLikesEmpty =
                              _tabIndex == 1 && !_filter.isModified;
                          return _FilteredEmptyState(
                            icon: isLikesEmpty
                                ? Icons.thumb_up_outlined
                                : Icons.filter_alt_off_outlined,
                            message: isLikesEmpty
                                ? 'Belum ada aktivitas yang kamu sukai.'
                                : 'Tidak ada aktivitas yang cocok dengan filter.',
                            showReset: _filter.isModified,
                            onReset: () async {
                              final needRefresh =
                                  _filter.scope != _ScopeFilter.all;
                              _searchCtrl.clear();
                              setState(() => _filter = const _FeedFilter());
                              if (needRefresh) await _refresh();
                            },
                          );
                        }
                        if (index == activities.length + 1) {
                          return const _FeedEndFooter();
                        }
                        final item = activities[index - 1];
                        return _ActivityCard(
                          item: item,
                          onTap: () => _openDetail(item),
                          onToggleLike: () => _toggleLike(item),
                          onShare: () async {
                            final url = AppConfig.absoluteUrl(
                              '/activity/${item.id}/',
                            );
                            await Clipboard.setData(
                              ClipboardData(text: '${item.title} - $url'),
                            );
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Tautan aktivitas disalin ke clipboard!',
                                ),
                              ),
                            );
                          },
                        );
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

class _FeedTopTabs extends StatelessWidget {
  const _FeedTopTabs({required this.selectedIndex, required this.onSelect});

  final int selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: PungutColors.line),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: _FeedTabItem(
              icon: selectedIndex == 0 ? Icons.home : Icons.home_outlined,
              label: 'Beranda',
              selected: selectedIndex == 0,
              onTap: () => onSelect(0),
            ),
          ),
          Expanded(
            child: _FeedTabItem(
              icon: selectedIndex == 1
                  ? Icons.thumb_up
                  : Icons.thumb_up_outlined,
              label: 'Disukai',
              selected: selectedIndex == 1,
              onTap: () => onSelect(1),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeedTabItem extends StatelessWidget {
  const _FeedTabItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? PungutColors.ink : PungutColors.muted;
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: selected ? PungutColors.deepGreen : Colors.transparent,
              width: 2.5,
            ),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeedSubHeader extends StatelessWidget {
  const _FeedSubHeader({
    required this.activityCount,
    required this.filter,
    required this.searchController,
    required this.onSearchChanged,
    required this.onTapFilter,
  });

  final int activityCount;
  final _FeedFilter filter;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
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
      child: Column(
        children: [
          TextField(
            controller: searchController,
            onChanged: onSearchChanged,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Cari judul atau lokasi aktivitas...',
              prefixIcon: const Icon(
                Icons.search,
                size: 20,
                color: PungutColors.muted,
              ),
              suffixIcon: filter.query.isNotEmpty
                  ? IconButton(
                      tooltip: 'Hapus pencarian',
                      onPressed: () {
                        searchController.clear();
                        onSearchChanged('');
                      },
                      icon: const Icon(Icons.close, size: 18),
                    )
                  : null,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: PungutColors.line),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: PungutColors.line),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: filter.isModified
                        ? PungutColors.softGreen
                        : Colors.white,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: filter.isModified
                          ? PungutColors.green
                          : PungutColors.line,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.tune,
                        size: 14,
                        color: filter.isModified
                            ? PungutColors.deepGreen
                            : PungutColors.ink,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 12,
                          color: filter.isModified
                              ? PungutColors.deepGreen
                              : PungutColors.ink,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FilterBottomSheet extends StatefulWidget {
  const _FilterBottomSheet({required this.initial, required this.isLoggedIn});

  final _FeedFilter initial;
  final bool isLoggedIn;

  @override
  State<_FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<_FilterBottomSheet> {
  late _ScopeFilter _scope = widget.initial.scope;
  late _ActivitySort _sort = widget.initial.sort;
  late _DateRangeFilter _dateRange = widget.initial.dateRange;
  late bool _onlyWithPhoto = widget.initial.onlyWithPhoto;
  late bool _minOneLike = widget.initial.minOneLike;
  late double _minWaste = widget.initial.minWaste;

  void _reset() {
    setState(() {
      _scope = _ScopeFilter.all;
      _sort = _ActivitySort.newest;
      _dateRange = _DateRangeFilter.all;
      _onlyWithPhoto = false;
      _minOneLike = false;
      _minWaste = 0;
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
        child: SingleChildScrollView(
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
              if (widget.isLoggedIn) ...[
                const SizedBox(height: 16),
                Text(
                  'Jangkauan Komunitas',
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
                    for (final scope in _ScopeFilter.values)
                      _buildChip(
                        label: scope.label,
                        selected: _scope == scope,
                        onTap: () => setState(() => _scope = scope),
                      ),
                  ],
                ),
              ],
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
                'Minimal Sampah Terkumpul',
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
                  for (final option in const [
                    (0.0, 'Semua'),
                    (5.0, '≥ 5 kg'),
                    (10.0, '≥ 10 kg'),
                  ])
                    _buildChip(
                      label: option.$2,
                      selected: _minWaste == option.$1,
                      onTap: () => setState(() => _minWaste = option.$1),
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
                title: const Text(
                  'Hanya yang memiliki foto',
                  style: TextStyle(fontSize: 14),
                ),
                activeColor: PungutColors.deepGreen,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                dense: true,
              ),
              CheckboxListTile(
                value: _minOneLike,
                onChanged: (v) => setState(() => _minOneLike = v ?? false),
                title: const Text(
                  'Minimal memiliki 1 suka',
                  style: TextStyle(fontSize: 14),
                ),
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
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 14,
                      ),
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
                          scope: _scope,
                          sort: _sort,
                          dateRange: _dateRange,
                          onlyWithPhoto: _onlyWithPhoto,
                          minOneLike: _minOneLike,
                          minWaste: _minWaste,
                          query: widget.initial.query,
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
      ),
    );
  }
}

class _FilteredEmptyState extends StatelessWidget {
  const _FilteredEmptyState({
    required this.icon,
    required this.message,
    required this.showReset,
    required this.onReset,
  });

  final IconData icon;
  final String message;
  final bool showReset;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 16),
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: PungutColors.line),
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: PungutColors.softGreen,
            child: Icon(icon, size: 28, color: PungutColors.green),
          ),
          const SizedBox(height: 14),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: PungutColors.ink,
            ),
          ),
          if (showReset) ...[
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: onReset,
              child: const Text('Reset Filter'),
            ),
          ],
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
  const _ActivityCard({
    required this.item,
    required this.onTap,
    required this.onToggleLike,
    required this.onShare,
  });

  final ActivityItem item;
  final VoidCallback onTap;
  final VoidCallback onToggleLike;
  final VoidCallback onShare;

  String _relativeTime(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 1) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    if (diff.inDays < 7) return '${diff.inDays} hari lalu';
    if (diff.inDays < 30) return '${diff.inDays ~/ 7} minggu lalu';
    if (diff.inDays < 365) return '${diff.inDays ~/ 30} bulan lalu';
    return '${diff.inDays ~/ 365} tahun lalu';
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
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Penulis
              Row(
                children: [
                  GestureDetector(
                    onTap: () => openUserProfile(context, item.userId),
                    child: CircleAvatar(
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
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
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
                        loadingBuilder: (context, child, progress) {
                          if (progress == null) return child;
                          return Container(
                            height: 180,
                            width: double.infinity,
                            color: PungutColors.softGreen,
                            alignment: Alignment.center,
                            child: const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: PungutColors.green,
                              ),
                            ),
                          );
                        },
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    ),
                    if (item.eventTitle != null)
                      Positioned(
                        top: 10,
                        left: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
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

              // Badge Event jika aktivitas tidak memiliki foto
              if (item.photoUrl == null && item.eventTitle != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: PungutColors.softGreen,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: PungutColors.line),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.event_outlined,
                        size: 13,
                        color: PungutColors.green,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          'Bagian dari: ${item.eventTitle!}',
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: PungutColors.deepGreen,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],

              // Judul & Deskripsi
              Text(
                item.title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontFamily: 'serif',
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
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
                  _InfoPill(icon: Icons.place_outlined, label: item.location),
                  _InfoPill(
                    icon: Icons.group_outlined,
                    label: '${item.volunteersCount} relawan',
                  ),
                  _InfoPill(
                    icon: Icons.visibility_outlined,
                    label: '${item.viewsCount} dilihat',
                  ),
                ],
              ),

              const Divider(height: 24, color: PungutColors.line),

              // Footer Interaksi (Suka & Komentar)
              Row(
                children: [
                  InkWell(
                    onTap: onToggleLike,
                    borderRadius: BorderRadius.circular(20),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 2,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            item.isLiked
                                ? Icons.thumb_up
                                : Icons.thumb_up_outlined,
                            size: 18,
                            color: item.isLiked
                                ? PungutColors.green
                                : PungutColors.muted,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${item.likeCount} suka',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: item.isLiked
                                  ? PungutColors.ink
                                  : PungutColors.muted,
                              fontWeight: item.isLiked
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  InkWell(
                    onTap: onTap,
                    borderRadius: BorderRadius.circular(20),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 2,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.chat_bubble_outline,
                            size: 17,
                            color: PungutColors.muted,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${item.commentCount} komentar',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: PungutColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(),
                  InkWell(
                    onTap: onShare,
                    borderRadius: BorderRadius.circular(20),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      child: Row(
                        children: [
                          Icon(
                            Icons.share_outlined,
                            size: 17,
                            color: PungutColors.muted,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Bagikan',
                            style: TextStyle(
                              fontSize: 12,
                              color: PungutColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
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
