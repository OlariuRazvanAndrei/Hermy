# app/ – Flutter (Android)

## Structură
```
lib/
  main.dart
  models/      Goal, Checkin, ScreenTimeEntry (identice cu tabelele din Supabase)
  services/    api_service.dart (TOATE apelurile la backend), notifications, screen_time
  screens/     un fișier per ecran
  widgets/     componente refolosibile (ex: MascotView, ProgressBar)
  assets/mascot/  imaginile mascotei (WebP, 512×512, aliniate); mișcarea e în widgets/mascot_view.dart
```

## Reguli
- Ecranele nu fac apeluri HTTP direct: totul trece prin `services/api_service.dart`.
  Până e gata backend-ul, `ApiService` întoarce date simulate; la integrare se schimbă
  doar interiorul funcțiilor, nu semnăturile lor.
- Nu schimba semnăturile din `ApiService` fără să anunți echipa (le folosesc toți).
- Pentru fiecare acțiune a mascotei există și varianta manuală în UI (vezi regula 1 din AGENTS.md-ul principal).
- Pachete preferate: `http`, `flutter_local_notifications`, `usage_stats` (screen time),
  `supabase_flutter` (login). Nu adăuga pachete grele fără motiv.
- State management: simplu (`setState` / `ChangeNotifier`). Fără arhitecturi complicate.
- Testează pe telefon fizic prin USB, nu pe emulator.

## Comenzi
- `flutter pub get` · `flutter run` · `flutter analyze` (fără erori înainte de PR)
