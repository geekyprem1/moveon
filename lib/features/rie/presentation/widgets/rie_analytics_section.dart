import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/premium_theme_helper.dart';
import '../../domain/models/healing_score.dart';
import '../../domain/models/rie_snapshot.dart';
import '../providers/rie_providers.dart';

/// Premium RIE analytics section injected at the top of Profile/Analytics screen.
/// Shows: Recovery Stage progress, Healing Score, Momentum, Weekly Delta, Top Insights.
class RIEAnalyticsSection extends ConsumerWidget {
  const RIEAnalyticsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snapshotAsync = ref.watch(rieSnapshotProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return snapshotAsync.when(
      data: (snapshot) {
        if (snapshot == null) return const SizedBox.shrink();
        return _RIEAnalyticsContent(snapshot: snapshot, theme: theme, isDark: isDark);
      },
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }
}

class _RIEAnalyticsContent extends StatelessWidget {
  final RIESnapshot snapshot;
  final ThemeData theme;
  final bool isDark;

  const _RIEAnalyticsContent({
    required this.snapshot,
    required this.theme,
    required this.isDark,
  });

  HealingMomentum _getMomentum() {
    return HealingMomentum.compute(
      weeklyDelta: snapshot.healingScore.weeklyDelta,
      ritualScore: snapshot.healingScore.breakdown.ritualScore,
    );
  }

  @override
  Widget build(BuildContext context) {
    final stage = snapshot.recoveryStage.stage;
    final score = snapshot.healingScore.score;
    final delta = snapshot.healingScore.weeklyDelta;
    final trend = snapshot.healingScore.trend;
    final momentum = _getMomentum();
    final insights = snapshot.insights;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Section Header
        Padding(
          padding: const EdgeInsets.only(bottom: 14, left: 4),
          child: Row(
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
        ),

        // ── Stage Progress Card
        PremiumLayeredCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Current Stage',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withAlpha(140),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text(stage.emoji, style: const TextStyle(fontSize: 20)),
                          const SizedBox(width: 8),
                          Text(
                            stage.displayName,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w900,
                              color: stage.stageColor,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  Text(
                    'Stage ${stage.stageIndex}/6',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withAlpha(120),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // Stage progress bar
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: stage.stageIndex / 6.0,
                  minHeight: 6,
                  backgroundColor: theme.colorScheme.outline.withAlpha(25),
                  valueColor: AlwaysStoppedAnimation<Color>(stage.stageColor),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                snapshot.recoveryStage.explanation,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withAlpha(160),
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // ── Score + Momentum Row
        Row(
          children: [
            Expanded(
              child: PremiumLayeredCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Healing Score',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withAlpha(140),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          '$score',
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                            color: stage.stageColor,
                            letterSpacing: -1.5,
                          ),
                        ),
                        Text(
                          '/100',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface.withAlpha(100),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          delta > 0
                              ? Icons.arrow_upward_rounded
                              : delta < 0
                                  ? Icons.arrow_downward_rounded
                                  : Icons.remove_rounded,
                          size: 12,
                          color: _trendColor(trend, theme),
                        ),
                        const SizedBox(width: 2),
                        Text(
                          delta == 0
                              ? 'Steady'
                              : '${delta > 0 ? '+' : ''}$delta this week',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: _trendColor(trend, theme),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: PremiumLayeredCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Momentum',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withAlpha(140),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      momentum.emoji,
                      style: const TextStyle(fontSize: 28),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      momentum.displayName,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: momentum.color,
                        letterSpacing: -0.3,
                      ),
                    ),
                    Text(
                      momentum.subtitle,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurface.withAlpha(120),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // ── Top Insights
        if (insights.isNotEmpty)
          PremiumLayeredCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'THIS WEEK\'S INSIGHTS',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                    color: theme.colorScheme.onSurface.withAlpha(140),
                  ),
                ),
                const SizedBox(height: 14),
                ...insights.map((insight) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary
                              .withAlpha(isDark ? 30 : 18),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.lightbulb_rounded,
                          size: 12,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          insight.text,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface.withAlpha(190),
                            height: 1.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                )),
              ],
            ),
          ),
        const SizedBox(height: 24),
      ],
    );
  }

  Color _trendColor(HealingTrend trend, ThemeData theme) {
    if (trend == HealingTrend.improving) { return const Color(0xFF4CAF7D); }
    if (trend == HealingTrend.declining) { return theme.colorScheme.error; }
    return theme.colorScheme.onSurface.withAlpha(140);
  }
}
