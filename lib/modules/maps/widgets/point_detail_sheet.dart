import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config.dart';
import '../../../core/session.dart';
import '../../../core/theme.dart';
import '../../accounts/screens/profile_page.dart';
import '../models.dart';

class PointDetailSheet extends StatefulWidget {
  const PointDetailSheet({
    super.key,
    required this.point,
    this.onAddLocationNearby,
  });

  final MapPoint point;
  final VoidCallback? onAddLocationNearby;

  @override
  State<PointDetailSheet> createState() => _PointDetailSheetState();
}

class _PointDetailSheetState extends State<PointDetailSheet> {
  List<EventActivityItem> _activities = [];
  bool _loadingActivities = false;
  String? _activitiesError;

  @override
  void initState() {
    super.initState();
    if (widget.point.type == MapPointType.event) {
      _fetchEventActivities();
    }
  }

  Future<void> _fetchEventActivities() async {
    setState(() {
      _loadingActivities = true;
      _activitiesError = null;
    });

    try {
      final api = context.read<Session>().api;
      final res = await api.get('/maps/events/${widget.point.id}/activities/');
      if (!mounted) return;

      if (res is Map<String, dynamic> && res['activities'] is List) {
        final items = (res['activities'] as List)
            .whereType<Map<String, dynamic>>()
            .map(EventActivityItem.fromJson)
            .toList();
        setState(() {
          _activities = items;
          _loadingActivities = false;
        });
      } else {
        setState(() {
          _loadingActivities = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _activitiesError = 'Gagal memuat riwayat aktivitas relawan.';
          _loadingActivities = false;
        });
      }
    }
  }

  Future<void> _openGoogleMaps(
    BuildContext context, {
    bool directions = false,
  }) async {
    final lat = widget.point.latitude;
    final lng = widget.point.longitude;
    final uri = Uri.parse(
      directions
          ? 'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng'
          : 'https://www.google.com/maps/search/?api=1&query=$lat,$lng',
    );

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tidak dapat membuka Google Maps.')),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal membuka rute Google Maps.')),
        );
      }
    }
  }

  void _copyCoordinates(BuildContext context) {
    final text =
        '${widget.point.latitude.toStringAsFixed(6)}, ${widget.point.longitude.toStringAsFixed(6)}';
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Koordinat disalin: $text'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Widget _buildPointEstimatesBox() {
    final isEvent = widget.point.type == MapPointType.event;
    final isReport = widget.point.type == MapPointType.report;
    if (!isEvent && !isReport) return const SizedBox.shrink();

    final bgColor = isEvent ? const Color(0xFFF2F7F3) : const Color(0xFFFFF8E8);
    final borderColor = isEvent ? PungutColors.line : const Color(0xFFEEE6C9);
    final titleColor = isEvent
        ? PungutColors.deepGreen
        : const Color(0xFF8A621C);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _RewardMedalIcon(size: 17, color: titleColor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  isEvent
                      ? 'Estimasi Reward Gamifikasi'
                      : 'Estimasi Reward Laporan',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: titleColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isEvent ? 'Ikut kegiatan ini' : 'Submit laporan titik kotor',
                style: const TextStyle(fontSize: 12, color: PungutColors.ink),
              ),
              Text(
                isEvent ? '+50 pts' : '+20 pts',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: titleColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isEvent
                    ? 'Submit log aktivitas'
                    : 'Inisiasi aksi event di sini',
                style: const TextStyle(fontSize: 12, color: PungutColors.ink),
              ),
              Text(
                isEvent ? '+30 pts' : '+50 pts',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: titleColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActivitiesSection() {
    if (widget.point.type != MapPointType.event) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 14),
        Row(
          children: [
            const Icon(
              Icons.assignment_outlined,
              size: 17,
              color: PungutColors.deepGreen,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'Aktivitas Relawan Terkini (${_activities.length})',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: PungutColors.ink,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_loadingActivities)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: PungutColors.green,
                ),
              ),
            ),
          )
        else if (_activitiesError != null)
          Text(
            _activitiesError!,
            style: TextStyle(fontSize: 12, color: Colors.red.shade700),
          )
        else if (_activities.isEmpty)
          const Text(
            'Belum ada aktivitas yang dicatat untuk event ini.',
            style: TextStyle(fontSize: 12, color: PungutColors.muted),
          )
        else
          Column(
            children: _activities.map((a) {
              final initial = a.user.isNotEmpty ? a.user[0].toUpperCase() : 'U';
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: PungutColors.background,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: PungutColors.line),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GestureDetector(
                      onTap: a.userId == null
                          ? null
                          : () => openUserProfile(context, a.userId!),
                      child: CircleAvatar(
                        radius: 16,
                        backgroundColor: PungutColors.softGreen,
                        child: Text(
                          initial,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: PungutColors.green,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  a.user,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: PungutColors.ink,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: PungutColors.softGreen,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  a.verificationStatus,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: PungutColors.green,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            a.title,
                            style: const TextStyle(
                              fontSize: 12,
                              color: PungutColors.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${a.date} · ⏱️ ${a.durationMinutes} menit',
                            style: const TextStyle(
                              fontSize: 11,
                              color: PungutColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final point = widget.point;
    final photo = point.photoUrl;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: PungutColors.line,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: point.markerColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: point.markerColor.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          point.markerIcon,
                          size: 16,
                          color: point.markerColor,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          point.type.label,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: point.markerColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              Text(
                point.title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: PungutColors.ink,
                ),
              ),
              const SizedBox(height: 10),

              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  Chip(
                    avatar: Icon(
                      Icons.info_outline,
                      size: 14,
                      color: point.markerColor,
                    ),
                    label: Text(point.effectiveStatus),
                    backgroundColor: PungutColors.softGreen,
                    side: BorderSide.none,
                    labelStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                  if (point.category != null)
                    Chip(
                      label: Text('Kategori: ${point.effectiveCategory}'),
                      backgroundColor: PungutColors.background,
                      side: const BorderSide(color: PungutColors.line),
                      labelStyle: const TextStyle(
                        fontSize: 12,
                        color: PungutColors.ink,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  if (point.urgency != null)
                    Chip(
                      label: Text(
                        'Urgensi: ${point.urgencyDisplay ?? point.urgency}',
                      ),
                      backgroundColor: (point.urgency == 'high')
                          ? Colors.red.shade50
                          : Colors.amber.shade50,
                      side: BorderSide(
                        color: (point.urgency == 'high')
                            ? Colors.red.shade200
                            : Colors.amber.shade200,
                      ),
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: (point.urgency == 'high')
                            ? Colors.red.shade800
                            : Colors.amber.shade900,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  if (point.quota != null)
                    Chip(
                      avatar: const Icon(Icons.people_outline, size: 14),
                      label: Text('Kuota: ${point.quota} relawan'),
                      backgroundColor: PungutColors.background,
                      side: const BorderSide(color: PungutColors.line),
                      labelStyle: const TextStyle(fontSize: 12),
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
              const SizedBox(height: 12),

              if (photo != null && photo.isNotEmpty) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(
                    AppConfig.absoluteUrl(photo),
                    height: 160,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        const SizedBox.shrink(),
                  ),
                ),
                const SizedBox(height: 12),
              ],

              if (point.description.isNotEmpty) ...[
                Text(
                  point.description,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.45,
                    color: Color(0xFF334155),
                  ),
                ),
                const SizedBox(height: 12),
              ],

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: PungutColors.background,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: PungutColors.line),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 18,
                      color: PungutColors.muted,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Koordinat: ${point.latitude.toStringAsFixed(6)}, ${point.longitude.toStringAsFixed(6)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: PungutColors.ink,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.copy,
                        size: 16,
                        color: PungutColors.green,
                      ),
                      tooltip: 'Salin Koordinat',
                      onPressed: () => _copyCoordinates(context),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              _buildPointEstimatesBox(),
              _buildActivitiesSection(),
              const SizedBox(height: 18),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _openGoogleMaps(context),
                      icon: const Icon(Icons.map_outlined, size: 18),
                      label: const Text('Buka Peta'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: PungutColors.green,
                        side: const BorderSide(color: PungutColors.green),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () =>
                          _openGoogleMaps(context, directions: true),
                      icon: const Icon(Icons.directions_outlined, size: 18),
                      label: const Text('Rute Arah'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: PungutColors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (widget.onAddLocationNearby != null) ...[
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: TextButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      widget.onAddLocationNearby!();
                    },
                    icon: const Icon(Icons.add_location_alt_outlined, size: 18),
                    label: const Text('Simpan Titik Lokasi Baru di Dekat Sini'),
                    style: TextButton.styleFrom(
                      foregroundColor: PungutColors.deepGreen,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _RewardMedalIcon extends StatelessWidget {
  const _RewardMedalIcon({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(painter: _RewardMedalPainter(color)),
  );
}

class _RewardMedalPainter extends CustomPainter {
  const _RewardMedalPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final rect = Rect.fromLTWH(0, 0, s, s);
    canvas.saveLayer(rect, Paint());

    final fillPaint = Paint()..color = color;
    final cx = s / 2;
    final cy = s * 0.38;
    final radius = s * 0.36;

    // Pita kiri dan kanan di bagian bawah
    final leftRibbon = Path()
      ..moveTo(cx - radius * 0.68, cy + radius * 0.55)
      ..lineTo(s * 0.12, s * 0.84)
      ..lineTo(s * 0.25, s * 0.84)
      ..lineTo(s * 0.34, s * 0.96)
      ..lineTo(cx - s * 0.04, cy + radius * 0.85)
      ..close();
    canvas.drawPath(leftRibbon, fillPaint);

    final rightRibbon = Path()
      ..moveTo(cx + radius * 0.68, cy + radius * 0.55)
      ..lineTo(s * 0.88, s * 0.84)
      ..lineTo(s * 0.75, s * 0.84)
      ..lineTo(s * 0.66, s * 0.96)
      ..lineTo(cx + s * 0.04, cy + radius * 0.85)
      ..close();
    canvas.drawPath(rightRibbon, fillPaint);

    // Lingkaran medali
    canvas.drawCircle(Offset(cx, cy), radius, fillPaint);

    // Garis bintang berlubang di tengah medali
    final starPath = Path();
    final outerR = radius * 0.58;
    final innerR = radius * 0.26;
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? outerR : innerR;
      final angle = -math.pi / 2 + i * math.pi / 5;
      final px = cx + r * math.cos(angle);
      final py = cy + r * math.sin(angle);
      if (i == 0) {
        starPath.moveTo(px, py);
      } else {
        starPath.lineTo(px, py);
      }
    }
    starPath.close();

    canvas.drawPath(
      starPath,
      Paint()
        ..blendMode = BlendMode.clear
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.075
        ..strokeJoin = StrokeJoin.round,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(_RewardMedalPainter oldDelegate) =>
      oldDelegate.color != color;
}
