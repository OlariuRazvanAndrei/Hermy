import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../services/api_service.dart';
import '../theme.dart';

/// Spinner for screens waiting on [ApiService]. While a sleeping server wakes
/// up (Render free plan, 30-60 s) it says so, instead of looking stuck.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.wakingUp, this.label});

  /// Defaults to [ApiService.serverWakingUp]; replaced in tests.
  final ValueListenable<bool>? wakingUp;

  /// Optional short caption displayed while loading.
  final String? label;

  @override
  Widget build(BuildContext context) {
    final tokens = HermesTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(HermesSpace.l),
        child: ValueListenableBuilder<bool>(
          valueListenable: wakingUp ?? ApiService.instance.serverWakingUp,
          builder: (context, waking, _) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                padding: const EdgeInsets.all(HermesSpace.m),
                decoration: BoxDecoration(
                  color: tokens.sand.withValues(alpha: isDark ? 0.20 : 0.50),
                  shape: BoxShape.circle,
                ),
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: tokens.accentStrong,
                ),
              ),
              if (waking) ...[
                const SizedBox(height: HermesSpace.m),
                Text(
                  'Se trezește serverul…\nPoate dura până la un minut.',
                  textAlign: TextAlign.center,
                  style: mascotVoice(size: 16).copyWith(color: tokens.mutedInk),
                ),
              ] else if (label != null) ...[
                const SizedBox(height: HermesSpace.s + HermesSpace.xs),
                Text(
                  label!,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(color: tokens.mutedInk),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
