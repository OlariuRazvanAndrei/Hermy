import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hermes_app/models/mascot_state.dart';
import 'package:hermes_app/widgets/mascot_view.dart';

void main() {
  String shown(WidgetTester tester) {
    final image = tester.widget<Image>(
        find.descendant(of: find.byType(MascotView), matching: find.byType(Image)));
    return (image.image as AssetImage).assetName;
  }

  test('every picture the mascot can show exists', () {
    for (final asset in kMascotAssets) {
      expect(File(asset).existsSync(), isTrue, reason: asset);
    }
    for (final state in MascotState.values) {
      for (final expression in MascotExpression.values) {
        for (final blink in [false, true]) {
          for (final mouthOpen in [false, true]) {
            final asset =
                mascotAsset(state, expression, blink: blink, mouthOpen: mouthOpen);
            expect(kMascotAssets, contains(asset));
          }
        }
      }
    }
  });

  test('moods, blinks and reactions pick the right picture', () {
    const folder = 'lib/assets/mascot';
    expect(mascotAsset(MascotState.happy, MascotExpression.normal), '$folder/happy.webp');
    expect(mascotAsset(MascotState.sad, MascotExpression.normal, blink: true),
        '$folder/sad_blink.webp');
    expect(mascotAsset(MascotState.sad, MascotExpression.poked), '$folder/tapped.webp');
    expect(mascotAsset(MascotState.happy, MascotExpression.shy), '$folder/shy.webp');
    expect(mascotAsset(MascotState.neutral, MascotExpression.thinking),
        '$folder/thinking.webp');
    // The backend's mood stays visible: a sad mascot doesn't look cheerful
    // just because the user is typing.
    expect(mascotAsset(MascotState.sad, MascotExpression.listening), '$folder/sad.webp');
    expect(mascotAsset(MascotState.neutral, MascotExpression.talking, mouthOpen: true),
        '$folder/talking.webp');
    expect(mascotAsset(MascotState.excited, MascotExpression.talking, mouthOpen: true),
        '$folder/excited.webp');
  });

  testWidgets('every state and expression animates without errors', (tester) async {
    for (final state in MascotState.values) {
      for (final expression in MascotExpression.values) {
        await tester.pumpWidget(MaterialApp(
          home: MascotView(state: state, expression: expression, message: 'Salut'),
        ));
        // Let the idle loop run through breathing, blinking and extras.
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 500));
        }
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('a tap makes it giggle and still calls onTap', (tester) async {
    var taps = 0;
    await tester.pumpWidget(MaterialApp(
      home: MascotView(state: MascotState.neutral, onTap: () => taps++),
    ));
    await tester.tap(find.byType(MascotView));
    await tester.pump(const Duration(milliseconds: 100));
    expect(shown(tester), endsWith('/tapped.webp'));
    expect(taps, 1);
    await tester.pump(const Duration(seconds: 1));
    expect(shown(tester), isNot(endsWith('/tapped.webp')));
  });

  testWidgets('a new message makes it talk for a moment', (tester) async {
    Future<void> show(int speech) => tester.pumpWidget(MaterialApp(
          home: MascotView(state: MascotState.neutral, speech: speech),
        ));
    await show(0);
    final frames = <String>{};
    await show(1);
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 90));
      frames.add(shown(tester));
    }
    expect(frames, containsAll(['lib/assets/mascot/talking.webp', 'lib/assets/mascot/neutral.webp']));
    await tester.pump(const Duration(seconds: 2));
    expect(shown(tester), isNot(endsWith('/talking.webp')));
  });

  testWidgets('screen readers hear the state in Romanian', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: MascotView(state: MascotState.sleepy, animated: false),
    ));
    expect(find.bySemanticsLabel('Mascota: adormită'), findsOneWidget);
  });

  testWidgets('gloomy moods are shown greyer (#28)', (tester) async {
    Future<int> filters(MascotState state) async {
      await tester.pumpWidget(MaterialApp(
        home: MascotView(state: state, animated: false),
      ));
      return find.byType(ColorFiltered).evaluate().length;
    }

    expect(await filters(MascotState.happy), 0);
    expect(await filters(MascotState.sad), 1);
    expect(await filters(MascotState.sleepy), 1);
  });
}
