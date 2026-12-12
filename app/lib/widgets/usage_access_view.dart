import 'package:material_ui/material_ui.dart';

/// Explains the "Usage access" permission before sending the user to settings.
class UsageAccessView extends StatelessWidget {
  const UsageAccessView({
    super.key,
    required this.onOpenSettings,
    required this.onSkip,
  });

  final VoidCallback onOpenSettings;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(Icons.lock_open, size: 48, color: theme.colorScheme.primary),
          const SizedBox(height: 16),
          Text(
            'Ca să-ți dăm timpul înapoi, trebuie să știm unde se duce',
            style: theme.textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          const ListTile(
            leading: Icon(Icons.check),
            title: Text('Ce citim'),
            subtitle: Text('Ce aplicații folosești și câte minute pe zi.'),
          ),
          const ListTile(
            leading: Icon(Icons.block),
            title: Text('Ce NU citim'),
            subtitle: Text('Mesajele tale și conținutul din aplicații.'),
          ),
          const ListTile(
            leading: Icon(Icons.cloud_upload_outlined),
            title: Text('Unde ajung datele'),
            subtitle: Text('Pe serverul nostru, ca să-ți calculăm limitele și '
                'timpul recâștigat.'),
          ),
          const SizedBox(height: 16),
          Text(
            'În setări, caută aplicația în listă și activează accesul.',
            style: theme.textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: onOpenSettings,
            child: const Text('Deschide setările'),
          ),
          TextButton(onPressed: onSkip, child: const Text('Nu acum')),
        ],
      ),
    );
  }
}
