import 'package:material_ui/material_ui.dart';

import '../services/api_service.dart';
import '../theme.dart';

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
    final tokens = HermesTokens.of(context);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Padding(
          padding: const EdgeInsets.all(HermesSpace.l),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: colors.error.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.cloud_off_outlined,
                  size: 30,
                  color: colors.error,
                ),
              ),
              const SizedBox(height: HermesSpace.m),
              Text(
                'Nu am putut încărca datele',
                textAlign: TextAlign.center,
                style: headline(size: 20).copyWith(color: tokens.ink),
              ),
              const SizedBox(height: HermesSpace.s),
              Text(
                messageFor(error),
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(color: tokens.mutedInk),
              ),
              const SizedBox(height: HermesSpace.l),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Reîncearcă'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
