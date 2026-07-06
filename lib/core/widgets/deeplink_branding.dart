import 'package:flutter/material.dart';

/// Subtle product attribution used in authentication and application footers.
class PoweredByDeepLink extends StatelessWidget {
  /// Creates the footer attribution.
  const PoweredByDeepLink({this.compact = false, super.key});

  /// Uses a stacked layout suitable for a collapsed navigation rail.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final textStyle = Theme.of(context).textTheme.labelSmall?.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
      letterSpacing: 0.2,
      fontSize: compact ? 9 : null,
    );

    return Semantics(
      label: 'Powered by DeepLink',
      container: true,
      child: compact
          ? SizedBox(
              width: 58,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('Powered by DeepLink', style: textStyle),
              ),
            )
          : Text(
              'Powered by DeepLink',
              style: textStyle,
              textAlign: TextAlign.center,
            ),
    );
  }
}
