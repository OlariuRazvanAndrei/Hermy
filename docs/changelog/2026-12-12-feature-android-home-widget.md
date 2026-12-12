## 2026-12-12 – Android home screen widget

Adds a 4x2 home screen widget with the mascot (picture follows the mood from `/stats`), today's screen time and goals done today (`done/total`). Tapping it opens the app.

- Dart: `lib/services/home_widget_service.dart` saves the values with the `home_widget` package; `main.dart` calls it after every `getStats` that follows a data change (check-in, goal edit).
- Android: `HermesWidgetProvider.kt`, `res/layout/hermes_widget.xml`, `res/xml/hermes_widget_info.xml`, a `<receiver>` in `AndroidManifest.xml`, and the 5 mood pictures copied to `res/drawable-nodpi/widget_mascot_*.webp`.
- No backend change.

**De știut**
- Add it from the launcher: long press the home screen → Widgets → Hermes.
- If a mascot picture in `lib/assets/mascot/` is replaced, copy it to `res/drawable-nodpi/widget_mascot_<mood>.webp` too (native code can't read Flutter assets).
- The widget refreshes when the app updates stats (and every 30 min by Android's own timer, which only redraws the last saved values). Not tested on a device yet.
