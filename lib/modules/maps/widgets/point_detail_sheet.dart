import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config.dart';
import '../../../core/theme.dart';
import '../models.dart';

class PointDetailSheet extends StatelessWidget {
  const PointDetailSheet({
    super.key,
    required this.point,
    this.onAddLocationNearby,
  });

  final MapPoint point;
  final VoidCallback? onAddLocationNearby;

  Future<void> _openGoogleMaps(BuildContext context) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${point.latitude},${point.longitude}',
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
    final text = '${point.latitude.toStringAsFixed(6)}, ${point.longitude.toStringAsFixed(6)}';
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Koordinat disalin: $text'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final photo = point.photoUrl;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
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

              // Header Badge & Type
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: point.markerColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: point.markerColor.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(point.markerIcon, size: 16, color: point.markerColor),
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

              // Title
              Text(
                point.title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: PungutColors.ink,
                ),
              ),
              const SizedBox(height: 10),

              // Chips: Status, Category, Urgency
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  Chip(
                    avatar: Icon(Icons.info_outline, size: 14, color: point.markerColor),
                    label: Text(point.effectiveStatus),
                    backgroundColor: PungutColors.softGreen,
                    side: BorderSide.none,
                    labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    visualDensity: VisualDensity.compact,
                  ),
                  if (point.category != null)
                    Chip(
                      label: Text('Kategori: ${point.effectiveCategory}'),
                      backgroundColor: PungutColors.background,
                      side: const BorderSide(color: PungutColors.line),
                      labelStyle: const TextStyle(fontSize: 12, color: PungutColors.ink),
                      visualDensity: VisualDensity.compact,
                    ),
                  if (point.urgency != null)
                    Chip(
                      label: Text('Urgensi: ${point.urgencyDisplay ?? point.urgency}'),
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

              // Image preview if available
              if (photo != null && photo.isNotEmpty) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(
                    AppConfig.absoluteUrl(photo),
                    height: 160,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // Description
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

              // Location coordinate card
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: PungutColors.background,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: PungutColors.line),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.location_on_outlined, size: 18, color: PungutColors.muted),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Koordinat: ${point.latitude.toStringAsFixed(6)}, ${point.longitude.toStringAsFixed(6)}',
                        style: const TextStyle(fontSize: 12, color: PungutColors.ink),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.copy, size: 16, color: PungutColors.green),
                      tooltip: 'Salin Koordinat',
                      onPressed: () => _copyCoordinates(context),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Actions
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _openGoogleMaps(context),
                      icon: const Icon(Icons.directions_outlined, size: 18),
                      label: const Text('Buka di Google Maps'),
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
                  if (onAddLocationNearby != null) ...[
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        onAddLocationNearby!();
                      },
                      icon: const Icon(Icons.add_location_alt_outlined, size: 18),
                      label: const Text('Tambah Titik'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: PungutColors.green,
                        side: const BorderSide(color: PungutColors.green),
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
