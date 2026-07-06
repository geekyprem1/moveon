import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/premium_theme_helper.dart';
import '../../domain/models/healing_score.dart';
import '../../domain/models/rie_insight.dart';
import '../../domain/models/rie_snapshot.dart';
import '../providers/rie_providers.dart';

/// Premium RIE Intelligence Card for the Dashboard.
/// Shows Recovery Stage + Healing Score + Top Insight.
class RIEDashboardCard extends ConsumerWidget {
  const RIEDashboardCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final snapshotAsync = ref.watch(rieSnapshotProvider);

    return snapshotAsync.when(
      data: (snapshot) {
        if (snapshot == null) return const _RIELoadingCard();
        return _RIEDataCard(snapshot: snapshot, theme: theme, isDark: isDark);
      },
      loading: () => const _RIELoadingCard(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }
}

// ── Data Card ──────────────────────────────────────────────────────────────────

class _RIEDataCard extends StatelessWidget {
  final RIESnapshot snapshot;
  final ThemeData theme;
  final bool isDark;

  const _RIEDataCard({
    required this.snapshot,
    required this.theme,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final stage = snapshot.recoveryStage.stage;
    final score = snapshot.healingScore.score;
    final delta = snapshot.healingScore.weeklyDelta;
    final trend = snapshot.healingScore.trend;
    final topInsight = snapshot.insights.isNotEmpty ? snapshot.insights.first : null;

    return PremiumLayeredCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row: "RECOVERY INTELLIGENCE" label
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.auto_graph_rounded,
                    size: 14,
                    color: theme.colorScheme.primary.withAlpha(180),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'RECOVERY INTELLIGENCE',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.4,
                      color: theme.colorScheme.primary.withAlpha(180),
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: stage.stageColor.withAlpha(isDark ? 40 : 25),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: stage.stageColor.withAlpha(isDark ? 80 : 60),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(stage.emoji, style: const TextStyle(fontSize: 11)),
                    const SizedBox(width: 4),
                    Text(
                      stage.displayName.toUpperCase(),
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: stage.stageColor,
                        letterSpacing: 1.0,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Healing Score + Delta Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // Score
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Healing Score',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withAlpha(140),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '$score',
                        style: theme.textTheme.headlineLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                          color: theme.colorScheme.onSurface,
                          height: 1.0,
                          letterSpacing: -2,
                        ),
                      ),
                      Text(
                        '/100',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withAlpha(120),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(width: 16),

              // Divider
              Container(
                width: 1,
                height: 40,
                color: theme.colorScheme.outline.withAlpha(30),
              ),
              const SizedBox(width: 16),

              // Weekly Delta + Trend
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'This Week',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withAlpha(140),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Icon(
                        trend == HealingTrend.improving
                            ? Icons.arrow_upward_rounded
                            : trend == HealingTrend.declining
                                ? Icons.arrow_downward_rounded
                                : Icons.remove_rounded,
                        size: 16,
                        color: _trendColor(trend, theme),
                      ),
                      const SizedBox(width: 2),
                      Text(
                        delta == 0
                            ? 'Steady'
                            : '${delta > 0 ? '+' : ''}$delta pts',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: _trendColor(trend, theme),
                          letterSpacing: -0.3,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const Spacer(),

              // Score progress ring (mini)
              _MiniScoreRing(score: score, color: stage.stageColor),
            ],
          ),
          const SizedBox(height: 16),

          // Divider
          Divider(color: theme.colorScheme.outline.withAlpha(25), height: 1),
          const SizedBox(height: 14),

          // Top Insight
          if (topInsight != null) _InsightChip(insight: topInsight, theme: theme, isDark: isDark),
        ],
      ),
    );
  }

  Color _trendColor(HealingTrend trend, ThemeData theme) {
    if (trend == HealingTrend.improving) { return const Color(0xFF4CAF7D); }
    if (trend == HealingTrend.declining) { return theme.colorScheme.error; }
    return theme.colorScheme.onSurface.withAlpha(160);
  }
}

// ── Mini Score Ring ───────────────────────────────────────────────────────────

class _MiniScoreRing extends StatelessWidget {
  final int score;
  final Color color;
  const _MiniScoreRing({required this.score, required this.color});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 56,
      height: 56,
      child: CustomPaint(
        painter: _MiniRingPainter(progress: score / 100, color: color),
        child: Center(
          child: Text(
            '$score',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniRingPainter extends CustomPainter {
  final double progress;
  final Color color;
  _MiniRingPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 5.0;
    const startAngle = -1.5708; // -90 degrees

    final trackPaint = Paint()
      ..color = color.withAlpha(30)
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final progressPaint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final rect = Rect.fromLTWH(
      strokeWidth / 2,
      strokeWidth / 2,
      size.width - strokeWidth,
      size.height - strokeWidth,
    );

    canvas.drawArc(rect, startAngle, 6.2832, false, trackPaint);
    canvas.drawArc(rect, startAngle, 6.2832 * progress, false, progressPaint);
  }

  @override
  bool shouldRepaint(_MiniRingPainter old) =>
      old.progress != progress || old.color != color;
}

// ── Insight Chip ──────────────────────────────────────────────────────────────

class _InsightChip extends StatelessWidget {
  final RIEInsight insight;
  final ThemeData theme;
  final bool isDark;

  const _InsightChip({required this.insight, required this.theme, required this.isDark});

  IconData _iconData() {
    switch (insight.iconName) {
      case 'trending_up': return Icons.trending_up_rounded;
      case 'star': return Icons.star_rounded;
      case 'psychology': return Icons.psychology_rounded;
      case 'favorite': return Icons.favorite_rounded;
      case 'horizontal_rule': return Icons.horizontal_rule_rounded;
      case 'rocket_launch': return Icons.rocket_launch_rounded;
      case 'book': return Icons.book_rounded;
      case 'edit_note': return Icons.edit_note_rounded;
      case 'emoji_events': return Icons.emoji_events_rounded;
      case 'local_fire_department': return Icons.local_fire_department_rounded;
      case 'spa': return Icons.spa_rounded;
      default: return Icons.lightbulb_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withAlpha(isDark ? 30 : 18),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            _iconData(),
            size: 14,
            color: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            insight.text,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withAlpha(190),
              fontWeight: FontWeight.w500,
              height: 1.45,
            ),
          ),
        ),
      ],
    );
  }
}

// ── Loading Skeleton ──────────────────────────────────────────────────────────

class _RIELoadingCard extends StatelessWidget {
  const _RIELoadingCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PremiumLayeredCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: theme.colorScheme.outline.withAlpha(30),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 160,
                height: 10,
                decoration: BoxDecoration(
                  color: theme.colorScheme.outline.withAlpha(30),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            width: 80,
            height: 42,
            decoration: BoxDecoration(
              color: theme.colorScheme.outline.withAlpha(20),
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ],
      ),
    );
  }
}
