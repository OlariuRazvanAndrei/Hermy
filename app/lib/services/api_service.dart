import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config.dart';
import '../models/chat_message.dart';
import '../models/checkin.dart';
import '../models/goal.dart';
import '../models/json_utils.dart';
import '../models/mascot_state.dart';
import '../models/screen_time_entry.dart';
import '../models/stats.dart';
import 'auth_service.dart';
import 'demo_data.dart';
import 'http_api_service.dart';
import 'nudge_background_service.dart';
import 'screen_time_service.dart' show romaniaDay, romaniaHour;

// Screens catch it to show the backend's message, without importing HTTP code.
export 'http_api_service.dart' show ApiException;

/// All backend calls go through here. Screens never call HTTP directly.
///
/// Three data sources, chosen once at startup (see `config.dart`):
/// - `--dart-define=DEMO=true`: the 14-day demo data, kept in memory;
/// - `--dart-define=API_URL=...`: the real backend, through [HttpApiService];
/// - neither: realistic fake data kept in memory (the mock).
/// DEMO wins over API_URL. Every public method has the same signature in all
/// three cases. Do not change a signature without telling the team.
class ApiService {
  ApiService._(
      this._demo, this._now, MockData data, this._demoDay, this._remote)
      : _goals = data.goals,
        _checkins = data.checkins,
        _screenTime = data.screenTime,
        _chat = data.chat,
        dataVersion = _remote?.dataVersion ?? ValueNotifier(0);

  /// [demo] true = the 14-day demo data (see `demo_data.dart`) and no real
  /// screen time upload. With a [remote], every call goes to the backend and
  /// the in-memory data is not used. Screens use [instance]; tests can build
  /// their own with a fixed [clock].
  @visibleForTesting
  factory ApiService.create({
    required bool demo,
    DateTime Function()? clock,
    HttpApiService? remote,
  }) {
    final nowFn = clock ?? DateTime.now;
    final now = nowFn();
    final data = demo ? buildDemoData(now) : _legacyMockData(now);
    return ApiService._(demo, nowFn, data, romaniaDay(now), remote);
  }

  /// Picks the data source like the app does at startup: demo, real or mock.
  /// [client] replaces the HTTP client in tests.
  @visibleForTesting
  factory ApiService.forConfig({
    required bool demo,
    required String apiUrl,
    http.Client? client,
  }) =>
      ApiService.create(
        demo: demo,
        remote: useRealApi(demo: demo, apiUrl: apiUrl)
            ? HttpApiService(
                baseUrl: apiUrl,
                client: client,
                // Null until the user logs in (or when login is off).
                accessToken: () => AuthService.instance.accessToken,
              )
            : null,
      );

  static final ApiService _defaultInstance =
      ApiService.forConfig(demo: kDemoMode, apiUrl: kApiUrl);

  /// Replaces [instance] in widget tests (e.g. demo data with a fixed clock).
  @visibleForTesting
  static ApiService? instanceOverride;

  /// Single instance used by the screens.
  static ApiService get instance => instanceOverride ?? _defaultInstance;

  /// Current instant from this service's clock. Screens use it instead of
  /// `DateTime.now()` so widget and golden tests stay deterministic.
  DateTime now() => _now();

  /// Goes up after every write, so screens kept alive in the background
  /// (IndexedStack) know they must reload. With the real backend it is the
  /// same notifier as [HttpApiService.dataVersion].
  final ValueNotifier<int> dataVersion;

  /// The real backend, or null for the demo data and the mock.
  final HttpApiService? _remote;

  /// True while a sleeping server (Render free plan) is waking up.
  /// Always false for the demo data and the mock.
  ValueListenable<bool> get serverWakingUp =>
      _remote?.wakingUp ?? _neverWakingUp;
  static final ValueNotifier<bool> _neverWakingUp = ValueNotifier(false);

  // ---------------------------------------------------------------- mock state

  final bool _demo;
  final DateTime Function() _now;
  DateTime _demoDay;
  final List<Goal> _goals;
  final List<Checkin> _checkins;
  final List<ScreenTimeEntry> _screenTime;
  final List<ChatMessage> _chat;

  /// False while [_screenTime] still holds the simulated entries.
  bool _hasRealScreenTime = false;
  int _nextId = 100;

  /// True while the numbers shown are simulated (mock or demo mode).
  /// Screens use it to show the small "Date demo" label.
  bool get isSimulated => _remote?.isSimulated ?? true;

  /// Same, but only for screen time: in mock mode it becomes real as soon as
  /// the phone's measurement was uploaded. Never real in demo mode.
  bool get screenTimeIsSimulated =>
      _remote?.screenTimeIsSimulated ?? (_demo || !_hasRealScreenTime);

  /// Pretend the network takes a moment, so loading states get exercised.
  Future<void> _delay([int ms = 250]) => Future.delayed(Duration(milliseconds: ms));

  /// Keeps demo data anchored to today (Romania) if the app stays open or is
  /// hot-reloaded across midnight.
  void _refreshDemoIfDayChanged() {
    if (!_demo) return;
    final now = _now();
    final today = romaniaDay(now);
    if (today == _demoDay) return;
    final fresh = buildDemoData(now);
    _goals
      ..clear()
      ..addAll(fresh.goals);
    _checkins
      ..clear()
      ..addAll(fresh.checkins);
    _screenTime
      ..clear()
      ..addAll(fresh.screenTime);
    _chat
      ..clear()
      ..addAll(fresh.chat);
    _askedGoalId = null;
    _demoDay = today;
  }

  // --------------------------------------------------------------------- goals

  Future<List<Goal>> getGoals() async {
    // The remote caches the goals for the nudges itself.
    if (_remote != null) return _remote.getGoals();
    await _delay();
    _refreshDemoIfDayChanged();
    final goals = List<Goal>.unmodifiable(_goals);
    unawaited(cacheGoalsForNudges(goals));
    return goals;
  }

  Future<Goal> addGoal(Goal goal) async {
    if (_remote != null) return _remote.addGoal(goal);
    await _delay();
    _refreshDemoIfDayChanged();
    final saved = goal.copyWith(id: '${_nextId++}', userId: 'demo-user');
    _goals.add(saved);
    dataVersion.value++;
    return saved;
  }

  Future<Goal> updateGoal(Goal goal) async {
    if (_remote != null) return _remote.updateGoal(goal);
    await _delay();
    _refreshDemoIfDayChanged();
    final index = _goals.indexWhere((g) => g.id == goal.id);
    if (index == -1) throw Exception('Goal ${goal.id} not found');
    _goals[index] = goal;
    dataVersion.value++;
    return goal;
  }

  Future<void> deleteGoal(String goalId) async {
    if (_remote != null) return _remote.deleteGoal(goalId);
    await _delay();
    _refreshDemoIfDayChanged();
    _goals.removeWhere((g) => g.id == goalId);
    _checkins.removeWhere((c) => c.goalId == goalId);
    dataVersion.value++;
  }

  // ------------------------------------------------------------------ checkins

  /// All check-ins, newest first. Pass [goalId] to filter by goal.
  Future<List<Checkin>> getCheckins({String? goalId}) async {
    if (_remote != null) return _remote.getCheckins(goalId: goalId);
    await _delay();
    _refreshDemoIfDayChanged();
    final list = _checkins.where((c) => goalId == null || c.goalId == goalId).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return List.unmodifiable(list);
  }

  /// The manual version of what the mascot does in chat (rule 1 in AGENTS.md).
  /// One check-in per goal per day: a second one replaces the first.
  Future<Checkin> addCheckin(Checkin checkin) async {
    if (_remote != null) return _remote.addCheckin(checkin);
    await _delay();
    _refreshDemoIfDayChanged();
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
    if (_remote != null) return _remote.getStats();
    await _delay();
    _refreshDemoIfDayChanged();
    final now = _now();
    final screenDay = romaniaDay(now);
    final today = screenDay;
    final screenToday = _minutesOn(screenDay);
    final baseline = _baselineMinutes(screenDay);
    // No data today means "unknown", not "zero minutes used".
    final reclaimed =
        _hasDataOn(screenDay) ? max(0, baseline - screenToday) : 0;

    final invested = _checkins
        .where((c) => c.done && dayOnly(c.date) == today)
        .map((c) => _goalById(c.goalId)?.minutes ?? 0)
        .fold<int>(0, (a, b) => a + b);

    final progress = _goals.map((g) => _progressFor(g, screenDay)).toList();
    final activities = progress.where((p) => p.type == GoalType.activity);
    final limits = progress.where((p) => p.type == GoalType.screenLimit);
    final mood = mascotMoodFor(
      activitiesTotal: activities.length,
      activitiesDone: activities.where((p) => p.doneToday).length,
      // A limit is broken only when we know it: no data yet is not a violation.
      limitsRespected: limits.every(
          (p) => p.todayMinutes == null || p.todayMinutes! <= p.limitMinutes!),
      hasDataToday: _hasDataOn(screenDay),
      todayMinutes: screenToday,
      baselineMinutes: baseline,
      romaniaHour: romaniaHour(now),
    );
    final pendingTitles =
        activities.where((p) => !p.doneToday).map((p) => p.title).join(', ');

    return Stats(
      mascotState: mood,
      mascotMessage: switch (mood) {
        MascotState.excited => 'Tot ce ți-ai propus azi e bifat! '
            'Ai recâștigat ${prettyMinutes(reclaimed)} și ai investit '
            '${prettyMinutes(invested)} în tine.',
        MascotState.happy => 'Bun început! Mai ai de bifat: $pendingTitles.',
        MascotState.sad => 'Azi e mai mult ecran decât de obicei. '
            'Ce zici de o plimbare?',
        MascotState.sleepy => 'Se face târziu și nu ai bifat nimic azi. '
            'Un pas mic și apoi somn ușor.',
        MascotState.neutral => 'Mai e timp azi. Ce zici de o plimbare?',
      },
      streakDays: _overallStreak(screenDay),
      screenTimeTodayMinutes: screenToday,
      baselineMinutes: baseline,
      reclaimedMinutes: reclaimed,
      investedMinutes: invested,
      goals: progress,
    );
  }

  // ---------------------------------------------------------------------- chat

  /// Free text ("vreau la sală 20 de zile") -> an unsaved [Goal] (no id) that
  /// pre-fills the goal form. The mock only guesses a title and a target.
  Future<Goal> createGoalDraft(String text) async {
    if (_remote != null) return _remote.createGoalDraft(text);
    await _delay(600);
    final trimmed = text.trim();
    final number = RegExp(r'\d+').firstMatch(trimmed)?.group(0);
    return Goal(
      title: trimmed.isEmpty
          ? trimmed
          : trimmed[0].toUpperCase() + trimmed.substring(1),
      type: GoalType.activity,
      minutes: 30,
      target: int.tryParse(number ?? '') ?? 20,
      unit: 'zile',
      startDate: romaniaDay(_now()),
    );
  }

  Future<List<ChatMessage>> getChatHistory() async {
    if (_remote != null) return _remote.getChatHistory();
    await _delay();
    _refreshDemoIfDayChanged();
    return List.unmodifiable(_chat);
  }

  /// Sends a message to the mascot. The backend runs the AI and calls the same
  /// functions as /goals and /checkin; it tells us what changed so the UI refreshes.
  Future<ChatReply> sendChatMessage(String text) async {
    if (_remote != null) return _remote.sendChatMessage(text);
    _refreshDemoIfDayChanged();
    _chat.add(ChatMessage(fromUser: true, text: text, sentAt: _now()));
    await _delay(600);
    final reply = ChatReply(
      reply: await _replyFor(text),
      mascotState: MascotState.happy,
    );
    _chat.add(ChatMessage(
      fromUser: false,
      text: reply.reply,
      sentAt: _now(),
      mascotState: reply.mascotState,
    ));
    return reply;
  }

  // --------------------------------------------------------------- screen time

  /// Screen time per app for the last [days] days (today = day 0).
  Future<List<ScreenTimeEntry>> getScreenTime({int days = 7}) async {
    if (_remote != null) return _remote.getScreenTime(days: days);
    await _delay();
    _refreshDemoIfDayChanged();
    final today = romaniaDay(_now());
    final from = DateTime(today.year, today.month, today.day - (days - 1));
    final list = _screenTime.where((e) => !dayOnly(e.date).isBefore(from)).toList()
      ..sort((a, b) => b.minutes.compareTo(a.minutes));
    return List.unmodifiable(list);
  }

  /// Sends what the phone measured (Android usage access) to the backend.
  Future<void> uploadScreenTime(List<ScreenTimeEntry> entries) async {
    if (_remote != null) return _remote.uploadScreenTime(entries);
    await _delay();
    // Demo mode: the phone's numbers must never replace the demo data.
    if (_demo) return;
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

  /// A day counts for the overall streak when at least one goal was respected:
  /// an activity ticked, or a screen limit with data and under the limit.
  bool _dayRespected(DateTime day) => _goals.any((g) {
        if (day.isBefore(dayOnly(g.startDate))) return false;
        if (g.isScreenLimit) {
          final used = _limitUsage(g, day);
          return used != null && used <= g.minutes;
        }
        return _doneOn(g, day);
      });

  bool _doneOn(Goal goal, DateTime day) => _checkins.any((c) =>
      c.goalId == goal.id && c.done && dayOnly(c.date) == dayOnly(day));

  /// Days in a row with at least one goal respected. Today may still be open,
  /// so an empty today doesn't break the streak.
  int _overallStreak(DateTime today) {
    if (_goals.isEmpty) return 0;
    final first = _goals.map((g) => dayOnly(g.startDate)).reduce(
        (a, b) => a.isBefore(b) ? a : b);
    var streak = 0;
    var day = today;
    if (!_dayRespected(day)) day = DateTime(day.year, day.month, day.day - 1);
    while (!day.isBefore(first) && _dayRespected(day)) {
      streak++;
      day = DateTime(day.year, day.month, day.day - 1);
    }
    return streak;
  }

  /// Days with the activity ticked, counted back from today. If today isn't
  /// ticked yet the count starts from yesterday (the day is not over).
  int _activityStreak(Goal goal, DateTime today) {
    var day = today;
    if (!_doneOn(goal, day)) day = DateTime(day.year, day.month, day.day - 1);
    var streak = 0;
    while (!day.isBefore(dayOnly(goal.startDate)) && _doneOn(goal, day)) {
      streak++;
      day = DateTime(day.year, day.month, day.day - 1);
    }
    return streak;
  }

  GoalProgress _progressFor(Goal goal, DateTime today) {
    final screenDay = today;
    if (goal.isScreenLimit) {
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
    // Contract: percent = done check-ins since the goal started / target.
    final start = dayOnly(goal.startDate);
    final done = _checkins
        .where((c) =>
            c.goalId == goal.id && c.done && !dayOnly(c.date).isBefore(start))
        .length;
    return GoalProgress(
      goalId: goal.id ?? '',
      title: goal.title,
      type: goal.type,
      percent: goal.target == 0 ? 0 : min(100, (done * 100) ~/ goal.target),
      streakDays: _activityStreak(goal, today),
      doneToday: _checkins
          .any((c) => c.goalId == goal.id && c.done && dayOnly(c.date) == today),
    );
  }

  /// The goal the mascot just asked about during a check-in started in chat.
  String? _askedGoalId;

  /// Fake mascot brain. A check-in conversation works like the real AI would:
  /// the mascot asks about each open activity goal and, on "da"/"nu", calls the
  /// same [addCheckin] the Goals screen uses (rule 2 in AGENTS.md).
  Future<String> _replyFor(String text) async {
    final words = _plain(text).split(RegExp(r'[^a-z0-9]+'));
    final today = romaniaDay(_now());
    String ask(Goal g) =>
        'Ai făcut „${g.title}” azi (${g.minutes} min)? Răspunde da sau nu.';

    final starts = words.contains('check') || words.contains('checkin');
    if (starts) {
      final open = _goals
          .where((g) => g.isActivity && !_doneOn(g, today))
          .toList();
      if (open.isEmpty) {
        _askedGoalId = null;
        return 'Ai bifat tot pentru azi. Bravo! Acum lasă telefonul jos.';
      }
      _askedGoalId = open.first.id;
      return 'Hai la check-in! ${ask(open.first)}';
    }

    final asked = _askedGoalId == null ? null : _goalById(_askedGoalId!);
    if (asked != null) {
      final answer = _yesNo(words);
      if (answer == null) {
        return 'Nu am înțeles. ${ask(asked)}';
      }
      await addCheckin(Checkin(goalId: asked.id!, date: today, done: answer));
      final open = _goals
          .where((g) =>
              g.isActivity &&
              g.id != asked.id &&
              !_checkins.any(
                  (c) => c.goalId == g.id && dayOnly(c.date) == today))
          .toList();
      _askedGoalId = open.isEmpty ? null : open.first.id;
      final lead =
          answer ? 'Bravo!' : 'E ok, mâine o luăm de la capăt.';
      return open.isEmpty
          ? '$lead Gata pe astăzi. Acum lasă telefonul jos!'
          : '$lead ${ask(open.first)}';
    }
    return _fakeReplyFor(text);
  }

  /// Lowercase without Romanian diacritics, for simple keyword matching.
  String _plain(String text) => text
      .toLowerCase()
      .replaceAll(RegExp('[ăâ]'), 'a')
      .replaceAll('î', 'i')
      .replaceAll(RegExp('[șş]'), 's')
      .replaceAll(RegExp('[țţ]'), 't');

  /// true = yes, false = no, null = unclear.
  bool? _yesNo(List<String> words) {
    const no = {'nu', 'n', 'nope', 'uitat', 'adormit'};
    const yes = {'da', 'daa', 'sigur', 'gata', 'bifat', 'facut', 'citit', 'fost', 'ok', 'yes'};
    if (words.any(no.contains)) return false;
    if (words.any(yes.contains)) return true;
    return null;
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

/// Which state the mascot is in today. Checked in this order:
/// - sleepy: after 23:00 (Romania) with no activity ticked today;
/// - excited: every activity ticked and every screen limit respected;
/// - happy: at least one activity ticked, but not everything is done;
/// - sad: nothing ticked and screen time above the baseline;
/// - neutral: nothing ticked, screen time not above the baseline.
///
/// Pure function, so it can be tested with any hour.
MascotState mascotMoodFor({
  required int activitiesTotal,
  required int activitiesDone,
  required bool limitsRespected,
  required bool hasDataToday,
  required int todayMinutes,
  required int baselineMinutes,
  required int romaniaHour,
}) {
  if (activitiesDone == 0 && romaniaHour >= 23) return MascotState.sleepy;
  if (activitiesTotal > 0 && activitiesDone == activitiesTotal && limitsRespected) {
    return MascotState.excited;
  }
  if (activitiesDone > 0) return MascotState.happy;
  if (hasDataToday && baselineMinutes > 0 && todayMinutes > baselineMinutes) {
    return MascotState.sad;
  }
  return MascotState.neutral;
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

MockData _legacyMockData(DateTime now) => MockData(
      goals: _mockGoals(now),
      checkins: _mockCheckins(now),
      screenTime: _mockScreenTime(now),
      chat: _mockChat(now),
    );

List<Goal> _mockGoals(DateTime now) {
  final today = romaniaDay(now);
  final start = DateTime(today.year, today.month, today.day - 6);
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

List<Checkin> _mockCheckins(DateTime now) {
  final today = romaniaDay(now);
  DateTime ago(int n) => DateTime(today.year, today.month, today.day - n);
  return [
    Checkin(
      id: '11',
      goalId: '1',
      date: ago(4),
      done: true,
      note: 'Picioare, greu dar bine',
      aiReply: 'Prima sesiune din saptamana, bravo!',
    ),
    Checkin(
      id: '12',
      goalId: '2',
      date: ago(3),
      done: true,
      aiReply: '20 de minute fara ecran. Asa da.',
    ),
    Checkin(
      id: '13',
      goalId: '1',
      date: ago(2),
      done: true,
      note: 'Spate + biceps',
      aiReply: 'Doua din trei. Mai ai una!',
    ),
    Checkin(
      id: '14',
      goalId: '2',
      date: ago(1),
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

List<ScreenTimeEntry> _mockScreenTime(DateTime now) {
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
  final today = romaniaDay(now);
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

List<ChatMessage> _mockChat(DateTime now) {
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
