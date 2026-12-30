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
    return NestedScrollView(
      headerSliverBuilder: (_, _) => [
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const PageIntroHeader(
                title: 'Event',
                subtitle:
                    'Temukan dan ikuti kegiatan bersih-bersih lingkungan di seluruh Indonesia.',
                padding: EdgeInsets.fromLTRB(16, 4, 16, 2),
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
                      actionLabel: isLoggedIn && _section != 2 ? 'Buat event' : null,
                      onAction: isLoggedIn && _section != 2 ? _openCreate : null,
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
    );
  }

  Widget _explore() {
    return RefreshIndicator(
      onRefresh: _loadEvents,
      child: ListView(
        padding: EdgeInsets.zero,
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
                  SizedBox(
                    height: 44,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        _FilterChip(
                          label: 'Semua',
                          selected: _category.isEmpty,
                          onTap: () => _setCategory(''),
                        ),
                        const SizedBox(width: 7),
                        _FilterChip(
                          label: 'Pantai',
                          selected: _category == 'beach',
                          onTap: () => _setCategory('beach'),
                        ),
                        const SizedBox(width: 7),
                        _FilterChip(
                          label: 'Sungai',
                          selected: _category == 'river',
                          onTap: () => _setCategory('river'),
                        ),
                        const SizedBox(width: 7),
                        _FilterChip(
                          label: 'Taman',
                          selected: _category == 'park',
                          onTap: () => _setCategory('park'),
                        ),
                        const SizedBox(width: 7),
                        _FilterChip(
                          label: 'Hutan',
                          selected: _category == 'forest',
                          onTap: () => _setCategory('forest'),
                        ),
                        const SizedBox(width: 7),
                        _FilterChip(
                          label: 'Lainnya',
                          selected: _category == 'other',
                          onTap: () => _setCategory('other'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _FilterChip(
                        label: 'Semua waktu',
                        selected: _filter.isEmpty,
                        onTap: () => _setFilter(''),
                      ),
                      _FilterChip(
                        label: 'Minggu ini',
                        selected: _filter == 'week',
                        onTap: () => _setFilter('week'),
                      ),
                      PopupMenuButton<String>(
                        tooltip: 'Urutkan event',
                        onSelected: (value) {
                          setState(() => _sort = value);
                          _loadEvents();
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'date', child: Text('Terdekat')),
                          PopupMenuItem(
                            value: 'newest',
                            child: Text('Terbaru'),
                          ),
                        ],
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: PungutColors.line),
                          ),
                          child: SizedBox(
                            width: 38,
                            height: 34,
                            child: Icon(
                              _sort == 'date'
                                  ? Icons.swap_vert_rounded
                                  : Icons.schedule_rounded,
                              size: 19,
                              color: PungutColors.deepGreen,
                            ),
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

  void _setFilter(String value) {
    setState(() => _filter = value);
    _loadEvents();
  }

  void _setCategory(String value) {
    setState(() => _category = value);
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

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) =>
      PungutChoiceChip(label: label, selected: selected, onTap: onTap);
}

class _EventCard extends StatelessWidget {
  const _EventCard({required this.event, required this.onTap});

  final CleanupEvent event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final date = event.eventDate?.toLocal();
    final publicationLabel = event.isArchived
        ? 'Diarsipkan'
        : event.status == 'draft'
        ? 'Draf'
        : null;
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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        PungutBadge(
                          event.categoryLabel,
                          icon: Icons.spa_outlined,
                          color: PungutVisual.evergreen,
                          background: PungutVisual.ivory.withValues(alpha: .97),
                        ),
                        if (publicationLabel != null) ...[
                          const SizedBox(height: 6),
                          PungutBadge(
                            publicationLabel,
                            icon: event.isArchived
                                ? Icons.archive_outlined
                                : Icons.edit_note_outlined,
                            color: PungutVisual.evergreen,
                            background: PungutVisual.ivory.withValues(alpha: .97),
                          ),
                        ],
                      ],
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
  int _statusFilter = 0;
  bool? _wasLoggedIn;

  List<CleanupEvent> get _filteredEvents => switch (_statusFilter) {
    1 => _events
        .where((event) => event.status == 'draft' && !event.isArchived)
        .toList(),
    2 => _events
        .where((event) => event.status == 'published' && !event.isArchived)
        .toList(),
    3 => _events.where((event) => event.isArchived).toList(),
    _ => _events,
  };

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
              const SizedBox(height: 8),
              const Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: EdgeInsets.only(bottom: 6, left: 2),
                  child: Text(
                    'Status publikasi',
                    style: TextStyle(
                      color: PungutColors.muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              PungutSegmentedTabs(
                key: const ValueKey('my-event-publication-filter'),
                labels: const ['Semua', 'Draf', 'Terbit', 'Arsip'],
                selectedIndex: _statusFilter,
                onSelected: (index) => setState(() => _statusFilter = index),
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
    final events = _filteredEvents;
    if (events.isEmpty) {
      final emptyState = switch (_statusFilter) {
        1 => (
          Icons.edit_note_outlined,
          'Belum ada draf',
          'Draf yang belum diarsipkan akan tampil di sini.',
        ),
        2 => (
          Icons.event_available_outlined,
          'Belum ada event terbit',
          'Event yang sudah dipublikasikan akan tampil di sini.',
        ),
        3 => (
          Icons.archive_outlined,
          'Arsip masih kosong',
          'Event yang dipindahkan ke Arsip tetap tersimpan di sini.',
        ),
        _ => (
          Icons.event_note_outlined,
          'Perjalanan aksimu dimulai di sini',
          _scope == 'created'
              ? 'Event yang kamu buat akan muncul di sini.'
              : _scope == 'joined'
              ? 'Event yang kamu ikuti akan muncul di sini.'
              : 'Event yang kamu buat atau ikuti akan tampil di sini.',
        ),
      };
      return RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 22),
            PungutEmptyState(
              icon: emptyState.$1,
              title: emptyState.$2,
              message: emptyState.$3,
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
        itemCount: events.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) => _EventCard(
          event: events[index],
          onTap: () async {
            await Navigator.of(context).push<bool>(
              MaterialPageRoute(
                builder: (_) => EventDetailPage(eventId: events[index].id),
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
