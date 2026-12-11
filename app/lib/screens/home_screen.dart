import 'package:material_ui/material_ui.dart';

import '../models/stats.dart';
import '../services/api_service.dart';
import '../widgets/mascot_view.dart';
import '../widgets/stat_card.dart';

/// Home: the mascot, today's screen time and the time reclaimed.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<Stats> _statsFuture;

  @override
  void initState() {
    super.initState();
    _statsFuture = ApiService.instance.getStats();
    // This tab stays alive in the IndexedStack, so reload when data changes.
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
      _statsFuture = ApiService.instance.getStats();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Acasă'),
        actions: [
          IconButton(
            onPressed: _reload,
            icon: const Icon(Icons.refresh),
            tooltip: 'Reîmprospătează',
          ),
        ],
      ),
      body: FutureBuilder<Stats>(
        future: _statsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Eroare: ${snapshot.error}'));
          }
          final stats = snapshot.data!;
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const SizedBox(height: 8),
                MascotView(
                  state: stats.mascotState,
                  message: stats.mascotMessage,
                ),
                const SizedBox(height: 24),
                // No stretch here: inside a ListView it would mean infinite height.
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: StatCard(
                        label: 'Timp recâștigat',
                        value: prettyMinutes(stats.reclaimedMinutes),
                        hint: 'față de media de ${prettyMinutes(stats.baselineMinutes)}',
                        icon: Icons.volunteer_activism,
                      ),
                    ),
                    Expanded(
                      child: StatCard(
                        label: 'Timp investit în tine',
                        value: prettyMinutes(stats.investedMinutes),
                        hint: 'din golurile bifate azi',
                        icon: Icons.self_improvement,
                      ),
                    ),
                  ],
                ),
                StatCard(
                  label: 'Screen time azi',
                  value: prettyMinutes(stats.screenTimeTodayMinutes),
                  hint: 'serie: ${stats.streakDays} zile la rând',
                  icon: Icons.phone_android,
                ),
                const SizedBox(height: 16),
                Text('Golurile tale azi',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                ...stats.goals.map(_goalTile),
                const SizedBox(height: 24),
                Center(
                  child: Text(
                    'Celelalte aplicații vor timpul tău.\nA noastră vrea să ți-l dea înapoi.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _goalTile(GoalProgress progress) {
    final subtitle = progress.limitMinutes != null
        ? '${prettyMinutes(progress.todayMinutes ?? 0)} din '
            '${prettyMinutes(progress.limitMinutes!)} folosite'
        : '${progress.percent}% din țintă · serie ${progress.streakDays} zile';
    return Card(
      child: ListTile(
        leading: Icon(
          progress.doneToday ? Icons.check_circle : Icons.radio_button_unchecked,
          color: progress.doneToday ? Colors.green : null,
        ),
        title: Text(progress.title),
        subtitle: Text(subtitle),
      ),
    );
  }
}
