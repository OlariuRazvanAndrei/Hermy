import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../services/api_service.dart';

/// Spinner for screens waiting on [ApiService]. While a sleeping server wakes
/// up (Render free plan, 30-60 s) it says so, instead of looking stuck.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.wakingUp});

  /// Defaults to [ApiService.serverWakingUp]; replaced in tests.
  final ValueListenable<bool>? wakingUp;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ValueListenableBuilder<bool>(
        valueListenable: wakingUp ?? ApiService.instance.serverWakingUp,
        builder: (context, waking, _) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            if (waking) ...[
              const SizedBox(height: 16),
              const Text(
                'Se trezește serverul…\nPoate dura până la un minut.',
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
