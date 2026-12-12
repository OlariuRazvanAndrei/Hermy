import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_app/models/checkin.dart';
import 'package:hermes_app/models/goal.dart';
import 'package:hermes_app/models/mascot_state.dart';
import 'package:hermes_app/models/screen_time_entry.dart';
import 'package:hermes_app/services/http_api_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  late List<http.Request> requests;

  HttpApiService serviceWith(Object? json, {int status = 200, String? token}) {
    requests = [];
    return HttpApiService(
      baseUrl: 'http://test:8000/',
      accessToken: () => token,
      client: MockClient((request) async {
        requests.add(request);
        return http.Response.bytes(
            json == null ? [] : utf8.encode(jsonEncode(json)), status);
      }),
    );
  }

  String sent() => '${requests.single.method} ${requests.single.url}';

  final goal = Goal(
    id: '1',
    title: 'Sală',
    type: GoalType.activity,
    minutes: 90,
    target: 3,
    unit: 'sesiuni',
    startDate: DateTime(2026, 12, 1),
  );
  final checkin = Checkin(goalId: '1', date: DateTime(2026, 12, 12), done: true);

  test('isSimulated and screenTimeIsSimulated are always false', () {
    final api = serviceWith(null);
    expect(api.isSimulated, isFalse);
    expect(api.screenTimeIsSimulated, isFalse);
  });

  test('goals: method, path, body and parsing', () async {
    var api = serviceWith([goal.toJson()], token: 'abc');
    expect((await api.getGoals()).single.title, 'Sală');
    expect(sent(), 'GET http://test:8000/goals');
    expect(requests.single.headers['Authorization'], 'Bearer abc');
    expect(api.dataVersion.value, 0);

    api = serviceWith(goal.toJson(), status: 201);
    expect((await api.addGoal(goal)).id, '1');
    expect(sent(), 'POST http://test:8000/goals');
    expect(jsonDecode(requests.single.body), goal.toJson());
    expect(requests.single.headers.containsKey('Authorization'), isFalse);
    expect(api.dataVersion.value, 1);

    api = serviceWith(goal.toJson());
    await api.updateGoal(goal);
    expect(sent(), 'PUT http://test:8000/goals/1');
    expect(api.dataVersion.value, 1);

    api = serviceWith(null, status: 204);
    await api.deleteGoal('1');
    expect(sent(), 'DELETE http://test:8000/goals/1');
    expect(api.dataVersion.value, 1);
  });

  test('check-ins', () async {
    var api = serviceWith([checkin.toJson()]);
    await api.getCheckins();
    expect(sent(), 'GET http://test:8000/checkin');

    api = serviceWith([checkin.toJson()]);
    await api.getCheckins(goalId: '1');
    expect(sent(), 'GET http://test:8000/checkin?goal_id=1');

    api = serviceWith({...checkin.toJson(), 'id': 7, 'ai_reply': 'Bravo!'});
    final saved = await api.addCheckin(checkin);
    expect(sent(), 'POST http://test:8000/checkin');
    expect((saved.id, saved.aiReply), ('7', 'Bravo!'));
    expect(api.dataVersion.value, 1);
  });

  test('stats and chat', () async {
    var api = serviceWith({'mascot_state': 'happy', 'reclaimed_minutes': 70});
    final stats = await api.getStats();
    expect(sent(), 'GET http://test:8000/stats');
    expect((stats.mascotState, stats.reclaimedMinutes), (MascotState.happy, 70));

    api = serviceWith([
      {'from_user': true, 'text': 'Salut', 'sent_at': '2026-12-12T10:00:00Z'},
    ]);
    expect((await api.getChatHistory()).single.text, 'Salut');
    expect(sent(), 'GET http://test:8000/chat');

    api = serviceWith({'reply': 'Du-te la sală!', 'mascot_state': 'excited'});
    expect((await api.sendChatMessage('Salut')).reply, 'Du-te la sală!');
    expect(sent(), 'POST http://test:8000/chat');
    expect(jsonDecode(requests.single.body), {'text': 'Salut'});
    expect(api.dataVersion.value, 1);
  });

  test('screen time', () async {
    final entry = ScreenTimeEntry(
        date: DateTime(2026, 12, 12), app: 'com.whatsapp', minutes: 30);
    var api = serviceWith([entry.toJson()]);
    expect((await api.getScreenTime(days: 3)).single.minutes, 30);
    expect(sent(), 'GET http://test:8000/screen-time?days=3');

    api = serviceWith(null, status: 204);
    await api.uploadScreenTime([entry]);
    expect(sent(), 'POST http://test:8000/screen-time');
    expect(jsonDecode(requests.single.body), [entry.toJson()]);
    expect(api.dataVersion.value, 1);
  });

  test('every failure is an Exception and does not bump dataVersion', () async {
    Matcher failsWith(String text) => throwsA(
        isA<Exception>().having((e) => '$e', 'message', contains(text)));

    var api = serviceWith({'detail': 'Golul 1 nu există'}, status: 404);
    await expectLater(api.addCheckin(checkin), failsWith('Golul 1 nu există'));
    expect(api.dataVersion.value, 0);
    // Deleting a missing goal is not an error, like in the mock.
    await api.deleteGoal('1');

    api = serviceWith({'detail': [{'msg': 'field required'}]}, status: 422);
    await expectLater(api.addGoal(goal), failsWith('422'));

    api = serviceWith({'goals': []}); // object instead of list
    await expectLater(api.getGoals(), failsWith('Răspuns neașteptat'));

    api = HttpApiService(
      baseUrl: 'http://test:8000',
      client: MockClient((_) async => throw http.ClientException('offline')),
    );
    await expectLater(api.getStats(), failsWith('Nu am putut contacta'));
  });
}
