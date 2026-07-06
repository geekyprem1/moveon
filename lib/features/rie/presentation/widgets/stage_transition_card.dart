import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../theme/premium_theme_helper.dart';
import '../../../../utils/haptic_service.dart';
import '../../domain/models/recovery_stage.dart';

/// Full-screen premium milestone overlay shown when the user advances
/// to a new recovery stage. Triggered by ref.listen on rieSnapshotProvider.
class StageTransitionCard extends ConsumerStatefulWidget {
  final RecoveryStage fromStage;
  final RecoveryStage toStage;
  final VoidCallback onDismiss;

  const StageTransitionCard({
    super.key,
    required this.fromStage,
    required this.toStage,
    required this.onDismiss,
  });

  @override
  ConsumerState<StageTransitionCard> createState() => _StageTransitionCardState();
}

class _StageTransitionCardState extends ConsumerState<StageTransitionCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeIn;
  late final Animation<double> _scaleIn;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fadeIn = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
    _scaleIn = Tween<double>(begin: 0.88, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );
    _controller.forward();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(hapticServiceProvider).success();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final toColor = widget.toStage.stageColor;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.center,
            radius: 1.2,
            colors: [
              toColor.withAlpha(isDark ? 40 : 25),
              theme.colorScheme.surface,
            ],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(32.0),
            child: FadeTransition(
              opacity: _fadeIn,
              child: ScaleTransition(
                scale: _scaleIn,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Glow orb
                    Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: toColor.withAlpha(isDark ? 40 : 25),
                        boxShadow: [
                          BoxShadow(
                            color: toColor.withAlpha(80),
                            blurRadius: 40,
                            spreadRadius: 8,
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          widget.toStage.emoji,
                          style: const TextStyle(fontSize: 44),
                        ),
                      ),
                    ),
                    const SizedBox(height: 36),

                    // Title
                    Text(
                      'A New Chapter Begins',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: theme.colorScheme.onSurface,
                        letterSpacing: -0.8,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),

                    // Stage transition chips
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _StageChip(stage: widget.fromStage, dim: true),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Icon(
                            Icons.arrow_forward_rounded,
                            color: theme.colorScheme.onSurface.withAlpha(120),
                            size: 18,
                          ),
                        ),
                        _StageChip(stage: widget.toStage, dim: false),
                      ],
                    ),
                    const SizedBox(height: 28),

                    // Message card
                    PremiumLayeredCard(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        _getTransitionMessage(widget.fromStage, widget.toStage),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurface.withAlpha(200),
                          height: 1.6,
                          fontWeight: FontWeight.w500,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 40),

                    // CTA
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: widget.onDismiss,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: toColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          elevation: 0,
                        ),
                        child: const Text(
                          'Continue My Journey',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _getTransitionMessage(RecoveryStage from, RecoveryStage to) {
    if (to == RecoveryStage.withdrawal) {
      return 'The numbness is giving way to feeling. Though painful, this is your heart beginning to process. You are no longer in shock — you are healing.';
    }
    if (to == RecoveryStage.rumination) {
      return 'Your mind is now searching for meaning. This reflection, though heavy, is how your heart begins to understand and release. You are processing deeply.';
    }
    if (to == RecoveryStage.acceptance) {
      return 'Something has shifted within you. The pain is still there, but it no longer overwhelms you. You are beginning to see a path forward. This is acceptance.';
    }
    if (to == RecoveryStage.rebuilding) {
      return 'You are actively creating your new life. Every ritual, every journal entry, every day of no contact has brought you here. You are not just surviving — you are building.';
    }
    if (to == RecoveryStage.freedom) {
      return 'You have arrived. The relationship no longer defines you. You reclaimed yourself. This is what emotional freedom feels like — and you earned every bit of it.';
    }
    return 'Your healing journey is evolving. Each stage brings you closer to the person you are becoming. Keep going.';
  }
}

class _StageChip extends StatelessWidget {
  final RecoveryStage stage;
  final bool dim;
  const _StageChip({required this.stage, required this.dim});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: stage.stageColor.withAlpha(dim ? 20 : 35),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: stage.stageColor.withAlpha(dim ? 50 : 100),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(stage.emoji, style: const TextStyle(fontSize: 14)),
          const SizedBox(width: 5),
          Text(
            stage.displayName,
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: dim
                  ? theme.colorScheme.onSurface.withAlpha(120)
                  : stage.stageColor,
            ),
          ),
        ],
      ),
    );
  }
}
