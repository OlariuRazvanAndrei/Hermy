# Status Rolul 5 (Răzvan)

Fișier de predare între Claude Code și Antigravity. Actualizat la finalul fiecărui task.

## Gata
- #17 Scheletul Flutter (PR #33, pe `dev`)
- #18 Screen time pe Android (PR #34, pe `dev`)
  - Decizii: baseline = primele 6 zile cu date fără azi (ora României); timp recâștigat = „azi, până acum”; citire cu `queryEvents`, nu `queryUsageStats`; zi fără date = necunoscut (recâștigat 0, seria nu crește și nu se rupe); prima zi incompletă nu se trimite; launcherul e recunoscut după numele pachetului.
  - Implementat: `PACKAGE_USAGE_STATS` + `<queries>`, `screen_time_service.dart` (`sync()` la pornire/revenire/refresh), `usage_access_view.dart`, `screen_time_screen.dart` (total + recâștigat, limite, top 5, ultimele 7 zile), mock `ApiService` cu baseline și serie la limite (primul upload real șterge datele simulate).
  - Rămas de verificat manual pe telefon: permisiunea Usage access în Setări, dispariția bannerului „Date demo” după acordare, comparare cifre cu Digital Wellbeing și verificarea că launcherul nu apare în top 5 (altfel `_otherLaunchers`).
- #19 (partea fără backend): mod demo + date de demo + „Check-in acum” (PR #35, pe `dev`)
  - `config.dart` (`kDemoMode` cu `--dart-define=DEMO=true`, `kHiddenToolsEnabled`), `demo_data.dart` (14 zile ora României: baseline 5h → 3h azi / 2h recâștigate; Sală 62% bifat; Citit 40% → 44% nebifat, serie 5; Max 60 min Instagram respectat), eticheta `Date demo`, long press pe mascotă → `Check-in acum`, `mascotMoodFor` (`happy` → `excited`), check-in din chat prin `addCheckin`, fix trecere peste miezul nopții. Teste 29/29.
- Documentație prezentare (branch `docs/demo-script`): scenariu demo live (`docs/demo-script.md`) și ghid video de backup (`docs/video-backup.md`).

## În lucru
- Script seed date demo, branch `feature/seed-demo`: `scripts/seed_demo.py` (Python 3 stdlib, `--base-url`, `--reset`, timeout 60 s cold start, doar prin API `/goals`, `/checkin`, `/screen-time`, `/stats`) + `scripts/README.md`. Testat local pe backend în memorie (`localhost:8000`): mascotă `happy`, 2h recâștigate (baseline 5h → 3h azi), Sală 62%, Citit 40%, Max 60 min Instagram 70% (42/60 min).
- #12 deploy Render, branch `feature/deploy`: backend live la `https://hermes-api-ijen.onrender.com` (Frankfurt, Python `3.12.8`, creat manual din dashboard), `render.yaml` ca referință, verificare locală (`pytest` 15/15 + `/health`), documentație în `backend/README.md` și `docs/api-contract.md`.
- #31 Nudge-uri la limită, branch `feature/nudges`: etapele A–D gata (`nudge_rules.dart`, `notification_service.dart` cu canal `nudges` + `POST_NOTIFICATIONS` + `shared_preferences`, long press pe cardul limitei în `screen_time_screen.dart` + evaluare la `sync()`, `nudge_background_service.dart` cu `workmanager 0.10.10` la 15 min + cache local goluri la `getGoals()`). `flutter analyze --no-pub` 0 erori, `flutter test --no-pub` 49/49, `flutter build apk --debug` reușit (doar avertisment KGP inofensiv la `workmanager_android`). Rămas de verificat manual pe telefon: popup `POST_NOTIFICATIONS` pe Android 13+, long press pe limită în demo și rularea periodică în fundal la 15 min.
- #19 Pregătirea integrării, branch `feature/real-api`, PR #37: `HttpApiService` aliniat cu `ApiService`, `isSimulated`/`screenTimeIsSimulated`, `docs/api-contract.md`, teste 35/35; neconectat până e gata backend-ul R3
- CI Flutter, branch `ci/flutter`: `.github/workflows/flutter-ci.yml` (`pub get` → `analyze` → `test`, Flutter `3.50.3` stable), badge + secțiune CI în `app/README.md`, checklist actualizat în `.claude/agents/reviewer.md`

## Urmează
- Integrare `ApiService` cu backend-ul real (când e gata R3): la integrare, `Date demo` de pe Acasă trebuie legat de `useMockData`
- Verificare manuală pe telefon a permisiunii Usage access (#18) și a modului `--dart-define=DEMO=true` (#19)
- Pitch (Google Doc), înregistrarea efectivă a `demo-backup.mp4`, rulare `scripts/seed_demo.py --reset` pe Render înainte de demo

## Probleme deschise
- De anunțat R3: `/stats` trebuie să aplice aceleași reguli (baseline pe primele 6 zile cu date, fără azi; ora României; `today_minutes: null` când nu sunt date pentru azi)
- `flutter` în sandbox se blochează (cache-ul SDK e în afara workspace-ului); analyze/test se rulează cu `--no-pub`, în afara sandbox-ului
- Android 16: comutatorul Usage access poate fi blocat → App info → ⋮ → Allow restricted settings
