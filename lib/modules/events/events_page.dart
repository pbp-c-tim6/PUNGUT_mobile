import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/config.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../widgets/page_intro_header.dart';
import 'event_detail_page.dart';
import 'event_form_page.dart';
import 'event_ui.dart';
import 'models.dart';
import 'reports_page.dart';

class EventsPage extends StatefulWidget {
  const EventsPage({super.key});

  @override
  State<EventsPage> createState() => _EventsPageState();
}

class _EventsPageState extends State<EventsPage> {
  int _section = 0;
  final _searchController = TextEditingController();
  List<CleanupEvent> _events = const [];
  String? _error;
  String _category = '';
  String _filter = '';
  String _sort = 'date';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadEvents());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadEvents() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final query = <String, dynamic>{
        if (_searchController.text.trim().isNotEmpty)
          'q': _searchController.text.trim(),
        if (_category.isNotEmpty) 'category': _category,
        if (_filter.isNotEmpty) 'filter': _filter,
        'sort': _sort,
      };
      final payload = await context.read<Session>().api.get(
        '/api/events/',
        query: query,
      );
      final events = CleanupEvent.listFromJson(payload);
      if (mounted) setState(() => _events = events);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on FormatException {
      if (mounted) {
        setState(() => _error = 'Data event dari server tidak sesuai.');
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Event belum dapat dimuat. Coba lagi.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openCreate() async {
    final created = await Navigator.of(context)
        .push<bool>(MaterialPageRoute(builder: (_) => const EventFormPage()));
    if (created == true) _loadEvents();
  }

  @override
  Widget build(BuildContext context) {
    final isLoggedIn = context.watch<Session>().isLoggedIn;
    final headerTitle = switch (_section) {
      1 => 'Aksimu, dampak nyata',
      2 => 'Jaga bumi dari sekitar',
      _ => 'Bersihkan sekitar, mulai bersama',
    };
    final headerSubtitle = switch (_section) {
      1 => 'Pantau kegiatan yang kamu rintis dan ikuti.',
      2 => 'Tandai lokasi yang butuh perhatian komunitas.',
      _ => 'Temukan gerakan kecil yang membawa perubahan besar.',
    };
    final headerScene = _section == 2
        ? PungutScene.report
        : PungutScene.cleanup;
    return Scaffold(
      floatingActionButton: isLoggedIn && _section != 2
          ? FloatingActionButton.extended(
              heroTag: 'create_event',
              onPressed: _openCreate,
              backgroundColor: PungutColors.green,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text(
                'Buat Event',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            )
          : null,
      body: NestedScrollView(
      headerSliverBuilder: (_, _) => [
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const PageIntroHeader(
                title: 'Event',
                subtitle:
                    'Temukan dan ikuti kegiatan bersih-bersih lingkungan di seluruh Indonesia.',
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
                child: Column(
                  children: [
                    PungutHeroCard(
                      title: headerTitle,
                      subtitle: headerSubtitle,
                      scene: headerScene,
                      compact: true,
                    ),
                    const SizedBox(height: 8),
                    PungutSegmentedTabs(
                      labels: const ['Jelajahi', 'Event saya', 'Laporan'],
                      selectedIndex: _section,
                      onSelected: (value) => setState(() => _section = value),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
      body: switch (_section) {
        1 => const _MyEventsPage(),
        2 => const ReportsPage(),
        _ => _explore(),
      },
      ),
    );
  }

  int get _activeFilterCount =>
      (_category.isNotEmpty ? 1 : 0) + (_filter.isNotEmpty ? 1 : 0);

  bool get _isFilterModified => _activeFilterCount > 0 || _sort != 'date';

  Widget _explore() {
    final activeCount = _activeFilterCount;
    final sortLabel = _sort == 'newest' ? 'Terbaru' : 'Terdekat';
    final filterLabel = activeCount > 0
        ? 'Filter ($activeCount) · $sortLabel'
        : 'Filter · $sortLabel';

    return RefreshIndicator(
      onRefresh: _loadEvents,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 88),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _loadEvents(),
                  decoration: InputDecoration(
                    hintText: 'Cari kegiatan atau lokasi',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _searchController.text.isEmpty
                        ? IconButton(
                            tooltip: 'Cari',
                            onPressed: _loadEvents,
                            icon: const Icon(Icons.arrow_forward_rounded),
                          )
                        : IconButton(
                            tooltip: 'Hapus pencarian',
                            onPressed: () {
                              _searchController.clear();
                              _loadEvents();
                              setState(() {});
                            },
                            icon: const Icon(Icons.close_rounded),
                          ),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        activeCount > 0
                            ? '${_events.length} hasil ditemukan'
                            : '${_events.length} event',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: PungutColors.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: _openFilterSheet,
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: _isFilterModified
                              ? PungutColors.softGreen
                              : Colors.white,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: _isFilterModified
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
                              color: _isFilterModified
                                  ? PungutColors.green
                                  : PungutColors.muted,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              filterLabel,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: _isFilterModified
                                    ? PungutColors.green
                                    : PungutColors.ink,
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
          _eventList(),
        ],
      ),
    );
  }

  Future<void> _openFilterSheet() async {
    var tempCategory = _category;
    var tempFilter = _filter;
    var tempSort = _sort;

    const categories = [
      ('', 'Semua'),
      ('beach', 'Pantai'),
      ('river', 'Sungai'),
      ('park', 'Taman'),
      ('forest', 'Hutan'),
      ('other', 'Lainnya'),
    ];
    const periods = [
      ('', 'Semua waktu'),
      ('week', 'Minggu ini'),
    ];
    const sorts = [
      ('date', 'Terdekat'),
      ('newest', 'Terbaru'),
    ];

    final applied = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          final isModified =
              tempCategory.isNotEmpty ||
              tempFilter.isNotEmpty ||
              tempSort != 'date';
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                        color: PungutColors.line,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Filter Event',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: PungutColors.ink,
                        ),
                      ),
                      if (isModified)
                        TextButton(
                          onPressed: () {
                            setSheetState(() {
                              tempCategory = '';
                              tempFilter = '';
                              tempSort = 'date';
                            });
                          },
                          child: const Text('Reset'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Kategori',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: PungutColors.deepGreen,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final (value, label) in categories)
                        ChoiceChip(
                          label: Text(label),
                          selected: tempCategory == value,
                          showCheckmark: false,
                          selectedColor: PungutColors.deepGreen,
                          backgroundColor: PungutColors.softGreen,
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: tempCategory == value
                                ? Colors.white
                                : PungutColors.ink,
                          ),
                          onSelected: (_) =>
                              setSheetState(() => tempCategory = value),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Waktu',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: PungutColors.deepGreen,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final (value, label) in periods)
                        ChoiceChip(
                          label: Text(label),
                          selected: tempFilter == value,
                          showCheckmark: false,
                          selectedColor: PungutColors.deepGreen,
                          backgroundColor: PungutColors.softGreen,
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: tempFilter == value
                                ? Colors.white
                                : PungutColors.ink,
                          ),
                          onSelected: (_) =>
                              setSheetState(() => tempFilter = value),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Urutkan',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: PungutColors.deepGreen,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final (value, label) in sorts)
                        ChoiceChip(
                          label: Text(label),
                          selected: tempSort == value,
                          showCheckmark: false,
                          selectedColor: PungutColors.deepGreen,
                          backgroundColor: PungutColors.softGreen,
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: tempSort == value
                                ? Colors.white
                                : PungutColors.ink,
                          ),
                          onSelected: (_) =>
                              setSheetState(() => tempSort = value),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => Navigator.of(sheetContext).pop(true),
                      child: const Text('Terapkan Filter'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    if (applied != true || !mounted) return;
    setState(() {
      _category = tempCategory;
      _filter = tempFilter;
      _sort = tempSort;
    });
    _loadEvents();
  }

  Widget _eventList() {
    if (_loading && _events.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null && _events.isEmpty) {
      return _PageMessage(
        icon: Icons.cloud_off_outlined,
        message: _error!,
        action: FilledButton.icon(
          onPressed: _loadEvents,
          icon: const Icon(Icons.refresh),
          label: const Text('Coba lagi'),
        ),
      );
    }
    if (_events.isEmpty) {
      final search = _searchController.text.trim();
      final hasFilters = _category.isNotEmpty || _filter.isNotEmpty;
      final emptyTitle = search.isNotEmpty || hasFilters
          ? 'Tidak ada event yang cocok'
          : 'Belum ada event';
      final emptyMessage = search.isNotEmpty && hasFilters
          ? 'Tidak ada event yang cocok dengan pencarian dan filter saat ini. Coba ubah kata kunci atau filter.'
          : search.isNotEmpty
          ? 'Tidak ada event yang cocok dengan "$search". Coba kata kunci lain.'
          : hasFilters
          ? 'Tidak ada event yang sesuai dengan filter saat ini. Coba ubah kategori atau rentang waktu.'
          : 'Belum ada event yang tersedia saat ini.';
      return RefreshIndicator(
        onRefresh: _loadEvents,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 22),
            PungutEmptyState(
              icon: Icons.event_available_outlined,
              title: emptyTitle,
              message: emptyMessage,
            ),
          ],
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _events.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) => _EventCard(
          event: _events[index],
          onTap: () async {
            await Navigator.of(context).push<bool>(
              MaterialPageRoute(
                builder: (_) => EventDetailPage(eventId: _events[index].id),
              ),
            );
            _loadEvents();
          },
        ),
    );
  }
}

class _EventCard extends StatelessWidget {
  const _EventCard({required this.event, required this.onTap});

  final CleanupEvent event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final date = event.eventDate?.toLocal();
    return Card(
      elevation: 5,
      shadowColor: PungutVisual.evergreen.withValues(alpha: .14),
      color: PungutVisual.ivory,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 184,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _CoverImage(
                    path: event.coverImage,
                    category: event.category,
                    height: 184,
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0x22000000),
                          Colors.transparent,
                          Color(0x77000000),
                        ],
                        stops: [0, .48, 1],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 12,
                    top: 12,
                    child: PungutBadge(
                      event.categoryLabel,
                      icon: Icons.spa_outlined,
                      color: PungutVisual.evergreen,
                      background: PungutVisual.ivory.withValues(alpha: .97),
                    ),
                  ),
                  if (date != null)
                    Positioned(
                      right: 12,
                      top: 12,
                      child: Container(
                        width: 48,
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .96),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          children: [
                            Text(
                              '${date.day}',
                              style: const TextStyle(
                                color: PungutVisual.forest,
                                fontSize: 18,
                                height: 1,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              _month(date.month).toUpperCase(),
                              style: const TextStyle(
                                color: PungutColors.muted,
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                letterSpacing: .6,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  Positioned(
                    left: 14,
                    right: 14,
                    bottom: 12,
                    child: Row(
                      children: [
                        const Icon(
                          Icons.calendar_month_outlined,
                          color: Colors.white,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            _eventDate(event.eventDate),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              shadows: [
                                Shadow(color: Colors.black45, blurRadius: 5),
                              ],
                            ),
                          ),
                        ),
                        if (event.isJoined)
                          const PungutBadge(
                            'Diikuti',
                            icon: Icons.check_rounded,
                            color: PungutColors.deepGreen,
                            background: Colors.white,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: PungutVisual.forest,
                      fontFamily: 'serif',
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      height: 1.18,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 10),
                  _InfoLine(
                    Icons.location_on_outlined,
                    event.locationName.isEmpty
                        ? 'Lokasi belum dicantumkan'
                        : event.locationName,
                  ),
                  const SizedBox(height: 9),
                  Row(
                    children: [
                      const Icon(
                        Icons.groups_2_outlined,
                        size: 17,
                        color: PungutVisual.leaf,
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          '${event.participantCount} dari ${event.quota} peserta · ${event.organizerDisplayName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: PungutVisual.muted,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      PungutBadge(
                        event.lifecycleStatusLabel,
                        color: PungutVisual.evergreen,
                        background: PungutVisual.mint,
                      ),
                    ],
                  ),
                  if (event.description.isNotEmpty) ...[
                    const SizedBox(height: 9),
                    Text(
                      event.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: PungutVisual.muted,
                        height: 1.4,
                        fontSize: 13,
                      ),
                    ),
                  ],
                  const SizedBox(height: 13),
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            minHeight: 6,
                            value: event.quota <= 0
                                ? 0
                                : (event.participantCount / event.quota).clamp(
                                    0.0,
                                    1.0,
                                  ),
                            backgroundColor: PungutVisual.mint,
                            color: PungutVisual.leaf,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        height: 39,
                        child: FilledButton.icon(
                          onPressed: onTap,
                          icon: const Icon(
                            Icons.arrow_forward_rounded,
                            size: 16,
                          ),
                          label: const Text('Lihat detail'),
                          style: FilledButton.styleFrom(
                            backgroundColor: PungutVisual.evergreen,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 13),
                            shape: const StadiumBorder(),
                            textStyle: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CoverImage extends StatelessWidget {
  const _CoverImage({
    required this.path,
    required this.category,
    this.height = 190,
  });

  final String? path;
  final String category;
  final double height;

  @override
  Widget build(BuildContext context) {
    final url = path == null ? null : AppConfig.absoluteUrl(path!);
    return PungutCoverVisual(imageUrl: url, category: category, height: height);
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 17, color: PungutColors.muted),
      const SizedBox(width: 7),
      Expanded(child: Text(text, style: const TextStyle(height: 1.3))),
    ],
  );
}

class _MyEventsPage extends StatefulWidget {
  const _MyEventsPage();

  @override
  State<_MyEventsPage> createState() => _MyEventsPageState();
}

class _MyEventsPageState extends State<_MyEventsPage> {
  List<CleanupEvent> _events = const [];
  String? _error;
  bool _loading = true;
  String _scope = '';
  bool? _wasLoggedIn;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isLoggedIn = context.watch<Session>().isLoggedIn;
    if (_wasLoggedIn == isLoggedIn) return;
    _wasLoggedIn = isLoggedIn;

    if (isLoggedIn) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && context.read<Session>().isLoggedIn) _load();
      });
    } else {
      _events = const [];
      _error = null;
      _loading = false;
    }
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final payload = await context.read<Session>().api.get(
        '/api/events/mine/',
        query: {if (_scope.isNotEmpty) 'scope': _scope},
      );
      if (mounted) setState(() => _events = CleanupEvent.listFromJson(payload));
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Event kamu belum dapat dimuat.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!context.watch<Session>().isLoggedIn) {
      return const _PageMessage(
        icon: Icons.lock_outline,
        message: 'Login untuk melihat event yang kamu buat dan ikuti.',
      );
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 1, 16, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(bottom: 10, left: 2),
                child: Text(
                  'Ruang aksimu',
                  style: TextStyle(
                    color: PungutColors.ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              PungutSegmentedTabs(
                labels: const ['Semua', 'Dibuat', 'Diikuti'],
                selectedIndex: _scope.isEmpty
                    ? 0
                    : _scope == 'created'
                    ? 1
                    : 2,
                onSelected: (index) => _selectScope(
                  index == 1
                      ? 'created'
                      : index == 2
                      ? 'joined'
                      : '',
                ),
              ),
            ],
          ),
        ),
        Expanded(child: _list()),
      ],
    );
  }

  void _selectScope(String scope) {
    setState(() => _scope = scope);
    _load();
  }

  Widget _list() {
    if (_loading && _events.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _events.isEmpty) {
      return _PageMessage(
        icon: Icons.cloud_off_outlined,
        message: _error!,
        action: TextButton.icon(
          onPressed: _load,
          icon: const Icon(Icons.refresh),
          label: const Text('Coba lagi'),
        ),
      );
    }
    if (_events.isEmpty) {
      return RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 22),
            PungutEmptyState(
              icon: Icons.event_note_outlined,
              title: 'Perjalanan aksimu dimulai di sini',
              message: _scope == 'created'
                  ? 'Event yang kamu buat akan muncul di sini.'
                  : _scope == 'joined'
                  ? 'Event yang kamu ikuti akan muncul di sini.'
                  : 'Event yang kamu buat atau ikuti akan tampil di sini.',
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: _events.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) => _EventCard(
          event: _events[index],
          onTap: () async {
            await Navigator.of(context).push<bool>(
              MaterialPageRoute(
                builder: (_) => EventDetailPage(eventId: _events[index].id),
              ),
            );
            _load();
          },
        ),
      ),
    );
  }
}

class _PageMessage extends StatelessWidget {
  const _PageMessage({required this.icon, required this.message, this.action});

  final IconData icon;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final compact =
          !constraints.maxHeight.isFinite || constraints.maxHeight < 240;
      final content = Padding(
        padding: EdgeInsets.all(compact ? 8 : 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: compact ? 42 : 62,
              height: compact ? 42 : 62,
              decoration: const BoxDecoration(
                color: PungutColors.softGreen,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: compact ? 23 : 31,
                color: PungutColors.green,
              ),
            ),
            SizedBox(height: compact ? 6 : 13),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: PungutColors.ink,
                height: 1.45,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (action != null) ...[
              SizedBox(height: compact ? 4 : 12),
              action!,
            ],
          ],
        ),
      );
      final panel = Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: PungutColors.line),
        ),
        child: content,
      );
      return compact
          ? SingleChildScrollView(child: panel)
          : Center(child: panel);
    },
  );
}

String _eventDate(DateTime? value) {
  if (value == null) return 'Jadwal belum ditentukan';
  final date = value.toLocal();
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  final time =
      '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  return '${date.day} ${months[date.month - 1]} ${date.year} · $time WIB';
}

String _month(int month) => const [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
][month - 1];
