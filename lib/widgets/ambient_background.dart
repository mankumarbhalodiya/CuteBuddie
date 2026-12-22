import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AmbientBackground extends StatelessWidget {
  final Widget child;

  const AmbientBackground({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final baseColor = theme.scaffoldBackgroundColor;

    return Stack(
      fit: StackFit.expand,
      children: [
        // Theme-aware base background
        Positioned.fill(
          child: Container(color: baseColor),
        ),

        // Top-right soft static gradient tint
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0.8, -0.8),
                radius: 1.0,
                colors: [
                  AppTheme.almond.withValues(alpha: isDark ? 0.12 : 0.30),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),

        // Bottom-left soft static gradient tint
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(-0.85, 0.85),
                radius: 1.05,
                colors: [
                  AppTheme.matchaBrew.withValues(alpha: isDark ? 0.14 : 0.15),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),

        // Main screen content
        child,
      ],
    );
  }
}
