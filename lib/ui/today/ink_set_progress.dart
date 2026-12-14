import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// One ink sword per set: a fan up to six, an open radial wreath above six.
/// Geometry depends only on the target, so logging a set never moves a tally.
class InkSetProgress extends StatefulWidget {
  const InkSetProgress({
    super.key,
    required this.targetSets,
    required this.completedSets,
    this.enabled = true,
  });

  final int targetSets;
  final int completedSets;
  final bool enabled;

  static const double iconSize = 40;

  static const assetPath = 'assets/ink/workout-straight-sword-v2.png';

  @override
  State<InkSetProgress> createState() => _InkSetProgressState();
}

class _InkSetProgressState extends State<InkSetProgress> {
  ImageStream? _stream;
  ImageInfo? _image;
  late final ImageStreamListener _listener = ImageStreamListener((info, _) {
    if (!mounted) {
      info.dispose();
      return;
    }
    setState(() {
      _image?.dispose();
      _image = info;
    });
  });

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final stream = const AssetImage(
      InkSetProgress.assetPath,
    ).resolve(createLocalImageConfiguration(context));
    if (_stream?.key == stream.key) return;
    _stream?.removeListener(_listener);
    _stream = stream..addListener(_listener);
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox.square(
      dimension: InkSetProgress.iconSize,
      child: CustomPaint(
        painter: _InkSetPainter(
          image: _image?.image,
          total: widget.targetSets,
          completed: widget.completedSets,
          empty: scheme.onSurfaceVariant.withValues(
            alpha: widget.enabled ? .32 : .16,
          ),
          ink: widget.enabled
              ? AppColors.success
              : scheme.onSurface.withValues(alpha: .38),
        ),
      ),
    );
  }
}

class _InkSetPainter extends CustomPainter {
  const _InkSetPainter({
    required this.image,
    required this.total,
    required this.completed,
    required this.empty,
    required this.ink,
  });

  final ui.Image? image;
  final int total;
  final int completed;
  final Color empty;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final brush = image;
    if (brush == null) return;
    final count = math.max(1, total);
    final filled = total > 0 ? completed.clamp(0, total) : 0;
    final ring = count >= 7;
    final span = ring
        ? 2 * math.pi
        : const [0, 0, 30, 50, 90, 120, 160][count] * math.pi / 180;
    final step = ring
        ? 2 * math.pi / count
        : count == 1
        ? 0.0
        : span / (count - 1);
    final outer = ring
        ? 13.6
        : count == 1
        ? 22.0
        : math.min(22.0, 13.5 / math.sin(span / 2));
    final origin = ring ? const Offset(15, 15) : Offset(15, (30 + outer) / 2);
    // Bring flat pommels close to the centre so the crossguards read as
    // one compact inner formation rather than disconnected radial ticks.
    final inner = ring ? .65 : 1.5;
    // Tight alpha bounds of the generated asset. Width always follows height:
    // never stretch the blade or enlarge the guard independently.
    const source = Rect.fromLTWH(524, 55, 208, 1144);
    const aspect = 208 / 1144;
    canvas.save();
    canvas.scale(size.width / 30, size.height / 30);
    for (var i = 0; i < count; i++) {
      final angle = ring ? step * i : -span / 2 + step * i;
      canvas.save();
      canvas.translate(origin.dx, origin.dy);
      canvas.rotate(angle);
      // Keep tips at the outer radius. Do not shorten radial swords to make
      // space between guards: neighbouring guards may meet in a sword array.
      final reach = outer - inner;
      final length = outer;
      final width = reach * aspect;
      // Use the generated PNG's alpha, including its sword silhouette and
      // dry-brush edges. Crop transparent margins at draw time, not the asset.
      canvas.drawImageRect(
        brush,
        source,
        Rect.fromLTWH(-width / 2, -length, width, reach),
        Paint()
          ..filterQuality = FilterQuality.medium
          ..colorFilter = ColorFilter.mode(
            i < filled ? ink : empty,
            BlendMode.srcIn,
          ),
      );
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _InkSetPainter oldDelegate) =>
      image != oldDelegate.image ||
      total != oldDelegate.total ||
      completed != oldDelegate.completed ||
      empty != oldDelegate.empty ||
      ink != oldDelegate.ink;
}
