import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/config.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../accounts/screens/profile_page.dart';
import '../accounts/screens/login_page.dart';
import 'models.dart';

/// Modul 4 - Detail aktivitas, exact date, like, komentar + reply (1 level), share, dan hapus.
class ActivityDetailPage extends StatefulWidget {
  const ActivityDetailPage({super.key, required this.initialItem});

  final ActivityItem initialItem;

  @override
  State<ActivityDetailPage> createState() => _ActivityDetailPageState();
}

class _ActivityDetailPageState extends State<ActivityDetailPage> {
  static const _months = [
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

  late ActivityItem _item = widget.initialItem;
  List<CommentItem> _comments = const [];
  bool _loadingComments = true;
  bool _togglingLike = false;
  bool _sendingComment = false;
  String? _commentsError;
  int? _replyRootId;
  String? _replyTargetName;
  final _commentCtrl = TextEditingController();
  final _commentFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _loadDetails();
  }

  @override
  void dispose() {
    _commentCtrl.dispose();
    _commentFocus.dispose();
    super.dispose();
  }

  String _formatExactDate(DateTime dt) {
    final dd = dt.day.toString().padLeft(2, '0');
    final mm = _months[dt.month - 1];
    final hh = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$dd $mm ${dt.year}, $hh:$min';
  }

  Future<void> _loadDetails() async {
    setState(() {
      _loadingComments = true;
      _commentsError = null;
    });
    final api = context.read<Session>().api;
    try {
      final results = await Future.wait([
        api.get('/api/activity/${_item.id}/'),
        api.get('/api/activity/${_item.id}/comments/'),
      ]);
      if (!mounted) return;
      final detailJson = results[0] as Map<String, dynamic>;
      final commentList = results[1] as List<dynamic>;
      setState(() {
        _item = ActivityItem.fromJson(detailJson);
        _comments = [
          for (final c in commentList)
            CommentItem.fromJson(c as Map<String, dynamic>),
        ];
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _commentsError = e.message);
    } finally {
      if (mounted) setState(() => _loadingComments = false);
    }
  }

  Future<void> _requireLogin() async {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const LoginPage()));
  }

  Future<void> _toggleLike() async {
    final session = context.read<Session>();
    if (!session.isLoggedIn) {
      await _requireLogin();
      return;
    }
    if (_togglingLike) return;
    setState(() => _togglingLike = true);
    try {
      final res = await session.api.post(
        '/api/activity/${_item.id}/like/',
      ) as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        _item = _item.copyWith(
          isLiked: res['liked'] as bool? ?? !_item.isLiked,
          likeCount: res['total_likes'] as int? ?? _item.likeCount,
        );
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _togglingLike = false);
    }
  }

  Future<void> _shareActivity() async {
    final url = AppConfig.absoluteUrl('/activity/${_item.id}/');
    await Clipboard.setData(ClipboardData(text: '${_item.title} - $url'));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Tautan aktivitas disalin ke clipboard!')),
    );
  }

  void _startReply({required int rootId, required CommentItem target}) {
    final targetHandle = target.authorUsername.trim().isNotEmpty
        ? target.authorUsername.trim()
        : target.authorName.trim();
    setState(() {
      _replyRootId = rootId;
      _replyTargetName = targetHandle;
    });
    _commentFocus.requestFocus();
  }

  void _cancelReply() {
    setState(() {
      _replyRootId = null;
      _replyTargetName = null;
    });
  }

  Future<void> _toggleCommentLike(CommentItem comment, {int? rootId}) async {
    final session = context.read<Session>();
    if (!session.isLoggedIn) {
      await _requireLogin();
      return;
    }
    try {
      final res = await session.api.post(
        '/api/activity/comments/${comment.id}/like/',
      ) as Map<String, dynamic>;
      if (!mounted) return;
      final liked = res['liked'] as bool? ?? !comment.isLiked;
      final total = res['total_likes'] as int? ?? comment.likeCount;
      setState(() {
        _comments = [
          for (final c in _comments)
            if (rootId == null && c.id == comment.id)
              c.copyWith(isLiked: liked, likeCount: total)
            else if (rootId != null && c.id == rootId)
              c.copyWith(
                replies: [
                  for (final r in c.replies)
                    r.id == comment.id
                        ? r.copyWith(isLiked: liked, likeCount: total)
                        : r,
                ],
              )
            else
              c,
        ];
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _submitComment() async {
    var content = _commentCtrl.text.trim();
    if (content.isEmpty) return;

    final session = context.read<Session>();
    if (!session.isLoggedIn) {
      await _requireLogin();
      return;
    }

    if (_replyRootId != null && _replyTargetName != null) {
      final prefix = '@$_replyTargetName';
      if (!content.startsWith(prefix)) {
        content = '$prefix $content';
      }
    }

    setState(() => _sendingComment = true);
    try {
      final res = await session.api.post(
        '/api/activity/${_item.id}/comments/',
        body: {
          'content': content,
          if (_replyRootId != null) 'parent': _replyRootId,
        },
      ) as Map<String, dynamic>;
      if (!mounted) return;
      final created = CommentItem.fromJson(res);
      final targetRootId = _replyRootId;
      _commentCtrl.clear();
      setState(() {
        if (targetRootId != null) {
          _comments = [
            for (final c in _comments)
              c.id == targetRootId
                  ? c.copyWith(replies: [...c.replies, created])
                  : c,
          ];
        } else {
          _comments = [..._comments, created];
        }
        _replyRootId = null;
        _replyTargetName = null;
        _item = _item.copyWith(commentCount: _item.commentCount + 1);
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _sendingComment = false);
    }
  }

  Future<void> _deleteActivity() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus aktivitas?'),
        content: const Text('Aktivitas yang dihapus tidak bisa dikembalikan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFD92D20),
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await context.read<Session>().api.delete('/api/activity/${_item.id}/');
      if (mounted) Navigator.of(context).pop('deleted');
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  void _openImageViewer(String imageUrl) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (dialogContext) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                minScale: 0.8,
                maxScale: 4.0,
                child: Image.network(
                  imageUrl,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Icon(
                    Icons.broken_image_outlined,
                    color: Colors.white54,
                    size: 56,
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: IconButton(
                    tooltip: 'Tutup',
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black54,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final session = context.watch<Session>();
    final isOwner = session.isLoggedIn && session.user?.id == _item.userId;
    final canDelete =
        (isOwner && _item.verificationStatus != 'verified') || session.isAdmin;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_item);
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Detail Aktivitas')),
        body: Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                color: PungutColors.green,
                onRefresh: _loadDetails,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Row(
                      children: [
                        GestureDetector(
                          onTap: () => openUserProfile(context, _item.userId),
                          child: CircleAvatar(
                            radius: 22,
                            backgroundColor: const Color(0xFFA7DEC9),
                            backgroundImage: _item.authorAvatarUrl != null
                                ? NetworkImage(_item.authorAvatarUrl!)
                                : null,
                            child: _item.authorAvatarUrl == null
                                ? Text(
                                    _item.authorInitials,
                                    style: const TextStyle(
                                      color: PungutColors.ink,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  )
                                : null,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: GestureDetector(
                            onTap: () => openUserProfile(context, _item.userId),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _item.authorName,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: PungutColors.ink,
                                  ),
                                ),
                                Text(
                                  '@${_item.authorUsername} · ${_formatExactDate(_item.createdAt)}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: PungutColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (_item.photoUrl != null) ...[
                      GestureDetector(
                        onTap: () => _openImageViewer(_item.photoUrl!),
                        child: Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: Image.network(
                                _item.photoUrl!,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                loadingBuilder: (context, child, progress) {
                                  if (progress == null) return child;
                                  return Container(
                                    height: 200,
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
                                errorBuilder: (_, _, _) =>
                                    const SizedBox.shrink(),
                              ),
                            ),
                            Positioned(
                              right: 10,
                              bottom: 10,
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: Colors.black54,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.zoom_out_map,
                                  size: 16,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    Text(
                      _item.title,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: PungutColors.ink,
                      ),
                    ),
                    if (_item.description.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        _item.description,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: PungutColors.ink,
                          height: 1.5,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _StatChip(
                          icon: Icons.timer_outlined,
                          label: '${_item.durationMinutes} menit',
                        ),
                        _StatChip(
                          icon: Icons.place_outlined,
                          label: _item.location,
                        ),
                        _StatChip(
                          icon: Icons.visibility_outlined,
                          label: '${_item.viewsCount} dilihat',
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: PungutColors.deepGreen,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Dampak Kebersihan',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: _ImpactMetric(
                                  value: '${_item.wasteCollected} kg',
                                  label: 'dikumpulkan',
                                ),
                              ),
                              Expanded(
                                child: _ImpactMetric(
                                  value: '${_item.volunteersCount}',
                                  label: 'relawan',
                                ),
                              ),
                              Expanded(
                                child: _ImpactMetric(
                                  value: '${_item.distanceCovered} km',
                                  label: 'terjangkau',
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Icon(
                          _item.isLiked
                              ? Icons.thumb_up
                              : Icons.thumb_up_outlined,
                          size: 16,
                          color: _item.isLiked
                              ? PungutColors.green
                              : PungutColors.muted,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${_item.likeCount} disukai',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: PungutColors.muted,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${_item.commentCount} komentar · ${_item.viewsCount} dilihat',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: PungutColors.muted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _ActionPillButton(
                            icon: _item.isLiked
                                ? Icons.thumb_up
                                : Icons.thumb_up_outlined,
                            active: _item.isLiked,
                            tooltip: 'Suka',
                            onTap: _toggleLike,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _ActionPillButton(
                            icon: Icons.chat_bubble_outline,
                            tooltip: 'Komentar',
                            onTap: () {
                              _cancelReply();
                              _commentFocus.requestFocus();
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _ActionPillButton(
                            icon: Icons.share_outlined,
                            tooltip: 'Bagikan',
                            onTap: _shareActivity,
                          ),
                        ),
                        if (canDelete) ...[
                          const SizedBox(width: 8),
                          Material(
                            color: const Color(0xFFD92D20),
                            borderRadius: BorderRadius.circular(20),
                            child: InkWell(
                              onTap: _deleteActivity,
                              borderRadius: BorderRadius.circular(20),
                              child: const SizedBox(
                                width: 42,
                                height: 38,
                                child: Icon(
                                  Icons.delete_outline,
                                  size: 20,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const Divider(height: 28, color: PungutColors.line),
                    Text(
                      'Komentar',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: PungutColors.ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (_loadingComments)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 20),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (_commentsError != null)
                      Text(
                        _commentsError!,
                        style: TextStyle(color: theme.colorScheme.error),
                      )
                    else if (_comments.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Text(
                          'Belum ada komentar. Jadilah yang pertama berkomentar!',
                          style: TextStyle(color: PungutColors.muted),
                        ),
                      )
                    else
                      for (final c in _comments)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: PungutColors.line),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _CommentEntry(
                                  comment: c,
                                  dateLabel: _formatExactDate(c.createdAt),
                                  onLike: () => _toggleCommentLike(c),
                                  onReply: () =>
                                      _startReply(rootId: c.id, target: c),
                                ),
                                if (c.replies.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  Container(
                                    margin: const EdgeInsets.only(left: 16),
                                    padding: const EdgeInsets.only(left: 14),
                                    decoration: const BoxDecoration(
                                      border: Border(
                                        left: BorderSide(
                                          color: PungutColors.line,
                                          width: 1.5,
                                        ),
                                      ),
                                    ),
                                    child: Column(
                                      children: [
                                        for (final reply in c.replies)
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              top: 10,
                                            ),
                                            child: _CommentEntry(
                                              comment: reply,
                                              avatarRadius: 14,
                                              dateLabel: _formatExactDate(
                                                reply.createdAt,
                                              ),
                                              onLike: () => _toggleCommentLike(
                                                reply,
                                                rootId: c.id,
                                              ),
                                              onReply: () => _startReply(
                                                rootId: c.id,
                                                target: reply,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 8, 12, 12),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: PungutColors.line)),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_replyTargetName != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            Text(
                              'Membalas @$_replyTargetName',
                              style: const TextStyle(
                                fontSize: 12,
                                color: PungutColors.green,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const Spacer(),
                            GestureDetector(
                              onTap: _cancelReply,
                              child: const Icon(
                                Icons.close,
                                size: 16,
                                color: PungutColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _commentCtrl,
                            focusNode: _commentFocus,
                            decoration: InputDecoration(
                              hintText: _replyTargetName != null
                                  ? 'Tulis balasan untuk @$_replyTargetName...'
                                  : (session.isLoggedIn
                                        ? 'Tulis komentar...'
                                        : 'Masuk untuk menulis komentar'),
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                            ),
                            onSubmitted: (_) => _submitComment(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filled(
                          onPressed: _sendingComment ? null : _submitComment,
                          style: IconButton.styleFrom(
                            backgroundColor: PungutColors.deepGreen,
                          ),
                          icon: _sendingComment
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(
                                  Icons.send,
                                  size: 18,
                                  color: Colors.white,
                                ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CommentEntry extends StatelessWidget {
  const _CommentEntry({
    required this.comment,
    required this.dateLabel,
    required this.onLike,
    required this.onReply,
    this.avatarRadius = 17,
  });

  final CommentItem comment;
  final String dateLabel;
  final VoidCallback onLike;
  final VoidCallback onReply;
  final double avatarRadius;

  Widget _buildContent() {
    final text = comment.content;
    if (text.startsWith('@')) {
      final spaceIdx = text.indexOf(' ');
      if (spaceIdx > 1) {
        final mention = text.substring(0, spaceIdx);
        final rest = text.substring(spaceIdx);
        return RichText(
          text: TextSpan(
            style: const TextStyle(
              fontSize: 13,
              color: PungutColors.ink,
              height: 1.35,
            ),
            children: [
              TextSpan(
                text: mention,
                style: const TextStyle(
                  color: Color(0xFF2563EB),
                  fontWeight: FontWeight.w600,
                ),
              ),
              TextSpan(text: rest),
            ],
          ),
        );
      }
    }
    return Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        color: PungutColors.ink,
        height: 1.35,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: comment.userId == null
              ? null
              : () => openUserProfile(context, comment.userId!),
          child: CircleAvatar(
            radius: avatarRadius,
            backgroundColor: const Color(0xFFA7DEC9),
            backgroundImage: comment.authorAvatarUrl != null
                ? NetworkImage(comment.authorAvatarUrl!)
                : null,
            child: comment.authorAvatarUrl == null
                ? Text(
                    comment.authorInitials,
                    style: TextStyle(
                      color: PungutColors.ink,
                      fontSize: avatarRadius * 0.65,
                      fontWeight: FontWeight.bold,
                    ),
                  )
                : null,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                children: [
                  GestureDetector(
                    onTap: comment.userId == null
                        ? null
                        : () => openUserProfile(context, comment.userId!),
                    child: Text(
                      comment.authorName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: PungutColors.ink,
                      ),
                    ),
                  ),
                  Text(
                    dateLabel,
                    style: const TextStyle(
                      fontSize: 11,
                      color: PungutColors.muted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              _buildContent(),
              const SizedBox(height: 6),
              Row(
                children: [
                  InkWell(
                    onTap: onLike,
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 2,
                        horizontal: 2,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            comment.isLiked
                                ? Icons.thumb_up
                                : Icons.thumb_up_outlined,
                            size: 14,
                            color: comment.isLiked
                                ? PungutColors.green
                                : PungutColors.muted,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${comment.likeCount}',
                            style: TextStyle(
                              fontSize: 12,
                              color: comment.isLiked
                                  ? PungutColors.ink
                                  : PungutColors.muted,
                              fontWeight: comment.isLiked
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  InkWell(
                    onTap: onReply,
                    borderRadius: BorderRadius.circular(12),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 2, horizontal: 4),
                      child: Text(
                        'Balas',
                        style: TextStyle(
                          fontSize: 12,
                          color: PungutColors.green,
                          fontWeight: FontWeight.w600,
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
    );
  }
}

class _ImpactMetric extends StatelessWidget {
  const _ImpactMetric({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(color: Color(0xFFD2E4DA), fontSize: 11),
        ),
      ],
    );
  }
}

class _ActionPillButton extends StatelessWidget {
  const _ActionPillButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: active ? PungutColors.softGreen : Colors.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            height: 38,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: active ? PungutColors.green : PungutColors.line,
              ),
            ),
            child: Icon(
              icon,
              size: 18,
              color: active ? PungutColors.deepGreen : PungutColors.ink,
            ),
          ),
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
