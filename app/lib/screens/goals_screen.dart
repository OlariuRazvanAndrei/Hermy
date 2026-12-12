import 'package:material_ui/material_ui.dart';

import '../models/checkin.dart';
import '../models/goal.dart';
import '../services/api_service.dart';
import '../services/screen_time_service.dart' show romaniaDay;
import '../widgets/error_view.dart';
import '../widgets/loading_view.dart';

/// The goals list. The add/edit form and the richer check-in flow belong to
/// another role; this screen only shows the data and the manual check-in button,
/// so that rule 1 (anything the AI does, the user can do by hand) is visible.
class GoalsScreen extends StatefulWidget {
  const GoalsScreen({super.key});

  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen> {
  late Future<List<Goal>> _goalsFuture;

  @override
  void initState() {
    super.initState();
    _goalsFuture = ApiService.instance.getGoals();
    // Kept alive in the IndexedStack: the mascot may add or edit goals in chat.
    ApiService.instance.dataVersion.addListener(_reload);
  }

  @override
  void dispose() {
    ApiService.instance.dataVersion.removeListener(_reload);
    super.dispose();
  }

  void _reload() {
    // Block body on purpose: setState must not get a Future back.
    setState(() {
      _goalsFuture = ApiService.instance.getGoals();
    });
  }

  Future<void> _checkinToday(Goal goal) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final saved = await ApiService.instance.addCheckin(Checkin(
        goalId: goal.id!,
        date: romaniaDay(ApiService.instance.now()),
        done: true,
      ));
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(saved.aiReply ?? 'Bifat.')));
    } catch (_) {
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('Nu am putut salva check-in-ul. Mai încearcă.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Goluri')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Formularul de gol nou: de făcut.')),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Gol nou'),
      ),
      body: FutureBuilder<List<Goal>>(
        future: _goalsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const LoadingView();
          }
          if (snapshot.hasError) {
            return ErrorView(error: snapshot.error, onRetry: _reload);
          }
          final goals = snapshot.data!;
          if (goals.isEmpty) {
            return const Center(child: Text('Niciun gol încă.'));
          }
          return ListView.builder(
            padding: const EdgeInsets.only(bottom: 88),
            itemCount: goals.length,
            itemBuilder: (context, index) => _goalCard(goals[index]),
          );
        },
      ),
    );
  }

  Widget _goalCard(Goal goal) {
    final details = goal.isScreenLimit
        ? 'Limită ${prettyMinutes(goal.minutes)} pe zi · ${goal.app}'
        : '${prettyMinutes(goal.minutes)} pe sesiune · ${goal.target} ${goal.unit}';
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(goal.title,
                      style: Theme.of(context).textTheme.titleMedium),
                ),
                Chip(
                  label: Text(goal.type.label),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(details, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 8),
            if (goal.isActivity)
              Align(
                alignment: Alignment.centerLeft,
                child: FilledButton.tonalIcon(
                  onPressed: () => _checkinToday(goal),
                  icon: const Icon(Icons.check),
                  label: const Text('Bifează azi'),
                ),
              )
            else
              Text(
                'Se verifică automat din screen time.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ],
        ),
      ),
    );
  }
}
