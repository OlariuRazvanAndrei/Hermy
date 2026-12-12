import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/chat_message.dart';
import '../models/checkin.dart';
import '../models/goal.dart';
import '../models/json_utils.dart';
import '../models/mascot_state.dart';
import '../models/screen_time_entry.dart';
import '../models/stats.dart';
import 'screen_time_service.dart' show romaniaDay;

/// All backend calls go through here. Screens never call HTTP directly.
///
/// For now every method returns realistic fake data kept in memory, so the whole
/// team can build screens in parallel. At integration time only the *inside* of
/// these methods changes (http -> FastAPI); the signatures stay as they are.
/// Do not change a signature without telling the team.
class ApiService {
  ApiService._();

  /// Single instance used by the screens.
  static final ApiService instance = ApiService._();

  /// Flip to false once the backend is up.
  static const bool useMockData = true;

  /// Backend base URL, read from --dart-define at integration time. No secrets here.
  static const String baseUrl =
      String.fromEnvironment('API_BASE_URL', defaultValue: 'http://10.0.2.2:8000');

  /// Goes up after every write, so screens kept alive in the background
  /// (IndexedStack) know they must reload.
  final ValueNotifier<int> dataVersion = ValueNotifier(0);

  // ---------------------------------------------------------------- mock state

  final List<Goal> _goals = _mockGoals();
  final List<Checkin> _checkins = _mockCheckins();
  final List<ScreenTimeEntry> _screenTime = _mockScreenTime();
  final List<ChatMessage> _chat = _mockChat();

  /// False while [_screenTime] still holds the simulated entries.
  bool _hasRealScreenTime = false;
  int _nextId = 100;

  /// Pretend the network takes a moment, so loading states get exercised.
  Future<void> _delay([int ms = 250]) => Future.delayed(Duration(milliseconds: ms));

  // --------------------------------------------------------------------- goals

  Future<List<Goal>> getGoals() async {
    await _delay();
    return List.unmodifiable(_goals);
  }

  Future<Goal> addGoal(Goal goal) async {
    await _delay();
    final saved = goal.copyWith(id: '${_nextId++}', userId: 'demo-user');
    _goals.add(saved);
    dataVersion.value++;
    return saved;
  }

  Future<Goal> updateGoal(Goal goal) async {
    await _delay();
    final index = _goals.indexWhere((g) => g.id == goal.id);
    if (index == -1) throw Exception('Goal ${goal.id} not found');
    _goals[index] = goal;
    dataVersion.value++;
    return goal;
  }

  Future<void> deleteGoal(String goalId) async {
    await _delay();
    _goals.removeWhere((g) => g.id == goalId);
    _checkins.removeWhere((c) => c.goalId == goalId);
    dataVersion.value++;
  }

  // ------------------------------------------------------------------ checkins

  /// All check-ins, newest first. Pass [goalId] to filter by goal.
  Future<List<Checkin>> getCheckins({String? goalId}) async {
    await _delay();
    final list = _checkins.where((c) => goalId == null || c.goalId == goalId).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return List.unmodifiable(list);
  }

  /// The manual version of what the mascot does in chat (rule 1 in AGENTS.md).
  /// One check-in per goal per day: a second one replaces the first.
  Future<Checkin> addCheckin(Checkin checkin) async {
    await _delay();
    final goal = _goals.firstWhere(
      (g) => g.id == checkin.goalId,
      orElse: () => throw Exception('Goal ${checkin.goalId} not found'),
    );
    final existing = _checkins.indexWhere((c) =>
        c.goalId == checkin.goalId && dayOnly(c.date) == dayOnly(checkin.date));
    final saved = Checkin(
      id: existing == -1 ? '${_nextId++}' : _checkins[existing].id,
      goalId: checkin.goalId,
      date: checkin.date,
      done: checkin.done,
      note: checkin.note,
      aiReply: checkin.done
          ? 'Bravo! ${goal.minutes} de minute pentru tine azi. Tine-o tot asa!'
          : 'E ok, maine o luam de la capat.',
    );
    if (existing == -1) {
      _checkins.add(saved);
    } else {
      _checkins[existing] = saved;
    }
    dataVersion.value++;
    return saved;
  }

  // --------------------------------------------------------------------- stats

  /// The backend computes streaks, percentages, mascot state and the two metrics.
  /// Here we fake the same shape.
  Future<Stats> getStats() async {
    await _delay();
    final today = dayOnly(DateTime.now());
    final screenDay = romaniaDay(DateTime.now());
    final screenToday = _minutesOn(screenDay);
    final baseline = _baselineMinutes(screenDay);
    // No data today means "unknown", not "zero minutes used".
    final reclaimed =
        _hasDataOn(screenDay) ? max(0, baseline - screenToday) : 0;

    final invested = _checkins
        .where((c) => c.done && dayOnly(c.date) == today)
        .map((c) => _goalById(c.goalId)?.minutes ?? 0)
        .fold<int>(0, (a, b) => a + b);

    return Stats(
      mascotState: reclaimed > 60 ? MascotState.excited : MascotState.neutral,
      mascotMessage: reclaimed > 60
          ? 'Ai recastigat ${prettyMinutes(reclaimed)} azi. Du-te si fa ceva cu ele!'
          : 'Mai e timp azi. Ce zici de o plimbare?',
      streakDays: 4,
      screenTimeTodayMinutes: screenToday,
      baselineMinutes: baseline,
      reclaimedMinutes: reclaimed,
      investedMinutes: invested,
      goals: _goals.map(_progressFor).toList(),
    );
  }

  // ---------------------------------------------------------------------- chat

  Future<List<ChatMessage>> getChatHistory() async {
    await _delay();
    return List.unmodifiable(_chat);
  }

  /// Sends a message to the mascot. The backend runs the AI and calls the same
  /// functions as /goals and /checkin; it tells us what changed so the UI refreshes.
  Future<ChatReply> sendChatMessage(String text) async {
    _chat.add(ChatMessage(fromUser: true, text: text, sentAt: DateTime.now()));
    await _delay(600);
    final reply = ChatReply(
      reply: _fakeReplyFor(text),
      mascotState: MascotState.happy,
    );
    _chat.add(ChatMessage(
      fromUser: false,
      text: reply.reply,
      sentAt: DateTime.now(),
      mascotState: reply.mascotState,
    ));
    return reply;
  }

  // --------------------------------------------------------------- screen time

  /// Screen time per app for the last [days] days (today = day 0).
  Future<List<ScreenTimeEntry>> getScreenTime({int days = 7}) async {
    await _delay();
    final today = romaniaDay(DateTime.now());
    final from = DateTime(today.year, today.month, today.day - (days - 1));
    final list = _screenTime.where((e) => !dayOnly(e.date).isBefore(from)).toList()
      ..sort((a, b) => b.minutes.compareTo(a.minutes));
    return List.unmodifiable(list);
  }

  /// Sends what the phone measured (Android usage access) to the backend.
  Future<void> uploadScreenTime(List<ScreenTimeEntry> entries) async {
    await _delay();
    if (!_hasRealScreenTime) {
      // Never mix simulated numbers with measured ones.
      _screenTime.clear();
      _hasRealScreenTime = true;
    }
    for (final entry in entries) {
      _screenTime.removeWhere(
          (e) => dayOnly(e.date) == dayOnly(entry.date) && e.app == entry.app);
      _screenTime.add(entry);
    }
    dataVersion.value++;
  }

  // ------------------------------------------------------------------- helpers

  Goal? _goalById(String id) {
    for (final g in _goals) {
      if (g.id == id) return g;
    }
    return null;
  }

  int _minutesOn(DateTime day) => _screenTime
      .where((e) => dayOnly(e.date) == dayOnly(day))
      .fold<int>(0, (a, e) => a + e.minutes);

  int _minutesOnApp(DateTime day, String app) => _screenTime
      .where((e) => dayOnly(e.date) == dayOnly(day) && e.app == app)
      .fold<int>(0, (a, e) => a + e.minutes);

  bool _hasDataOn(DateTime day) =>
      _screenTime.any((e) => dayOnly(e.date) == dayOnly(day));

  /// Average of the first 6 days with data, without [today] (still running).
  /// 0 when there is no past day yet.
  int _baselineMinutes(DateTime today) {
    final pastDays = _screenTime
        .map((e) => dayOnly(e.date))
        .where((d) => d.isBefore(today))
        .toSet()
        .toList()
      ..sort();
    final days = pastDays.take(6).toList();
    if (days.isEmpty) return 0;
    final total = days.map(_minutesOn).fold<int>(0, (a, b) => a + b);
    return (total / days.length).round();
  }

  /// Minutes used on [day] for a `screen_limit` goal. A day with data but
  /// without the app is 0 (respected); a day without data is null (unknown).
  int? _limitUsage(Goal goal, DateTime day) =>
      _hasDataOn(day) ? _minutesOnApp(day, goal.app ?? '') : null;

  /// Days under the limit, counted back from [today] until one over it.
  /// Unknown days neither count nor break the streak.
  int _limitStreak(Goal goal, DateTime today) {
    var streak = 0;
    var day = today;
    while (!day.isBefore(dayOnly(goal.startDate))) {
      final used = _limitUsage(goal, day);
      if (used != null && used > goal.minutes) break;
      if (used != null) streak++;
      day = DateTime(day.year, day.month, day.day - 1);
    }
    return streak;
  }

  GoalProgress _progressFor(Goal goal) {
    final today = dayOnly(DateTime.now());
    if (goal.isScreenLimit) {
      final screenDay = romaniaDay(DateTime.now());
      final used = _limitUsage(goal, screenDay);
      return GoalProgress(
        goalId: goal.id ?? '',
        title: goal.title,
        type: goal.type,
        percent: goal.minutes == 0
            ? 0
            : min(100, ((used ?? 0) * 100) ~/ goal.minutes),
        streakDays: _limitStreak(goal, screenDay),
        doneToday: used != null && used <= goal.minutes,
        todayMinutes: used,
        limitMinutes: goal.minutes,
      );
    }
    final done = _checkins.where((c) => c.goalId == goal.id && c.done).length;
    return GoalProgress(
      goalId: goal.id ?? '',
      title: goal.title,
      type: goal.type,
      percent: goal.target == 0 ? 0 : min(100, (done * 100) ~/ goal.target),
      streakDays: done,
      doneToday: _checkins
          .any((c) => c.goalId == goal.id && c.done && dayOnly(c.date) == today),
    );
  }

  /// The fake mascot changes no data, so it must not claim that it did.
  String _fakeReplyFor(String text) {
    final lower = text.toLowerCase();
    if (lower.contains('sala') || lower.contains('sal\u0103') || lower.contains('alerg') || lower.contains('am fost')) {
      return 'Super! Bifeaza-l si in Goluri, ca sa se puna pe azi. Cum te simti?';
    }
    if (lower.contains('gol') || lower.contains('vreau')) {
      return 'Suna a gol bun. Cate minute pe zi i-ai da?';
    }
    return 'Te-am auzit. Acum inchide telefonul si hai afara 10 minute.';
  }
}

/// `135` -> `2h 15m`. Used all over the UI.
String prettyMinutes(int minutes) {
  final h = minutes ~/ 60;
  final m = minutes % 60;
  if (h == 0) return '$m min';
  if (m == 0) return '${h}h';
  return '${h}h ${m}m';
}

// ------------------------------------------------------------------ mock data

List<Goal> _mockGoals() {
  final start = dayOnly(DateTime.now()).subtract(const Duration(days: 6));
  return [
    Goal(
      id: '1',
      userId: 'demo-user',
      title: 'Sala de 3 ori pe saptamana',
      type: GoalType.activity,
      minutes: 90,
      target: 3,
      unit: 'sesiuni',
      startDate: start,
    ),
    Goal(
      id: '2',
      userId: 'demo-user',
      title: 'Citit 20 de minute seara',
      type: GoalType.activity,
      minutes: 20,
      target: 7,
      unit: 'zile',
      startDate: start,
    ),
    Goal(
      id: '3',
      userId: 'demo-user',
      title: 'Max 1h pe Instagram',
      type: GoalType.screenLimit,
      minutes: 60,
      app: 'com.instagram.android',
      target: 7,
      unit: 'zile',
      startDate: start,
    ),
  ];
}

List<Checkin> _mockCheckins() {
  final today = dayOnly(DateTime.now());
  return [
    Checkin(
      id: '11',
      goalId: '1',
      date: today.subtract(const Duration(days: 4)),
      done: true,
      note: 'Picioare, greu dar bine',
      aiReply: 'Prima sesiune din saptamana, bravo!',
    ),
    Checkin(
      id: '12',
      goalId: '2',
      date: today.subtract(const Duration(days: 3)),
      done: true,
      aiReply: '20 de minute fara ecran. Asa da.',
    ),
    Checkin(
      id: '13',
      goalId: '1',
      date: today.subtract(const Duration(days: 2)),
      done: true,
      note: 'Spate + biceps',
      aiReply: 'Doua din trei. Mai ai una!',
    ),
    Checkin(
      id: '14',
      goalId: '2',
      date: today.subtract(const Duration(days: 1)),
      done: false,
      note: 'Am adormit',
      aiReply: 'Se intampla. Azi o recuperam.',
    ),
    Checkin(
      id: '15',
      goalId: '2',
      date: today,
      done: true,
      aiReply: 'Perfect, cartea bate feed-ul.',
    ),
  ];
}

List<ScreenTimeEntry> _mockScreenTime() {
  // package -> minutes per day, index 0 = 6 days ago ... index 6 = today.
  const data = <String, List<int>>{
    'com.instagram.android': [95, 88, 76, 64, 58, 51, 42],
    'com.zhiliaoapp.musically': [72, 65, 60, 44, 39, 30, 25],
    'com.google.android.youtube': [68, 70, 55, 58, 47, 44, 40],
    'com.whatsapp': [40, 38, 35, 36, 33, 31, 30],
    'com.android.chrome': [37, 33, 30, 28, 26, 24, 22],
  };
  const labels = <String, String>{
    'com.instagram.android': 'Instagram',
    'com.zhiliaoapp.musically': 'TikTok',
    'com.google.android.youtube': 'YouTube',
    'com.whatsapp': 'WhatsApp',
    'com.android.chrome': 'Chrome',
  };
  final today = romaniaDay(DateTime.now());
  final entries = <ScreenTimeEntry>[];
  data.forEach((app, minutes) {
    for (var i = 0; i < minutes.length; i++) {
      entries.add(ScreenTimeEntry(
        userId: 'demo-user',
        date: DateTime(
            today.year, today.month, today.day - (minutes.length - 1 - i)),
        app: app,
        minutes: minutes[i],
        appLabel: labels[app],
      ));
    }
  });
  return entries;
}

List<ChatMessage> _mockChat() {
  final now = DateTime.now();
  return [
    ChatMessage(
      fromUser: false,
      text: 'Salut! Azi ai stat cu 70 de minute mai putin pe telefon decat de obicei. '
          'Ce faci cu timpul asta?',
      sentAt: now.subtract(const Duration(minutes: 30)),
      mascotState: MascotState.excited,
    ),
    ChatMessage(
      fromUser: true,
      text: 'Cred ca ies la o alergare',
      sentAt: now.subtract(const Duration(minutes: 28)),
    ),
    ChatMessage(
      fromUser: false,
      text: 'Perfect. Pune telefonul jos si povesteste-mi cand te intorci.',
      sentAt: now.subtract(const Duration(minutes: 28)),
      mascotState: MascotState.happy,
    ),
  ];
}
