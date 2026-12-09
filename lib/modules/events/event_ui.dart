import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Event-only accent colors. The shared app theme remains untouched.
class PungutVisual {
  static const evergreen = Color(0xFF344C3D);
  static const forest = Color(0xFF263A2E);
  static const leaf = Color(0xFF526D57);
  static const leafLight = Color(0xFF8EA58C);
  static const moss = Color(0xFF738A6E);
  static const sage = Color(0xFF8EA58C);
  static const mint = Color(0xFFBFCFBB);
  static const ivory = Color(0xFFF3F6F3);
  static const sand = Color(0xFFDCE6D9);
  static const ink = Color(0xFF1C2A21);
  static const muted = Color(0xFF58685D);
  static const line = Color(0xFFDDE6DC);
}

enum PungutScene { cleanup, report, beach, river, park, forest, success }

class PungutIllustration extends StatelessWidget {
  const PungutIllustration({super.key, this.scene = PungutScene.cleanup});

  final PungutScene scene;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _LandscapePainter(scene),
    size: Size.infinite,
    child: const SizedBox.expand(),
  );
}

/// Full-bleed visual for event and report photos, with a category-aware scene
/// when an API record has no uploaded image.
class PungutCoverVisual extends StatelessWidget {
  const PungutCoverVisual({
    super.key,
    required this.category,
    this.imageUrl,
    this.height = 190,
    this.borderRadius = BorderRadius.zero,
  });

  final String category;
  final String? imageUrl;
  final double height;
  final BorderRadius borderRadius;

  PungutScene get _scene => switch (category.toLowerCase()) {
    'beach' || 'pantai' => PungutScene.beach,
    'river' || 'sungai' => PungutScene.river,
    'waterway' || 'sungai / pantai' => PungutScene.river,
    'plastic' => PungutScene.beach,
    'park' || 'taman' || 'taman kota' || 'organic' => PungutScene.park,
    'forest' || 'hutan' => PungutScene.forest,
    'mixed' || 'other' || 'lainnya' || 'hazardous' => PungutScene.report,
    _ => PungutScene.cleanup,
  };

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: borderRadius,
    child: SizedBox(
      height: height,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          PungutIllustration(scene: _scene),
          if (imageUrl != null && imageUrl!.isNotEmpty)
            Image.network(
              imageUrl!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox.expand(),
              loadingBuilder: (context, child, progress) =>
                  progress == null ? child : const SizedBox.expand(),
            ),
        ],
      ),
    ),
  );
}

class PungutHeroCard extends StatelessWidget {
  const PungutHeroCard({
    super.key,
    required this.title,
    required this.subtitle,
    this.eyebrow = 'PUNGUT  ·  AKSI BERSAMA',
    this.icon = Icons.eco_rounded,
    this.scene = PungutScene.cleanup,
    this.actionLabel,
    this.onAction,
    this.compact = false,
  });

  final String title;
  final String subtitle;
  final String eyebrow;
  final IconData icon;
  final PungutScene scene;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool compact;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(28),
    child: Container(
      height: compact ? 176 : 202,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: PungutVisual.evergreen.withValues(alpha: .15),
            blurRadius: 22,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          PungutIllustration(scene: scene),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                stops: [0, .47, .78, 1],
                colors: [
                  Color(0xFFF8F6E8),
                  Color(0xFFF8F6E8),
                  Color(0xDFF8F6E8),
                  Color(0x00F8F6E8),
                ],
              ),
            ),
          ),
          Positioned(
            left: compact ? 17 : 19,
            top: compact ? 14 : 17,
            bottom: compact ? 13 : 15,
            width: compact ? 246 : 249,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    _BrandLeafMark(size: compact ? 18 : 20),
                    const SizedBox(width: 7),
                    Flexible(
                      child: Text(
                        eyebrow.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: PungutVisual.evergreen,
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.05,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: compact ? 6 : 10),
                Text(
                  title,
                  maxLines: compact ? 2 : 3,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: PungutVisual.forest,
                    fontFamily: 'serif',
                    fontSize: compact ? 21 : 25,
                    height: 1.03,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.45,
                  ),
                ),
                SizedBox(height: compact ? 3 : 6),
                Text(
                  subtitle,
                  maxLines: compact ? 2 : 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF4D6852),
                    height: 1.25,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (actionLabel != null && onAction != null) ...[
                  SizedBox(height: compact ? 6 : 9),
                  SizedBox(
                    height: 34,
                    child: FilledButton.icon(
                      onPressed: onAction,
                      icon: const Icon(Icons.arrow_forward_rounded, size: 15),
                      label: Text(actionLabel!),
                      style: FilledButton.styleFrom(
                        backgroundColor: PungutVisual.evergreen,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 13),
                        textStyle: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                        shape: const StadiumBorder(),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Positioned(
            right: -10,
            top: -16,
            child: IgnorePointer(
              child: CustomPaint(
                size: const Size(92, 94),
                painter: _LeafCornerPainter(PungutVisual.leaf, .31),
              ),
            ),
          ),
          Positioned(
            right: 9,
            bottom: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .82),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: PungutVisual.evergreen, size: 13),
                  const SizedBox(width: 4),
                  const Text(
                    'AKSI NYATA',
                    style: TextStyle(
                      color: PungutVisual.evergreen,
                      fontSize: 8,
                      fontWeight: FontWeight.w900,
                      letterSpacing: .7,
                    ),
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

class PungutSegmentedTabs extends StatelessWidget {
  const PungutSegmentedTabs({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: PungutVisual.ivory,
      borderRadius: BorderRadius.circular(19),
      border: Border.all(color: PungutVisual.line),
      boxShadow: [
        BoxShadow(
          color: PungutVisual.evergreen.withValues(alpha: .06),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: Row(
      children: [
        for (var index = 0; index < labels.length; index++)
          Expanded(
            child: Semantics(
              button: true,
              selected: selectedIndex == index,
              child: InkWell(
                borderRadius: BorderRadius.circular(15),
                onTap: () => onSelected(index),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 210),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 3,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    gradient: selectedIndex == index
                        ? const LinearGradient(
                            colors: [PungutVisual.leaf, PungutVisual.evergreen],
                          )
                        : null,
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: selectedIndex == index
                        ? [
                            BoxShadow(
                              color: PungutVisual.evergreen.withValues(
                                alpha: .22,
                              ),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    labels[index],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: selectedIndex == index
                          ? Colors.white
                          : PungutVisual.muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class PungutChoiceChip extends StatelessWidget {
  const PungutChoiceChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? PungutVisual.leaf : PungutVisual.ivory,
    shape: StadiumBorder(
      side: BorderSide(
        color: selected ? PungutVisual.evergreen : PungutVisual.line,
      ),
    ),
    child: InkWell(
      customBorder: const StadiumBorder(),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 15,
                  color: selected ? Colors.white : PungutVisual.moss,
                ),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: TextStyle(
                  color: selected ? Colors.white : PungutVisual.evergreen,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class PungutBadge extends StatelessWidget {
  const PungutBadge(
    this.label, {
    super.key,
    this.icon,
    this.color,
    this.background,
  });

  final String label;
  final IconData? icon;
  final Color? color;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final foreground = color ?? PungutVisual.evergreen;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background ?? PungutVisual.mint,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: foreground.withValues(alpha: .10)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: foreground),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: foreground,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class PungutFormSection extends StatelessWidget {
  const PungutFormSection({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.child,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 13),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(25),
      border: Border.all(color: PungutVisual.line),
      boxShadow: [
        BoxShadow(
          color: PungutVisual.evergreen.withValues(alpha: .065),
          blurRadius: 18,
          offset: const Offset(0, 5),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(25),
      child: Stack(
        children: [
          Positioned(
            right: -4,
            top: -9,
            child: IgnorePointer(
              child: CustomPaint(
                size: const Size(86, 93),
                painter: _LeafCornerPainter(PungutVisual.sage, .22),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 15, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 43,
                      height: 43,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [PungutVisual.mint, Color(0xFFEAF4DA)],
                        ),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: PungutVisual.leaf.withValues(alpha: .14),
                            blurRadius: 9,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Icon(icon, size: 21, color: PungutVisual.leaf),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  color: PungutVisual.forest,
                                  fontFamily: 'serif',
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: PungutVisual.muted,
                              fontSize: 11,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                  ],
                ),
                const SizedBox(height: 16),
                child,
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class PungutFieldLabel extends StatelessWidget {
  const PungutFieldLabel(this.label, {super.key, this.required = false});

  final String label;
  final bool required;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Row(
      children: [
        Text(
          label,
          style: const TextStyle(
            color: PungutVisual.ink,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
        if (required) ...[
          const SizedBox(width: 4),
          const Text('*', style: TextStyle(color: Color(0xFFC35535))),
        ],
      ],
    ),
  );
}

class PungutEmptyState extends StatelessWidget {
  const PungutEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.scene = PungutScene.cleanup,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;
  final PungutScene scene;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(18, 15, 18, 20),
        decoration: BoxDecoration(
          color: PungutVisual.ivory,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: PungutVisual.line),
          boxShadow: [
            BoxShadow(
              color: PungutVisual.evergreen.withValues(alpha: .09),
              blurRadius: 22,
              offset: const Offset(0, 7),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 152,
              child: Stack(
                children: [
                  Positioned.fill(child: PungutIllustration(scene: scene)),
                  Align(
                    alignment: Alignment.center,
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .88),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: Icon(
                        icon,
                        color: PungutVisual.evergreen,
                        size: 27,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 11),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: PungutVisual.forest,
                fontFamily: 'serif',
                fontWeight: FontWeight.w800,
                fontSize: 19,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: PungutVisual.muted,
                height: 1.4,
                fontSize: 12,
              ),
            ),
            if (action != null) ...[const SizedBox(height: 14), action!],
          ],
        ),
      ),
    ),
  );
}

class PungutSuccessPanel extends StatelessWidget {
  const PungutSuccessPanel({
    super.key,
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
    required this.onPressed,
    this.scene = PungutScene.success,
  });

  final String title;
  final String subtitle;
  final String buttonLabel;
  final VoidCallback onPressed;
  final PungutScene scene;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF7FAED), Colors.white, PungutVisual.ivory],
          ),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: PungutVisual.line),
          boxShadow: [
            BoxShadow(
              color: PungutVisual.evergreen.withValues(alpha: .1),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(height: 214, child: PungutIllustration(scene: scene)),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              decoration: const BoxDecoration(
                color: PungutVisual.mint,
                borderRadius: BorderRadius.all(Radius.circular(20)),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.check_circle_rounded,
                    color: PungutVisual.evergreen,
                    size: 15,
                  ),
                  SizedBox(width: 5),
                  Text(
                    'BERHASIL',
                    style: TextStyle(
                      color: PungutVisual.evergreen,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: .8,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: PungutVisual.forest,
                fontFamily: 'serif',
                fontSize: 24,
                height: 1.08,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: PungutVisual.muted,
                fontSize: 13,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 17),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton.icon(
                onPressed: onPressed,
                icon: const Icon(Icons.arrow_forward_rounded),
                label: Text(buttonLabel),
                style: FilledButton.styleFrom(
                  backgroundColor: PungutVisual.evergreen,
                  foregroundColor: Colors.white,
                  shape: const StadiumBorder(),
                  textStyle: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _BrandLeafMark extends StatelessWidget {
  const _BrandLeafMark({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(painter: _LeafMarkPainter()),
  );
}

class _LeafCornerPainter extends CustomPainter {
  const _LeafCornerPainter(this.color, this.opacity);

  final Color color;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final stem = Paint()
      ..color = color.withValues(alpha: opacity * .8)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final origin = Offset(size.width * .9, size.height * .12);
    canvas.drawLine(origin, Offset(size.width * .1, size.height * .93), stem);
    for (var index = 0; index < 5; index++) {
      final t = .18 + index * .15;
      final base = Offset(
        origin.dx * (1 - t) + size.width * .1 * t,
        origin.dy * (1 - t) + size.height * .93 * t,
      );
      final direction = index.isEven ? 1.0 : -1.0;
      final path = Path()
        ..moveTo(base.dx, base.dy)
        ..quadraticBezierTo(
          base.dx + 26 * direction,
          base.dy - 27,
          base.dx + 32 * direction,
          base.dy - 4,
        )
        ..quadraticBezierTo(
          base.dx + 22 * direction,
          base.dy + 3,
          base.dx,
          base.dy,
        );
      final leafPaint = Paint()
        ..color = color.withValues(alpha: opacity * (.55 + .07 * index))
        ..style = PaintingStyle.fill;
      canvas.drawPath(path, leafPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _LeafCornerPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.opacity != opacity;
}

class _LeafMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final leaf = Path()
      ..moveTo(size.width * .12, size.height * .73)
      ..cubicTo(
        size.width * .10,
        size.height * .29,
        size.width * .48,
        size.height * .10,
        size.width * .93,
        size.height * .08,
      )
      ..cubicTo(
        size.width * .87,
        size.height * .54,
        size.width * .59,
        size.height * .91,
        size.width * .12,
        size.height * .73,
      )
      ..close();
    canvas.drawPath(
      leaf,
      Paint()
        ..shader = const LinearGradient(
          colors: [PungutVisual.leafLight, PungutVisual.evergreen],
        ).createShader(Offset.zero & size),
    );
    canvas.drawLine(
      Offset(size.width * .18, size.height * .80),
      Offset(size.width * .76, size.height * .22),
      Paint()
        ..color = Colors.white.withValues(alpha: .8)
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _LandscapePainter extends CustomPainter {
  const _LandscapePainter(this.scene);

  final PungutScene scene;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas.save();
    canvas.scale(size.width / 400, size.height / 240);

    final isBeach = scene == PungutScene.beach || scene == PungutScene.report;
    final sky = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFD5EDDF), Color(0xFFF8F3D8)],
      ).createShader(const Rect.fromLTWH(0, 0, 400, 240));
    canvas.drawRect(const Rect.fromLTWH(0, 0, 400, 240), sky);

    canvas.drawCircle(
      const Offset(333, 40),
      22,
      Paint()..color = const Color(0xFFFFD778).withValues(alpha: .92),
    );
    _drawCloud(canvas, const Offset(250, 42), .68);
    _drawCloud(canvas, const Offset(88, 51), .5);

    final farHill = Path()
      ..moveTo(0, 133)
      ..cubicTo(62, 83, 104, 103, 151, 132)
      ..cubicTo(202, 91, 270, 94, 326, 127)
      ..cubicTo(359, 105, 383, 111, 400, 122)
      ..lineTo(400, 190)
      ..lineTo(0, 190)
      ..close();
    canvas.drawPath(farHill, Paint()..color = const Color(0xFF9EC99B));

    final nearHill = Path()
      ..moveTo(0, 159)
      ..cubicTo(55, 135, 95, 143, 140, 164)
      ..cubicTo(196, 132, 260, 146, 300, 169)
      ..cubicTo(340, 142, 371, 147, 400, 158)
      ..lineTo(400, 240)
      ..lineTo(0, 240)
      ..close();
    canvas.drawPath(nearHill, Paint()..color = const Color(0xFF68A96B));

    if (isBeach) {
      final water = Path()
        ..moveTo(0, 158)
        ..cubicTo(80, 143, 136, 163, 206, 157)
        ..cubicTo(276, 150, 344, 163, 400, 151)
        ..lineTo(400, 186)
        ..cubicTo(332, 197, 282, 182, 209, 192)
        ..cubicTo(126, 204, 59, 184, 0, 196)
        ..close();
      canvas.drawPath(water, Paint()..color = const Color(0xFF61B8B0));
      for (var index = 0; index < 4; index++) {
        final y = 164.0 + index * 7;
        canvas.drawLine(
          Offset(20 + index * 19.0, y),
          Offset(118 + index * 15.0, y - 2),
          Paint()
            ..color = Colors.white.withValues(alpha: .34)
            ..strokeWidth = 1.8
            ..strokeCap = StrokeCap.round,
        );
      }
      final sand = Path()
        ..moveTo(0, 190)
        ..cubicTo(86, 180, 133, 202, 211, 193)
        ..cubicTo(284, 184, 336, 197, 400, 183)
        ..lineTo(400, 240)
        ..lineTo(0, 240)
        ..close();
      canvas.drawPath(sand, Paint()..color = const Color(0xFFE8D599));
    }

    _drawTree(canvas, 357, 179, .82, dark: scene == PungutScene.forest);
    _drawTree(canvas, 28, 183, .51, dark: scene == PungutScene.forest);
    _drawBush(canvas, 116, 187, .82);
    _drawBush(canvas, 293, 186, .72);

    _drawPerson(canvas, const Offset(238, 181), 1.0, const Color(0xFF176B3B));
    _drawPerson(
      canvas,
      const Offset(303, 184),
      .83,
      const Color(0xFF2F874A),
      reaching: true,
    );
    _drawPerson(canvas, const Offset(183, 185), .72, const Color(0xFF77A843));
    _drawTrashBag(canvas, const Offset(326, 198), .8);
    _drawTrashBag(canvas, const Offset(210, 205), .55);

    if (scene == PungutScene.success) _drawSuccessMark(canvas);
    _drawForegroundLeaves(canvas, size);
    canvas.restore();
  }

  void _drawCloud(Canvas canvas, Offset center, double scale) {
    final paint = Paint()..color = Colors.white.withValues(alpha: .62);
    canvas.drawOval(
      Rect.fromCenter(center: center, width: 52 * scale, height: 18 * scale),
      paint,
    );
    canvas.drawCircle(
      center.translate(-12 * scale, -3 * scale),
      8 * scale,
      paint,
    );
    canvas.drawCircle(
      center.translate(2 * scale, -6 * scale),
      11 * scale,
      paint,
    );
    canvas.drawCircle(
      center.translate(15 * scale, -1 * scale),
      7 * scale,
      paint,
    );
  }

  void _drawTree(
    Canvas canvas,
    double x,
    double ground,
    double scale, {
    bool dark = false,
  }) {
    final trunk = Paint()
      ..color = const Color(0xFF805638)
      ..strokeWidth = 9 * scale
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(x, ground),
      Offset(x + 1 * scale, ground - 62 * scale),
      trunk,
    );
    canvas.drawLine(
      Offset(x, ground - 37 * scale),
      Offset(x - 22 * scale, ground - 56 * scale),
      trunk..strokeWidth = 5 * scale,
    );
    canvas.drawLine(
      Offset(x + 1 * scale, ground - 45 * scale),
      Offset(x + 21 * scale, ground - 67 * scale),
      trunk..strokeWidth = 5 * scale,
    );
    final greens = dark
        ? const [Color(0xFF1D633A), Color(0xFF2C8047), Color(0xFF4B9B55)]
        : const [Color(0xFF3D8B48), Color(0xFF64A64F), Color(0xFF83B95C)];
    final centers = [
      Offset(x - 18 * scale, ground - 64 * scale),
      Offset(x + 3 * scale, ground - 78 * scale),
      Offset(x + 22 * scale, ground - 61 * scale),
      Offset(x - 4 * scale, ground - 53 * scale),
    ];
    for (var index = 0; index < centers.length; index++) {
      canvas.drawCircle(
        centers[index],
        (20 + (index % 2) * 3) * scale,
        Paint()..color = greens[index % greens.length],
      );
    }
    for (var index = 0; index < 8; index++) {
      final angle = index * math.pi / 4;
      final center = Offset(
        x + math.cos(angle) * 25 * scale,
        ground - 68 * scale + math.sin(angle) * 16 * scale,
      );
      _drawLeaf(
        canvas,
        center,
        9 * scale,
        greens[(index + 1) % greens.length],
        angle,
      );
    }
  }

  void _drawBush(Canvas canvas, double x, double y, double scale) {
    final paint = Paint()..color = const Color(0xFF388748);
    canvas.drawCircle(Offset(x - 12 * scale, y), 13 * scale, paint);
    canvas.drawCircle(
      Offset(x, y - 8 * scale),
      17 * scale,
      paint..color = const Color(0xFF58A354),
    );
    canvas.drawCircle(
      Offset(x + 15 * scale, y),
      12 * scale,
      paint..color = const Color(0xFF78B760),
    );
  }

  void _drawPerson(
    Canvas canvas,
    Offset foot,
    double scale,
    Color shirt, {
    bool reaching = false,
  }) {
    canvas.save();
    canvas.translate(foot.dx, foot.dy);
    canvas.scale(scale);
    final skin = Paint()..color = const Color(0xFFC9875D);
    final pants = Paint()
      ..color = const Color(0xFF31533B)
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final body = Paint()..color = shirt;
    final limb = Paint()
      ..color = const Color(0xFFC9875D)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(const Offset(0, -59), 8, skin);
    final torso = Path()
      ..moveTo(-7, -49)
      ..quadraticBezierTo(2, -54, 10, -45)
      ..lineTo(13, -24)
      ..quadraticBezierTo(1, -18, -11, -26)
      ..close();
    canvas.drawPath(torso, body);
    canvas.drawLine(const Offset(-5, -25), const Offset(-10, -3), pants);
    canvas.drawLine(const Offset(7, -24), const Offset(12, -3), pants);
    canvas.drawLine(
      const Offset(-10, -3),
      const Offset(-16, -1),
      pants..strokeWidth = 4,
    );
    canvas.drawLine(const Offset(12, -3), const Offset(18, -1), pants);
    if (reaching) {
      canvas.drawLine(const Offset(7, -42), const Offset(22, -31), limb);
      canvas.drawLine(
        const Offset(22, -31),
        const Offset(34, -17),
        limb..strokeWidth = 4,
      );
      canvas.drawLine(const Offset(-6, -42), const Offset(-15, -31), limb);
    } else {
      canvas.drawLine(const Offset(-6, -43), const Offset(-18, -29), limb);
      canvas.drawLine(const Offset(7, -43), const Offset(17, -30), limb);
    }
    canvas.drawCircle(
      reaching ? const Offset(34, -17) : const Offset(-18, -29),
      3.2,
      Paint()..color = const Color(0xFFF6F2D9),
    );
    canvas.restore();
  }

  void _drawTrashBag(Canvas canvas, Offset base, double scale) {
    final path = Path()
      ..moveTo(base.dx - 9 * scale, base.dy - 18 * scale)
      ..quadraticBezierTo(
        base.dx,
        base.dy - 23 * scale,
        base.dx + 9 * scale,
        base.dy - 17 * scale,
      )
      ..lineTo(base.dx + 13 * scale, base.dy - 3 * scale)
      ..quadraticBezierTo(
        base.dx,
        base.dy + 4 * scale,
        base.dx - 12 * scale,
        base.dy - 2 * scale,
      )
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xFF214734));
    canvas.drawLine(
      Offset(base.dx - 5 * scale, base.dy - 15 * scale),
      Offset(base.dx + 6 * scale, base.dy - 14 * scale),
      Paint()
        ..color = const Color(0xFF8FB995)
        ..strokeWidth = 1.5 * scale,
    );
  }

  void _drawLeaf(
    Canvas canvas,
    Offset center,
    double size,
    Color color,
    double rotation,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);
    final path = Path()
      ..moveTo(-size, 0)
      ..quadraticBezierTo(0, -size * 1.4, size, 0)
      ..quadraticBezierTo(0, size * 1.4, -size, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
    canvas.drawLine(
      Offset(-size * .72, 0),
      Offset(size * .72, 0),
      Paint()
        ..color = Colors.white.withValues(alpha: .42)
        ..strokeWidth = 1,
    );
    canvas.restore();
  }

  void _drawForegroundLeaves(Canvas canvas, Size size) {
    final leaves = [
      (Offset(7, 224), 18.0, const Color(0xFF2D7741), -.65),
      (Offset(33, 229), 13.0, const Color(0xFF63A550), -.28),
      (Offset(392, 228), 21.0, const Color(0xFF397F43), 2.65),
      (Offset(372, 230), 14.0, const Color(0xFF83B95C), 2.95),
    ];
    for (final leaf in leaves) {
      _drawLeaf(canvas, leaf.$1, leaf.$2, leaf.$3, leaf.$4);
    }
  }

  void _drawSuccessMark(Canvas canvas) {
    final center = const Offset(318, 63);
    canvas.drawCircle(
      center,
      24,
      Paint()..color = Colors.white.withValues(alpha: .87),
    );
    canvas.drawCircle(center, 19, Paint()..color = PungutVisual.leaf);
    final check = Path()
      ..moveTo(center.dx - 8, center.dy + 1)
      ..lineTo(center.dx - 2, center.dy + 7)
      ..lineTo(center.dx + 9, center.dy - 7);
    canvas.drawPath(
      check,
      Paint()
        ..color = Colors.white
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _LandscapePainter oldDelegate) =>
      oldDelegate.scene != scene;
}
