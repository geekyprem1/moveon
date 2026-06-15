import 'package:flutter/material.dart';

/// A performance-friendly, soothing background gradient inspired by Calm and Apple Journal.
/// It blends ambient radial-like glows and soft linear twilight colors.
class PremiumBackground extends StatelessWidget {
  final Widget child;
  final bool showRadialGlow;

  const PremiumBackground({
    super.key,
    required this.child,
    this.showRadialGlow = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final baseGradientColors = isDark
        ? const [
            Color(0xFF0C0A0E), // Ultra deep purple-black
            Color(0xFF131016), // Soothing midnight charcoal
            Color(0xFF09080A), // Obsidian bottom anchor
          ]
        : const [
            Color(0xFFFDFBF7), // Warm Alabaster White
            Color(0xFFFAF0F3), // Delicate rose mist
            Color(0xFFF4EDF0), // Soft lavender tint
          ];

    final glowColor = isDark
        ? const Color(0xFFC8BBD8).withAlpha(12) // Pale Lavender glow
        : const Color(0xFFC76D8A).withAlpha(15); // Soft Rose glow

    return Stack(
      children: [
        // 1. Ambient Linear Backdrop
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: baseGradientColors,
            ),
          ),
        ),
        // 2. Subtle upper-center Radial Glow (like twilight sun/moon reflection)
        if (showRadialGlow)
          Positioned(
            top: -120,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                width: 450,
                height: 450,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      glowColor,
                      glowColor.withAlpha(0),
                    ],
                    stops: const [0.0, 1.0],
                  ),
                ),
              ),
            ),
          ),
        // 3. Main Content
        Positioned.fill(child: child),
      ],
    );
  }
}

/// A multi-depth card widget with double-layered borders and soft ambient dropshadows.
/// Avoids BackdropFilter to maintain stable 60 FPS on mid-range Android devices.
class PremiumLayeredCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final Color? customColor;
  final bool enableBorders;
  final double shadowIntensityFactor;

  const PremiumLayeredCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.borderRadius = 28.0,
    this.customColor,
    this.enableBorders = true,
    this.shadowIntensityFactor = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final cardSurfaceColors = isDark
        ? const [
            Color(0xFF18151D), // Deep Charcoal Lavender card start
            Color(0xFF121015), // Deep Midnight card end
          ]
        : const [
            Color(0xFFFCFAF7), // Soothing Alabaster Warm card start
            Color(0xFFF6F3EE), // Soothing warm mist card end
          ];

    final outerBorderColor = isDark
        ? Colors.white.withAlpha(12)
        : Colors.black.withAlpha(8);

    final innerBorderColor = isDark
        ? Colors.white.withAlpha(6)
        : Colors.white.withAlpha(50);

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: [
          // Ambient soft depth shadow 1
          BoxShadow(
            color: Colors.black.withAlpha((isDark ? 16 : 5) * shadowIntensityFactor ~/ 1.0),
            blurRadius: 28,
            offset: const Offset(0, 10),
          ),
          // Deep soft shadow 2
          BoxShadow(
            color: (isDark ? const Color(0xFFC8BBD8) : const Color(0xFF5A5266))
                .withAlpha((isDark ? 4 : 2) * shadowIntensityFactor ~/ 1.0),
            blurRadius: 48,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: Container(
        // Outer border
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(borderRadius),
          border: enableBorders ? Border.all(color: outerBorderColor, width: 1.0) : null,
        ),
        child: Container(
          // Inner border for tactile depth (layered card borders)
          padding: padding ?? const EdgeInsets.all(20.0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(borderRadius - 1),
            border: enableBorders ? Border.all(color: innerBorderColor, width: 0.8) : null,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: customColor != null ? [customColor!, customColor!] : cardSurfaceColors,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// A slow, calming breathing scale and opacity pulse animation.
/// Ensure this is used as the SINGLE focal animation on a screen.
class BreathingWidget extends StatefulWidget {
  final Widget child;
  final Duration duration;
  final double scaleFactor;

  const BreathingWidget({
    super.key,
    required this.child,
    this.duration = const Duration(seconds: 7),
    this.scaleFactor = 0.015, // Smooth 1.5% scale breathing oscillation
  });

  @override
  State<BreathingWidget> createState() => _BreathingWidgetState();
}

class _BreathingWidgetState extends State<BreathingWidget> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    )..repeat(reverse: true);

    _scaleAnimation = Tween<double>(
      begin: 1.0 - widget.scaleFactor,
      end: 1.0 + widget.scaleFactor,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    ));

    _opacityAnimation = Tween<double>(
      begin: 0.92,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacityAnimation,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: widget.child,
      ),
    );
  }
}

/// A gorgeous, clean empty state with a single breathing emoji focal point,
/// high-hierarchy comforting copy, and a premium action button.
class PremiumEmptyState extends StatelessWidget {
  final String emoji;
  final String title;
  final String subtitle;
  final String? buttonText;
  final VoidCallback? onAction;

  const PremiumEmptyState({
    super.key,
    required this.emoji,
    required this.title,
    required this.subtitle,
    this.buttonText,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 40.0),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Single focal breathing emoji with a soft glow behind it
            Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        theme.colorScheme.primary.withAlpha(isDark ? 20 : 15),
                        theme.colorScheme.primary.withAlpha(0),
                      ],
                    ),
                  ),
                ),
                BreathingWidget(
                  duration: const Duration(seconds: 6),
                  scaleFactor: 0.05, // 5% scale breathe for emoji
                  child: Text(
                    emoji,
                    style: const TextStyle(fontSize: 44),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                fontSize: 18,
                color: theme.colorScheme.onSurface,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Text(
                subtitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.secondary.withAlpha(180),
                  height: 1.6,
                  fontSize: 13.5,
                ),
              ),
            ),
            if (buttonText != null && onAction != null) ...[
              const SizedBox(height: 28),
              PremiumLayeredCard(
                borderRadius: 100,
                padding: EdgeInsets.zero,
                enableBorders: false,
                shadowIntensityFactor: 0.4,
                child: InkWell(
                  borderRadius: BorderRadius.circular(100),
                  onTap: onAction,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 28),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(100),
                      gradient: LinearGradient(
                        colors: isDark
                            ? [theme.colorScheme.primary, theme.colorScheme.primary.withAlpha(200)]
                            : [theme.colorScheme.primary, theme.colorScheme.primary.withAlpha(220)],
                      ),
                    ),
                    child: Text(
                      buttonText!,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                        fontSize: 14,
                        color: theme.colorScheme.onPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
