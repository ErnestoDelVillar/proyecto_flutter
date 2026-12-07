import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../domain/entities/pokemon_detail.dart';

class DetailStatsSection extends StatefulWidget {
  const DetailStatsSection({
    super.key,
    required this.stats,
    required this.total,
    required this.accentColor,
  });

  final List<PokemonStat> stats;
  final int total;
  final Color accentColor;

  @override
  State<DetailStatsSection> createState() => _DetailStatsSectionState();
}

class _DetailStatsSectionState extends State<DetailStatsSection> {
  bool _radarMode = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Estadísticas Base',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(
                      value: false,
                      icon: Icon(Icons.bar_chart, size: 18),
                      label: Text('Barras'),
                    ),
                    ButtonSegment(
                      value: true,
                      icon: Icon(Icons.radar, size: 18),
                      label: Text('Radar'),
                    ),
                  ],
                  selected: {_radarMode},
                  onSelectionChanged: (set) =>
                      setState(() => _radarMode = set.first),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (widget.stats.isEmpty)
              const Text('Sincronizando estadísticas...')
            else if (_radarMode)
              SizedBox(
                height: 240,
                width: double.infinity,
                child: CustomPaint(
                  painter: _StatsRadarPainter(
                    stats: widget.stats,
                    accentColor: widget.accentColor,
                    labelColor: theme.colorScheme.onSurface,
                  ),
                ),
              )
            else
              Column(
                children: widget.stats.map((stat) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Semantics(
                      label:
                          '${stat.label}: ${stat.baseStat} (${stat.percentageInt} por ciento)',
                      child: Row(
                        children: [
                          SizedBox(
                            width: 44,
                            child: Text(
                              stat.label,
                              style: theme.textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 84,
                            child: Text(
                              '${stat.baseStat} (${stat.percentageInt}%)',
                              textAlign: TextAlign.end,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: stat.percentage,
                                minHeight: 10,
                                backgroundColor:
                                    theme.colorScheme.surfaceContainerHighest,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  widget.accentColor,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total Base',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Chip(
                  label: Text(
                    '${widget.total}',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatsRadarPainter extends CustomPainter {
  _StatsRadarPainter({
    required this.stats,
    required this.accentColor,
    required this.labelColor,
  });

  final List<PokemonStat> stats;
  final Color accentColor;
  final Color labelColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (stats.length < 3) return;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) * 0.33;
    final count = stats.length;
    final step = (2 * math.pi) / count;

    final gridPaint = Paint()
      ..color = labelColor.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    for (var ring = 1; ring <= 4; ring++) {
      final r = radius * (ring / 4);
      final path = Path();
      for (var i = 0; i < count; i++) {
        final angle = -math.pi / 2 + i * step;
        final pt = Offset(
          center.dx + r * math.cos(angle),
          center.dy + r * math.sin(angle),
        );
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      path.close();
      canvas.drawPath(path, gridPaint);
    }

    final dataPath = Path();
    for (var i = 0; i < count; i++) {
      final angle = -math.pi / 2 + i * step;
      final valueRadius = radius * stats[i].percentage.clamp(0.08, 1.0);
      final pt = Offset(
        center.dx + valueRadius * math.cos(angle),
        center.dy + valueRadius * math.sin(angle),
      );
      if (i == 0) {
        dataPath.moveTo(pt.dx, pt.dy);
      } else {
        dataPath.lineTo(pt.dx, pt.dy);
      }

      final labelPt = Offset(
        center.dx + (radius + 24) * math.cos(angle),
        center.dy + (radius + 24) * math.sin(angle),
      );
      final tp = TextPainter(
        text: TextSpan(
          text: '${stats[i].label}\n${stats[i].baseStat} (${stats[i].percentageInt}%)',
          style: TextStyle(
            color: labelColor,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(labelPt.dx - tp.width / 2, labelPt.dy - tp.height / 2));
    }
    dataPath.close();

    canvas.drawPath(
      dataPath,
      Paint()
        ..color = accentColor.withValues(alpha: 0.28)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      dataPath,
      Paint()
        ..color = accentColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant _StatsRadarPainter oldDelegate) =>
      oldDelegate.stats != stats || oldDelegate.accentColor != accentColor;
}