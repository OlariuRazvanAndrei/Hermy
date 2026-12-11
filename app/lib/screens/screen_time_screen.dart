import 'package:material_ui/material_ui.dart';

import '../models/json_utils.dart';
import '../models/screen_time_entry.dart';
import '../services/api_service.dart';

/// Screen time: per app today and the total of the last 7 days.
/// The real numbers will come from Android usage access; for now they are fake.
class ScreenTimeScreen extends StatefulWidget {
  const ScreenTimeScreen({super.key});

  @override
  State<ScreenTimeScreen> createState() => _ScreenTimeScreenState();
}

class _ScreenTimeScreenState extends State<ScreenTimeScreen> {
  late Future<List<ScreenTimeEntry>> _entriesFuture;

  @override
  void initState() {
    super.initState();
    _entriesFuture = ApiService.instance.getScreenTime();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Screen time'),
        actions: [
          IconButton(
            tooltip: 'Reîmprospătează',
            // Block body on purpose: setState must not get a Future back.
            onPressed: () => setState(() {
              _entriesFuture = ApiService.instance.getScreenTime();
            }),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<List<ScreenTimeEntry>>(
        future: _entriesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Eroare: ${snapshot.error}'));
          }
          final entries = snapshot.data!;
          final today = dayOnly(DateTime.now());
          final todayEntries =
              entries.where((e) => dayOnly(e.date) == today).toList()
                ..sort((a, b) => b.minutes.compareTo(a.minutes));
          final maxToday =
              todayEntries.isEmpty ? 1 : todayEntries.first.minutes;
          final totalToday =
              todayEntries.fold<int>(0, (a, e) => a + e.minutes);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Azi: ${prettyMinutes(totalToday)}',
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 16),
              ...todayEntries.map((e) => _appRow(e, maxToday)),
              const SizedBox(height: 24),
              Text('Ultimele 7 zile',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              ..._perDay(entries).entries.map(_dayRow),
              const SizedBox(height: 24),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.lock_open),
                  title: const Text('Permisiunea „Usage access”'),
                  subtitle: const Text(
                      'Fără ea nu putem citi timpul pe aplicații. De legat la setările Android.'),
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('De legat la setările Android.')),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Total minutes per day, oldest first.
  Map<DateTime, int> _perDay(List<ScreenTimeEntry> entries) {
    final totals = <DateTime, int>{};
    for (final entry in entries) {
      final day = dayOnly(entry.date);
      totals[day] = (totals[day] ?? 0) + entry.minutes;
    }
    final sorted = totals.keys.toList()..sort();
    return {for (final day in sorted) day: totals[day]!};
  }

  Widget _appRow(ScreenTimeEntry entry, int maxMinutes) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(entry.displayName)),
              Text(prettyMinutes(entry.minutes)),
            ],
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: maxMinutes == 0 ? 0 : entry.minutes / maxMinutes,
            minHeight: 8,
          ),
        ],
      ),
    );
  }

  Widget _dayRow(MapEntry<DateTime, int> day) {
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      title: Text(dateToJson(day.key)),
      trailing: Text(prettyMinutes(day.value)),
    );
  }
}
