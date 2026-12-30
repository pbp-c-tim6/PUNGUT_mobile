import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api_client.dart';
import '../../core/config.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import 'event_ui.dart';
import 'event_form_page.dart';
import 'models.dart';

class EventDetailPage extends StatefulWidget {
  const EventDetailPage({super.key, required this.eventId});

  final int eventId;

  @override
  State<EventDetailPage> createState() => _EventDetailPageState();
}

class _EventDetailPageState extends State<EventDetailPage> {
  CleanupEvent? _event;
  String? _error;
  bool _loading = true;
  bool _working = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final payload = await context.read<Session>().api.get(
        '/api/events/${widget.eventId}/',
      );
      if (mounted) setState(() => _event = CleanupEvent.fromJson(payload));
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Detail event belum dapat dimuat.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submitAction(String path, {String? successMessage}) async {
    if (_working) return;
    setState(() => _working = true);
    try {
      final payload = await context.read<Session>().api.post(path);
      if (payload is Map) {
        setState(() => _event = CleanupEvent.fromJson(payload));
      } else {
        await _load();
      }
      if (successMessage != null && mounted) _message(successMessage);
    } on ApiException catch (error) {
      if (mounted) _message(error.message);
    } catch (_) {
      if (mounted) _message('Aksi belum berhasil. Coba lagi.');
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _archive() async {
    final isDraft = _event?.status == 'draft';
    final shouldArchive = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Arsipkan event?'),
        content: Text(
          isDraft
              ? 'Draf akan dipindahkan ke Arsip dan tetap tersimpan. Draf yang diarsipkan tidak lagi dapat diedit atau dipublikasikan.'
              : 'Event akan dipindahkan ke Arsip tanpa menghapus datanya. Event terbit hanya dapat diarsipkan sebelum dimulai dan setidaknya 24 jam sebelum jadwal.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Kembali'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Arsipkan'),
          ),
        ],
      ),
    );
    if (shouldArchive != true || !mounted) return;
    setState(() => _working = true);
    try {
      await context.read<Session>().api.delete(
        '/api/events/${widget.eventId}/',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isDraft
                ? 'Draf dipindahkan ke Arsip. Data tetap tersimpan.'
                : 'Event dipindahkan ke Arsip. Data tetap tersimpan.',
          ),
        ),
      );
      Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (mounted) _message(error.message);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _edit() async {
    final event = _event;
    if (event == null) return;
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => EventFormPage(event: event)),
    );
    if (changed == true) _load();
  }

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _openLocation(CleanupEvent event) async {
    final hasCoordinates = event.latitude != null && event.longitude != null;
    final query = hasCoordinates
        ? '${event.latitude},${event.longitude}'
        : event.locationName.trim();
    if (query.isEmpty) return;

    try {
      final opened = await launchUrl(
        Uri.https('www.google.com', '/maps/search/', {
          'api': '1',
          'query': query,
        }),
        mode: LaunchMode.externalApplication,
      );
      if (!opened && mounted) _message('Tidak dapat membuka peta lokasi.');
    } catch (_) {
      if (mounted) _message('Gagal membuka lokasi di peta.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final event = _event;
    return Scaffold(
      appBar: AppBar(title: const Text('Detail event')),
      body: _loading && event == null
          ? const Center(child: CircularProgressIndicator())
          : _error != null && event == null
          ? _MessageState(
              message: _error!,
              action: TextButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh),
                label: const Text('Coba lagi'),
              ),
            )
          : event == null
          ? const _MessageState(message: 'Event tidak ditemukan.')
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                children: [
                  _EventHero(event: event),
                  const SizedBox(height: 14),
                  _InfoCard(
                    children: [
                      _DetailLine(
                        Icons.calendar_month_outlined,
                        _dateRange(event.eventDate, event.eventEnd),
                      ),
                      _DetailLine(
                        Icons.location_on_outlined,
                        _locationLabel(event),
                        onTap:
                            event.locationName.trim().isNotEmpty ||
                                (event.latitude != null &&
                                    event.longitude != null)
                            ? () => _openLocation(event)
                            : null,
                      ),
                      _DetailLine(
                        Icons.groups_outlined,
                        _participantSummary(event),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _OrganizerCard(
                    name: event.organizerDisplayName.isEmpty
                        ? event.organizer
                        : event.organizerDisplayName,
                  ),
                  const SizedBox(height: 16),
                  _SectionCard(
                    title: 'Tentang kegiatan',
                    icon: Icons.eco_outlined,
                    child: Text(
                      event.description.isEmpty
                          ? 'Belum ada deskripsi.'
                          : event.description,
                      style: const TextStyle(height: 1.5),
                    ),
                  ),
                  if (event.organizerNotes.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    _SectionCard(
                      title: 'Catatan penyelenggara',
                      icon: Icons.sticky_note_2_outlined,
                      child: Text(
                        event.organizerNotes,
                        style: const TextStyle(height: 1.5),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  _actions(event),
                  const SizedBox(height: 18),
                  _EventComments(
                    eventId: event.id,
                    canWrite: event.status == 'published' && !event.isArchived,
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _error!,
                      style: const TextStyle(color: PungutColors.orange),
                    ),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _actions(CleanupEvent event) {
    final loggedIn = context.watch<Session>().isLoggedIn;
    final canEdit =
        event.isOwner &&
        !event.isArchived &&
        event.lifecycleStatus != 'completed';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (event.isArchived)
          const _ActionNote('Event sudah diarsipkan.')
        else if (event.status == 'draft') ...[
          if (canEdit)
            FilledButton.icon(
              onPressed: _working ? null : _edit,
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Edit draf'),
            ),
          if (canEdit) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _working ? null : _archive,
              icon: const Icon(Icons.archive_outlined),
              label: const Text('Arsipkan draf'),
            ),
          ],
        ] else if (event.isOwner && event.lifecycleStatus == 'not_started') ...[
          OutlinedButton.icon(
            onPressed: _working ? null : _edit,
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Edit event'),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _working
                ? null
                : () => _submitAction(
                    '/api/events/${event.id}/start/',
                    successMessage: 'Event dimulai.',
                  ),
            icon: const Icon(Icons.play_arrow),
            label: Text(_working ? 'Memproses…' : 'Mulai event'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _working ? null : _archive,
            icon: const Icon(Icons.archive_outlined),
            label: const Text('Arsipkan event'),
          ),
        ] else if (event.isOwner && event.lifecycleStatus == 'ongoing') ...[
          OutlinedButton.icon(
            onPressed: _working ? null : _edit,
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Edit informasi event'),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _working
                ? null
                : () => _submitAction(
                    '/api/events/${event.id}/complete/',
                    successMessage: 'Event ditandai selesai.',
                  ),
            icon: const Icon(Icons.check_circle_outline),
            label: Text(_working ? 'Memproses…' : 'Selesaikan event'),
          ),
        ] else if (event.isOwner && event.lifecycleStatus == 'completed')
          const _ActionNote(
            'Event selesai. Data kegiatannya tetap dapat dilihat.',
          )
        else if (!loggedIn)
          const _ActionNote(
            'Login melalui tab Profil untuk bergabung dengan event.',
          )
        else if (event.isJoined && event.canCancelJoin)
          OutlinedButton.icon(
            onPressed: _working
                ? null
                : () => _submitAction(
                    '/api/events/${event.id}/cancel-join/',
                    successMessage: 'Keikutsertaan dibatalkan.',
                  ),
            icon: const Icon(Icons.event_busy_outlined),
            label: Text(_working ? 'Memproses…' : 'Batalkan keikutsertaan'),
          )
        else if (event.canJoin)
          FilledButton.icon(
            onPressed: _working
                ? null
                : () => _submitAction(
                    '/api/events/${event.id}/join/',
                    successMessage: 'Kamu bergabung di event ini.',
                  ),
            icon: const Icon(Icons.volunteer_activism_outlined),
            label: Text(_working ? 'Memproses…' : 'Gabung event'),
          )
        else
          _ActionNote(
            event.isJoined
                ? 'Pembatalan keikutsertaan sudah ditutup.'
                : event.participantCount >= event.quota
                ? 'Kuota event sudah penuh.'
                : 'Pendaftaran event sudah ditutup.',
          ),
      ],
    );
  }
}

class _EventHero extends StatelessWidget {
  const _EventHero({required this.event});

  final CleanupEvent event;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(25),
    child: SizedBox(
      height: 306,
      child: Stack(
        fit: StackFit.expand,
        children: [
          _DetailCover(path: event.coverImage, category: event.category),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x44000000),
                  Colors.transparent,
                  Color(0xC9000000),
                ],
                stops: [0, .38, 1],
              ),
            ),
          ),
          Positioned(
            left: 14,
            right: 14,
            top: 14,
            child: Wrap(
              spacing: 7,
              runSpacing: 6,
              children: [
                PungutBadge(
                  event.categoryLabel,
                  icon: Icons.spa_outlined,
                  background: Colors.white.withValues(alpha: .95),
                ),
                PungutBadge(
                  event.lifecycleStatusLabel,
                  icon: Icons.event_available_outlined,
                  color: PungutVisual.evergreen,
                  background: Colors.white.withValues(alpha: .9),
                ),
                if (event.status == 'draft' && !event.isArchived)
                  const PungutBadge('Draf', icon: Icons.edit_note_outlined),
                if (event.isArchived)
                  const PungutBadge('Diarsipkan', icon: Icons.archive_outlined),
              ],
            ),
          ),
          Positioned(
            left: 18,
            right: 18,
            bottom: 19,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'BERSAMA UNTUK LINGKUNGAN',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.3,
                    shadows: [Shadow(color: Colors.black45, blurRadius: 5)],
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  event.title,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontFamily: 'serif',
                    fontSize: 27,
                    height: 1.08,
                    fontWeight: FontWeight.w700,
                    shadows: const [
                      Shadow(color: Colors.black54, blurRadius: 7),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _DetailCover extends StatelessWidget {
  const _DetailCover({required this.path, required this.category});

  final String? path;
  final String category;

  @override
  Widget build(BuildContext context) {
    return PungutCoverVisual(
      imageUrl: path == null || path!.isEmpty
          ? null
          : AppConfig.absoluteUrl(path!),
      category: category,
      height: 306,
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    elevation: 4,
    shadowColor: PungutVisual.evergreen.withValues(alpha: .10),
    color: PungutVisual.ivory,
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(height: 18),
            children[i],
          ],
        ],
      ),
    ),
  );
}

class _DetailLine extends StatelessWidget {
  const _DetailLine(this.icon, this.text, {this.onTap});

  final IconData icon;
  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 19, color: PungutVisual.leaf),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(height: 1.35))),
          if (onTap != null) ...[
            const SizedBox(width: 6),
            const Icon(
              Icons.open_in_new_rounded,
              size: 16,
              color: PungutVisual.leaf,
            ),
          ],
        ],
      ),
    );
    if (onTap == null) return row;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: row,
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    elevation: 3,
    shadowColor: PungutVisual.evergreen.withValues(alpha: .08),
    color: Colors.white,
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 31,
                height: 31,
                decoration: const BoxDecoration(
                  color: PungutVisual.mint,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: PungutVisual.evergreen, size: 17),
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(
                      fontFamily: 'serif',
                      color: PungutVisual.forest,
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          child,
        ],
      ),
    ),
  );
}

class _OrganizerCard extends StatelessWidget {
  const _OrganizerCard({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 22,
            backgroundColor: PungutColors.softGreen,
            child: Icon(Icons.groups_2_outlined, color: PungutColors.green),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Diselenggarakan oleh',
                  style: TextStyle(color: PungutColors.muted, fontSize: 11),
                ),
                const SizedBox(height: 3),
                Text(
                  name.isEmpty ? 'Komunitas PUNGUT' : name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: PungutColors.ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.verified_user_outlined,
            color: PungutColors.moss,
            size: 19,
          ),
        ],
      ),
    ),
  );
}

class _ActionNote extends StatelessWidget {
  const _ActionNote(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFFEEF3EC),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: PungutColors.line),
    ),
    child: Row(
      children: [
        const Icon(Icons.info_outline_rounded, color: PungutColors.green),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: PungutColors.deepGreen,
              height: 1.35,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
}

class _MessageState extends StatelessWidget {
  const _MessageState({required this.message, this.action});

  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.event_busy_outlined,
            size: 44,
            color: PungutColors.muted,
          ),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          ?action,
        ],
      ),
    ),
  );
}

class _EventComments extends StatefulWidget {
  const _EventComments({required this.eventId, required this.canWrite});

  final int eventId;
  final bool canWrite;

  @override
  State<_EventComments> createState() => _EventCommentsState();
}

class _EventCommentsState extends State<_EventComments> {
  final _controller = TextEditingController();
  List<EventComment> _comments = const [];
  String? _error;
  bool _loading = true;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final payload = await context.read<Session>().api.get(
        '/api/events/${widget.eventId}/comments/',
      );
      if (mounted) {
        setState(() => _comments = EventComment.listFromJson(payload));
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Komentar belum dapat dimuat.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _send() async {
    final content = _controller.text.trim();
    if (content.isEmpty || _sending) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final payload = await context.read<Session>().api.post(
        '/api/events/${widget.eventId}/comments/',
        body: {'content': content},
      );
      if (!mounted) return;
      setState(() {
        _comments = [..._comments, EventComment.fromJson(payload)];
        _controller.clear();
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _toggleLike(EventComment comment) async {
    try {
      final payload = await context.read<Session>().api.post(
        '/api/events/${widget.eventId}/comments/${comment.id}/like/',
      ) as Map;
      if (!mounted) return;
      final liked = payload['liked'] == true;
      final count = payload['total_likes'] is num
          ? (payload['total_likes'] as num).toInt()
          : comment.likeCount;
      setState(() {
        _comments = [
          for (final current in _comments)
            if (current.id == comment.id)
              current.copyWith(isLiked: liked, likeCount: count)
            else
              current,
        ];
      });
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final loggedIn = context.watch<Session>().isLoggedIn;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Komentar',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                Text(
                  '${_comments.length}',
                  style: const TextStyle(color: PungutColors.muted),
                ),
              ],
            ),
            if (widget.canWrite && loggedIn) ...[
              const SizedBox(height: 10),
              TextField(
                controller: _controller,
                maxLength: 1000,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(hintText: 'Tulis komentar…'),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: _sending ? null : _send,
                  icon: _sending
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send_outlined),
                  label: Text(_sending ? 'Mengirim…' : 'Kirim'),
                ),
              ),
            ] else if (widget.canWrite && !loggedIn) ...[
              const SizedBox(height: 8),
              const Text(
                'Login melalui tab Profil untuk menulis komentar.',
                style: TextStyle(color: PungutColors.muted),
              ),
            ],
            if (_error != null) ...[
              Text(_error!, style: const TextStyle(color: PungutColors.orange)),
              TextButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh),
                label: const Text('Muat ulang komentar'),
              ),
            ],
            if (_loading && _comments.isEmpty)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_comments.isEmpty && _error == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'Belum ada komentar.',
                  style: TextStyle(color: PungutColors.muted),
                ),
              )
            else
              for (var i = 0; i < _comments.length; i++) ...[
                if (i > 0) const Divider(height: 18),
                _CommentTile(
                  comment: _comments[i],
                  canLike: widget.canWrite && loggedIn,
                  onLike: () => _toggleLike(_comments[i]),
                ),
              ],
          ],
        ),
      ),
    );
  }
}

class _CommentTile extends StatelessWidget {
  const _CommentTile({
    required this.comment,
    required this.canLike,
    required this.onLike,
  });

  final EventComment comment;
  final bool canLike;
  final VoidCallback onLike;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 7,
        runSpacing: 4,
        children: [
          Text(
            comment.authorDisplayName,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: PungutColors.ink,
            ),
          ),
          if (comment.createdAt != null)
            Text(
              _commentDate(comment.createdAt!),
              style: const TextStyle(fontSize: 12, color: PungutColors.muted),
            ),
        ],
      ),
      const SizedBox(height: 5),
      Text(comment.content, style: const TextStyle(height: 1.4)),
      if (canLike)
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: onLike,
            icon: Icon(
              comment.isLiked ? Icons.favorite : Icons.favorite_border,
              size: 18,
            ),
            label: Text(
              '${comment.isLiked ? 'Batal suka' : 'Suka'} · ${comment.likeCount}',
            ),
          ),
        )
      else if (comment.likeCount > 0)
        Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(
            '♡ ${comment.likeCount} suka',
            style: const TextStyle(fontSize: 12, color: PungutColors.muted),
          ),
        ),
    ],
  );
}

String _commentDate(DateTime value) {
  final date = value.toLocal();
  return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
}

String _dateRange(DateTime? start, DateTime? end) {
  if (start == null) return 'Jadwal belum ditentukan';
  final startLocal = start.toLocal();
  if (end == null) {
    return '${_date(startLocal)}\n${_time(startLocal)} WIB';
  }
  final endLocal = end.toLocal();
  if (_sameDate(startLocal, endLocal)) {
    return '${_date(startLocal)}\n${_time(startLocal)}–${_time(endLocal)} WIB';
  }
  return '${_date(startLocal)} · ${_time(startLocal)} WIB\n'
      '${_date(endLocal)} · ${_time(endLocal)} WIB';
}

const _weekdays = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];
const _months = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

String _date(DateTime value) =>
    '${_weekdays[value.weekday - 1]}, ${value.day} ${_months[value.month - 1]} ${value.year}';
String _time(DateTime value) =>
    '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
bool _sameDate(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String _locationLabel(CleanupEvent event) {
  final locationName = event.locationName.trim();
  if (locationName.isNotEmpty) return locationName;
  if (event.latitude != null && event.longitude != null) {
    return '${event.latitude}, ${event.longitude}';
  }
  return 'Lokasi belum dicantumkan';
}

String _participantSummary(CleanupEvent event) {
  if (event.quota <= 0) {
    return '${event.participantCount} peserta terdaftar · kuota belum ditentukan';
  }
  final remaining = (event.quota - event.participantCount).clamp(
    0,
    event.quota,
  );
  return '${event.participantCount} dari ${event.quota} peserta · $remaining tempat tersisa';
}
