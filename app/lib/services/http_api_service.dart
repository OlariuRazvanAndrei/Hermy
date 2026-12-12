import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/chat_message.dart';
import '../models/checkin.dart';
import '../models/goal.dart';
import '../models/screen_time_entry.dart';
import '../models/stats.dart';
import 'nudge_background_service.dart';

/// A failed backend call. [message] is in Romanian and safe to show the user.
class ApiException implements Exception {
  const ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The real backend behind `ApiService`: same public methods, but over HTTP.
/// `ApiService` hands every call to this class when the app runs with
/// `--dart-define=API_URL=...`. The JSON format is in `docs/api-contract.md`.
///
/// Every failure (no network, timeout, error status, unexpected JSON) is
/// thrown as an [ApiException], and [dataVersion] goes up only after a
/// successful write.
class HttpApiService {
  /// [accessToken] returns the Supabase session token, once login exists.
  /// [client], [clock] and the timeouts can be replaced in tests.
  HttpApiService({
    required String baseUrl,
    http.Client? client,
    this._accessToken,
    DateTime Function()? clock,
    this.timeout = const Duration(seconds: 20),
    this.coldStartTimeout = const Duration(seconds: 60),
  })  : _client = client ?? http.Client(),
        _baseUrl = Uri.parse(baseUrl),
        _now = clock ?? DateTime.now;

  /// Normal limit for one request.
  final Duration timeout;

  /// Render's free plan puts the server to sleep and the first request wakes
  /// it up in 30-60 s. Also used by the chat: the AI may call several tools.
  final Duration coldStartTimeout;

  /// Render sleeps after ~15 minutes without requests; a bit less to be safe.
  static const _sleepsAfter = Duration(minutes: 14);

  final http.Client _client;
  final Uri _baseUrl;
  final String? Function()? _accessToken;
  final DateTime Function() _now;

  /// When the server last answered (any status). Null = not yet this session.
  DateTime? _lastAnswerAt;

  /// Requests sent while the server was probably asleep and still waiting.
  int _wakeUpRequests = 0;

  /// Goes up after every write, so screens kept alive in the background
  /// (IndexedStack) know they must reload.
  final ValueNotifier<int> dataVersion = ValueNotifier(0);

  /// True while we wait for a sleeping server to wake up. Loading views show
  /// "Se trezește serverul…" instead of a bare spinner.
  final ValueNotifier<bool> wakingUp = ValueNotifier(false);

  /// Always false: every response comes from the real backend.
  bool get isSimulated => false;

  /// Always false: screen time comes from the real backend.
  bool get screenTimeIsSimulated => false;

  bool get _mayBeAsleep =>
      _lastAnswerAt == null || _now().difference(_lastAnswerAt!) > _sleepsAfter;

  // --------------------------------------------------------------------- goals

  Future<List<Goal>> getGoals() async {
    final goals = await _send(
        'GET', ['goals'], parse: (json) => _list(json, Goal.fromJson));
    unawaited(cacheGoalsForNudges(goals));
    return goals;
  }

  Future<Goal> addGoal(Goal goal) async {
    final saved = await _send('POST', ['goals'],
        body: goal.toJson(), parse: (json) => _object(json, Goal.fromJson));
    dataVersion.value++;
    return saved;
  }

  Future<Goal> updateGoal(Goal goal) async {
    final id = goal.id;
    if (id == null) throw const ApiException('Golul nu are id.');
    final saved = await _send('PUT', ['goals', id],
        body: goal.toJson(), parse: (json) => _object(json, Goal.fromJson));
    dataVersion.value++;
    return saved;
  }

  Future<void> deleteGoal(String goalId) async {
    // Already gone is fine, like in the mock.
    await _send('DELETE', ['goals', goalId], allowNotFound: true, parse: (_) {});
    dataVersion.value++;
  }

  // ------------------------------------------------------------------ checkins

  /// All check-ins, newest first. Pass [goalId] to filter by goal.
  Future<List<Checkin>> getCheckins({String? goalId}) => _send(
        'GET',
        ['checkin'],
        query: goalId == null ? null : {'goal_id': goalId},
        parse: (json) => _list(json, Checkin.fromJson),
      );

  /// The manual version of what the mascot does in chat (rule 1 in AGENTS.md).
  /// One check-in per goal per day: a second one replaces the first.
  Future<Checkin> addCheckin(Checkin checkin) async {
    final saved = await _send('POST', ['checkin'],
        body: checkin.toJson(),
        parse: (json) => _object(json, Checkin.fromJson));
    dataVersion.value++;
    return saved;
  }

  // --------------------------------------------------------------------- stats

  Future<Stats> getStats() => _send('GET', ['stats'],
      parse: (json) => _object(json, Stats.fromJson));

  // ---------------------------------------------------------------------- chat

  /// Oldest first.
  Future<List<ChatMessage>> getChatHistory() =>
      _send('GET', ['chat'], parse: (json) => _list(json, ChatMessage.fromJson));

  /// Free text -> an unsaved goal filled in by the AI. Nothing is written:
  /// the user checks it in the form and saves it with [addGoal].
  Future<Goal> createGoalDraft(String text) =>
      _send('POST', ['chat', 'goal-draft'],
          body: {'text': text},
          slow: true,
          parse: (json) => _object(json, Goal.fromJson));

  Future<ChatReply> sendChatMessage(String text) async {
    final reply = await _send('POST', ['chat'],
        body: {'text': text},
        slow: true,
        parse: (json) => _object(json, ChatReply.fromJson));
    // Unlike the mock, the real mascot can write. Always reload: ChatReply has
    // no field for deleted goals, so we can't tell that nothing changed.
    dataVersion.value++;
    return reply;
  }

  // --------------------------------------------------------------- screen time

  /// Screen time per app for the last [days] days (today included), most used
  /// first.
  Future<List<ScreenTimeEntry>> getScreenTime({int days = 7}) => _send(
        'GET',
        ['screen-time'],
        query: {'days': '$days'},
        parse: (json) => _list(json, ScreenTimeEntry.fromJson),
      );

  /// Sends what the phone measured (Android usage access) to the backend.
  Future<void> uploadScreenTime(List<ScreenTimeEntry> entries) async {
    await _send('POST', ['screen-time'],
        body: [for (final e in entries) e.toJson()], parse: (_) {});
    dataVersion.value++;
  }

  // ------------------------------------------------------------------- helpers

  /// Runs one request and turns every kind of failure into an [ApiException].
  /// [slow] requests always get [coldStartTimeout]; the others get it only
  /// while the server may still be asleep.
  Future<T> _send<T>(
    String method,
    List<String> path, {
    required T Function(dynamic json) parse,
    Map<String, String>? query,
    Object? body,
    bool slow = false,
    bool allowNotFound = false,
  }) async {
    // pathSegments escapes the ids; an empty last segment is a trailing slash.
    final uri = _baseUrl.replace(
      pathSegments: [..._baseUrl.pathSegments.where((s) => s.isNotEmpty), ...path],
      queryParameters: query,
    );
    final request = http.Request(method, uri)
      ..headers['Accept'] = 'application/json';
    final token = _accessToken?.call();
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }

    final waking = _mayBeAsleep;
    if (waking) _startWaking();
    final http.Response response;
    try {
      response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(waking || slow ? coldStartTimeout : timeout);
      _lastAnswerAt = _now();
    } on TimeoutException {
      throw const ApiException(
          'Serverul nu răspunde. Verifică internetul și mai încearcă.');
    } on Exception catch (e) {
      // No network, DNS, TLS: the http package reports them as exceptions.
      debugPrint('$method $uri failed: $e');
      throw const ApiException(
          'Nu am putut contacta serverul. Verifică internetul.');
    } finally {
      if (waking) _stopWaking();
    }

    final ok = response.statusCode >= 200 && response.statusCode < 300;
    if (!ok && !(allowNotFound && response.statusCode == 404)) {
      throw ApiException(_errorMessage(method, uri, response));
    }
    try {
      // DELETE may answer 204 with no body.
      return parse(response.bodyBytes.isEmpty
          ? null
          : jsonDecode(utf8.decode(response.bodyBytes)));
    } catch (e) {
      // Wrong types throw a TypeError, which is not an Exception.
      debugPrint('$method $uri: unexpected response: $e');
      throw const ApiException('Răspuns neașteptat de la server.');
    }
  }

  void _startWaking() {
    _wakeUpRequests++;
    wakingUp.value = true;
  }

  /// Any answer means the server is up; a failure only ends our own wait.
  void _stopWaking() {
    _wakeUpRequests--;
    if (_wakeUpRequests == 0 || !_mayBeAsleep) wakingUp.value = false;
  }

  /// FastAPI errors look like `{"detail": "..."}`. For validation errors (422)
  /// `detail` is a list, useful only to developers.
  String _errorMessage(String method, Uri uri, http.Response response) {
    final text = utf8.decode(response.bodyBytes, allowMalformed: true);
    debugPrint('$method $uri: ${response.statusCode} $text');
    try {
      final detail = (jsonDecode(text) as Map<String, dynamic>)['detail'];
      // "Not Found" is FastAPI's answer for a route that doesn't exist yet.
      if (detail is String && detail != 'Not Found') return detail;
    } catch (_) {
      // Not JSON, e.g. an HTML page from the hosting provider.
    }
    if (response.statusCode == 404) {
      return 'Funcția nu e disponibilă încă pe server.';
    }
    if (response.statusCode >= 500) {
      return 'Serverul are o problemă. Mai încearcă puțin mai târziu.';
    }
    return 'Eroare de server (${response.statusCode}).';
  }

  static T _object<T>(
          dynamic json, T Function(Map<String, dynamic>) fromJson) =>
      fromJson(json as Map<String, dynamic>);

  /// Unmodifiable, like the lists returned by the mock.
  static List<T> _list<T>(
          dynamic json, T Function(Map<String, dynamic>) fromJson) =>
      List.unmodifiable((json as List<dynamic>)
          .map((e) => fromJson(e as Map<String, dynamic>)));
}
