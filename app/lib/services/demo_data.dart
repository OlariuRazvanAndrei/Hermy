import '../models/chat_message.dart';
import '../models/checkin.dart';
import '../models/goal.dart';
import '../models/mascot_state.dart';
import '../models/screen_time_entry.dart';
import 'screen_time_service.dart' show romaniaDay;

/// Everything the mock [ApiService] keeps in memory.
class MockData {
  final List<Goal> goals;
  final List<Checkin> checkins;
  final List<ScreenTimeEntry> screenTime;
  final List<ChatMessage> chat;

  MockData({
    required List<Goal> goals,
    required List<Checkin> checkins,
    required List<ScreenTimeEntry> screenTime,
    required List<ChatMessage> chat,
  })  : goals = List.of(goals),
        checkins = List.of(checkins),
        screenTime = List.of(screenTime),
        chat = List.of(chat);
}

const _instagram = 'com.instagram.android';
const _tiktok = 'com.zhiliaoapp.musically';
const _youtube = 'com.google.android.youtube';
const _whatsapp = 'com.whatsapp';
const _chrome = 'com.android.chrome';

const _labels = <String, String>{
  _instagram: 'Instagram',
  _tiktok: 'TikTok',
  _youtube: 'YouTube',
  _whatsapp: 'WhatsApp',
  _chrome: 'Chrome',
};

/// Total screen time per day, oldest first (index 0 = 13 days ago, last = today).
/// The first 6 days are the baseline: (310+295+305+290+300+300) / 6 = 300 min = 5h.
/// After that the time goes down step by step, to 3h today (120 min reclaimed).
const _dailyTotals = <int>[
  310, 295, 305, 290, 300, 300, // baseline
  285, 270, 255, 235, 220, 205, 190, 180,
];

/// Instagram minutes per day, same order. Over 60 at the start, under the
/// limit for the last 4 days (the limit streak is 4).
const _instagramMinutes = <int>[
  95, 90, 100, 85, 92, 88, //
  80, 75, 70, 66, 58, 52, 48, 42,
];

/// One check-in: done?, note, mascot reply. Keys are "days ago".
typedef _Entry = (bool, String?, String?);

/// Gym: done on 10 of 14 days (~70%). Done today, streak 3 days.
const _gym = <int, _Entry>{
  13: (true, 'Prima sesiune, piept și triceps', 'Un început bun. Continuă așa!'),
  12: (true, null, null),
  11: (false, 'Am avut ore până seara', 'Se întâmplă. Mâine o luăm de la capăt.'),
  10: (true, 'Picioare, greu dar bine', null),
  9: (true, null, null),
  8: (false, 'Obosit după examen', null),
  7: (true, 'Spate + biceps', 'Trei sesiuni într-o săptămână, bravo!'),
  6: (false, 'A plouat și am rămas acasă', null),
  5: (true, null, null),
  4: (true, 'Cardio 30 min și stretching', null),
  3: (false, 'Am uitat sacul acasă', 'Nicio problemă, mâine ai încă o șansă.'),
  2: (true, 'Am mers cu Andrei', 'Mai bine în doi. Super!'),
  1: (true, null, null),
  0: (true, 'Dimineață, înainte de curs', 'Telefonul a rămas în vestiar. Asta e câștig.'),
};

/// Reading: done on 10 of 13 past days (~80%). Current streak: 5 days
/// (1..5 days ago). Today is still open, so the live check-in has something to do.
const _reading = <int, _Entry>{
  13: (false, 'Am ieșit cu prietenii', null),
  12: (true, null, null),
  11: (true, 'Încă 20 de pagini', null),
  10: (false, 'Am adormit devreme', 'Somnul contează și el. Azi recuperăm.'),
  9: (true, null, null),
  8: (true, 'Capitolul despre obiceiuri', null),
  7: (true, null, 'Trei seri la rând cu o carte în loc de feed. Frumos!'),
  6: (false, 'Nu mi-a ieșit timpul', null),
  5: (true, 'Am terminat un capitol', null),
  4: (true, null, null),
  3: (true, '30 de minute, nu mi-a venit să mă opresc', 'Cartea bate feed-ul. Din nou.'),
  2: (true, null, null),
  1: (true, 'Citit în pat, fără telefon', 'Cinci seri la rând! Ține-o tot așa.'),
};

/// 14 days of simulated history, relative to today in Romania. Pure function
/// of [now], so it can be tested with any date.
///
/// Rules from AGENTS.md hold here too: the baseline is the mean of the first 6
/// days with data (today excluded), and "time reclaimed" (measured) and "time
/// invested" (declared) are separate numbers that are never added together.
MockData buildDemoData(DateTime now) {
  final today = romaniaDay(now);
  DateTime ago(int n) => DateTime(today.year, today.month, today.day - n);
  final start = ago(13);

  final goals = [
    Goal(
      id: '1',
      userId: 'demo-user',
      title: 'Sală',
      type: GoalType.activity,
      minutes: 60,
      target: 16, // 10 done / 16 = 62%
      unit: 'sesiuni',
      startDate: start,
    ),
    Goal(
      id: '2',
      userId: 'demo-user',
      title: 'Citit',
      type: GoalType.activity,
      minutes: 20,
      target: 25, // 10 done / 25 = 40% (44% after today's check-in)
      unit: 'zile',
      startDate: start,
    ),
    Goal(
      id: '3',
      userId: 'demo-user',
      title: 'Max 60 min Instagram',
      type: GoalType.screenLimit,
      minutes: 60,
      app: _instagram,
      target: 7,
      unit: 'zile',
      startDate: start,
    ),
  ];

  // Screen time: Instagram is fixed, the rest of each day is split between the
  // other apps. The parts always add up to the day's total.
  final screenTime = <ScreenTimeEntry>[];
  for (var i = 0; i < _dailyTotals.length; i++) {
    final date = ago(_dailyTotals.length - 1 - i);
    final instagram = _instagramMinutes[i];
    final rest = _dailyTotals[i] - instagram;
    final tiktok = (rest * 0.30).round();
    final youtube = (rest * 0.30).round();
    final whatsapp = (rest * 0.20).round();
    final chrome = rest - tiktok - youtube - whatsapp;
    final perApp = {
      _instagram: instagram,
      _tiktok: tiktok,
      _youtube: youtube,
      _whatsapp: whatsapp,
      _chrome: chrome,
    };
    perApp.forEach((app, minutes) {
      screenTime.add(ScreenTimeEntry(
        userId: 'demo-user',
        date: date,
        app: app,
        minutes: minutes,
        appLabel: _labels[app],
      ));
    });
  }

  var nextId = 11;
  final checkins = <Checkin>[];
  void addAll(String goalId, Map<int, _Entry> entries) {
    entries.forEach((daysAgo, e) {
      checkins.add(Checkin(
        id: '${nextId++}',
        goalId: goalId,
        date: ago(daysAgo),
        done: e.$1,
        note: e.$2,
        aiReply: e.$3,
      ));
    });
  }

  addAll('1', _gym);
  addAll('2', _reading);

  final reclaimed = _dailyTotals.take(6).reduce((a, b) => a + b) ~/ 6 -
      _dailyTotals.last;
  final chat = [
    ChatMessage(
      fromUser: false,
      text: 'Salut! Azi ai stat cu $reclaimed de minute mai puțin pe telefon '
          'decât de obicei. Ce faci cu timpul ăsta?',
      sentAt: now.subtract(const Duration(minutes: 40)),
      mascotState: MascotState.excited,
    ),
    ChatMessage(
      fromUser: true,
      text: 'Am fost la sală dimineață, diseară citesc',
      sentAt: now.subtract(const Duration(minutes: 38)),
    ),
    ChatMessage(
      fromUser: false,
      text: 'Perfect! Sala e deja bifată. Spune-mi când termini și cartea.',
      sentAt: now.subtract(const Duration(minutes: 38)),
      mascotState: MascotState.happy,
    ),
  ];

  return MockData(
    goals: goals,
    checkins: checkins,
    screenTime: screenTime,
    chat: chat,
  );
}
