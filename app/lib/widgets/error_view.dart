import 'package:material_ui/material_ui.dart';

import '../services/api_service.dart';

/// Shown instead of a screen's content when loading failed: a short message
/// in Romanian and a retry button. Never a stack trace or "Exception: ...".
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.error, required this.onRetry});

  final Object? error;
  final VoidCallback onRetry;

  /// Backend errors already carry a message for the user; anything else
  /// (a bug, the mock) gets a generic one.
  static String messageFor(Object? error) => error is ApiException
      ? error.message
      : 'Ceva nu a mers. Mai încearcă.';

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, size: 48),
            const SizedBox(height: 12),
            Text(messageFor(error), textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton.tonal(
              onPressed: onRetry,
              child: const Text('Reîncearcă'),
            ),
          ],
        ),
      ),
    );
  }
}
