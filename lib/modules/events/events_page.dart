import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import 'models.dart';

/// Modul 2 - Event Management & Location Report (PIC: Michelle Yuyun Margarethy Aritonang).
/// API daftar event: GET /api/events/.
class EventsPage extends StatefulWidget {
  const EventsPage({super.key});

  @override
  State<EventsPage> createState() => _EventsPageState();
}

class _EventsPageState extends State<EventsPage> {
  static const _requestTimeout = Duration(seconds: 12);

  List<CleanupEvent> _events = const [];
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadEvents());
  }

  Future<void> _loadEvents() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final payload = await context
          .read<Session>()
          .api
          .get('/api/events/')
          .timeout(_requestTimeout);
      final events = CleanupEvent.listFromJson(payload);
      if (!mounted) return;
      setState(() => _events = events);
    } on TimeoutException {
      if (!mounted) return;
      setState(() => _error = 'Server terlalu lama merespons. Coba lagi.');
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message);
    } on FormatException {
      if (!mounted) return;
      setState(() => _error = 'Data event dari server tidak dapat dibaca.');
    } on TypeError {
      if (!mounted) return;
      setState(() => _error = 'Format data event dari server tidak sesuai.');
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _error = 'Terjadi kesalahan saat memuat event. Coba lagi.',
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const _EventsIntro(),
        Expanded(child: _content()),
      ],
    );
  }

  Widget _content() {
    if (_loading && _events.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null && _events.isEmpty) {
      return _EventsMessage(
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
      return _EventsMessage(
        icon: Icons.event_busy_outlined,
        message: 'Belum ada event clean-up yang tersedia.',
        action: OutlinedButton.icon(
          onPressed: _loadEvents,
          icon: const Icon(Icons.refresh),
          label: const Text('Muat ulang'),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadEvents,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
        itemCount: _events.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) => _EventCard(event: _events[index]),
      ),
    );
  }
}

class _EventsIntro extends StatelessWidget {
  const _EventsIntro();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Event & Laporan',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 4),
          const Text(
            'Temukan aksi clean-up dan lihat informasi dari penyelenggara.',
            style: TextStyle(color: PungutColors.muted),
          ),
        ],
      ),
    );
  }
}

class _EventCard extends StatelessWidget {
  const _EventCard({required this.event});

  final CleanupEvent event;

  @override
  Widget build(BuildContext context) {
    final category = event.categoryLabel;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Icon(Icons.event_outlined, color: PungutColors.green),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    event.title ?? 'Nama event belum tersedia',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: PungutColors.ink,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            if (category != null) ...[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: PungutColors.softGreen,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    child: Text(
                      category,
                      style: const TextStyle(
                        color: PungutColors.deepGreen,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            _EventInfo(
              icon: Icons.calendar_month_outlined,
              text: _formatDate(event.eventDate),
            ),
            const SizedBox(height: 7),
            _EventInfo(
              icon: Icons.location_on_outlined,
              text: event.locationName ?? 'Lokasi belum dicantumkan',
            ),
            if (event.organizer != null) ...[
              const SizedBox(height: 7),
              _EventInfo(
                icon: Icons.person_outline,
                text: 'Penyelenggara: ${event.organizer}',
              ),
            ],
            if (event.quota != null) ...[
              const SizedBox(height: 7),
              _EventInfo(
                icon: Icons.groups_outlined,
                text: 'Kuota ${event.quota} volunteer',
              ),
            ],
            if (event.lifecycleStatusLabel != null) ...[
              const SizedBox(height: 7),
              _EventInfo(
                icon: Icons.info_outline,
                text: event.lifecycleStatusLabel!,
              ),
            ],
            if (event.description != null) ...[
              const SizedBox(height: 12),
              Text(
                event.description!,
                style: const TextStyle(color: PungutColors.muted, height: 1.4),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
      ),
    );
  }

  static String _formatDate(DateTime? value) {
    if (value == null) return 'Jadwal belum ditentukan';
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
    final date = value.toLocal();
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '${date.day} ${months[date.month - 1]} ${date.year} · $hour:$minute';
  }
}

class _EventInfo extends StatelessWidget {
  const _EventInfo({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: PungutColors.muted),
        const SizedBox(width: 8),
        Expanded(child: Text(text)),
      ],
    );
  }
}

class _EventsMessage extends StatelessWidget {
  const _EventsMessage({
    required this.icon,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: PungutColors.muted),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}
