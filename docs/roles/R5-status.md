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
- #19 Pregătirea integrării (PR #37, pe `dev`): `HttpApiService` aliniat cu `ApiService`, `isSimulated`/`screenTimeIsSimulated`, `docs/api-contract.md`.
- CI Flutter (pe `dev`): `.github/workflows/flutter-ci.yml` (`pub get` → `analyze` → `test`, Flutter `3.50.3` stable), badge + secțiune CI în `app/README.md`, checklist actualizat în `.claude/agents/reviewer.md`.
- #31 Nudge-uri la limită (PR #41, pe `dev`): `nudge_rules.dart`, `notification_service.dart`, `nudge_background_service.dart` (`workmanager` la 15 min + cache local goluri), long press pe cardul limitei + evaluare la `sync()`.
- #12 Deploy Render (PR #42, pe `dev`): backend live la `https://hermes-api-ijen.onrender.com` (Frankfurt, Python `3.12.8`).
- Documentație prezentare (branch `docs/demo-script`): scenariu demo live (`docs/demo-script.md`) și ghid video de backup (`docs/video-backup.md`).
- APK-uri instalabile & GitHub pre-release `v0.1-hackathon` (branch `chore/release-apk`): `hermes-demo.apk` (49,1 MB) și `hermes-live.apk` (49,2 MB) publicate pe [Releases](https://github.com/OlariuRazvanAndrei/hermes-hackathon/releases/tag/v0.1-hackathon), `release/` în `.gitignore`, secțiune „APK pentru instalare” în `app/README.md`.

## În lucru
- Teste de UI & screenshot-uri golden, branch `test/screens` (PR #54): 13 teste noi în `app/test/screens/` (9 widget tests adaptate la noul UI cu mascotă desenată, chat și onboarding + 4 golden tests `412×915 dp` @2x cu tag `golden` și `skip` în CI, salvate în `app/test/goldens/` și copiate în `docs/screenshots/`), hook minim `ApiService.instanceOverride`/`now()`, `flutter analyze --no-pub` 0 erori, `flutter test --no-pub` 100/100 local (96 + 4 skipped în CI); documentat în `app/README.md` și `docs/CHANGELOG.md`.
- CI Backend, branch `ci/backend` (împins pe remote, fără PR încă): `.github/workflows/backend-ci.yml` (`pip install` → `python -m pytest -q`, Python `3.12`, cache `pip`, concurrency per branch, fără secrete; 15/15 teste local), badge + notă în `backend/README.md`, checklist actualizat în `.claude/agents/reviewer.md`.
- Script seed date demo, branch `feature/seed-demo`: `scripts/seed_demo.py` (Python 3 stdlib, `--base-url`, `--reset`, timeout 60 s cold start, doar prin API `/goals`, `/checkin`, `/screen-time`, `/stats`) + `scripts/README.md`. Testat local pe backend în memorie (`localhost:8000`): mascotă `happy`, 2h recâștigate (baseline 5h → 3h azi), Sală 62%, Citit 40%, Max 60 min Instagram 70% (42/60 min).
- #19 Integrare app ↔ backend real, branch `feature/integration` (împins pe remote, fără PR încă):
  - `config.dart`: `kApiUrl` (`--dart-define=API_URL=...`) și `kUseRealApi = kApiUrl.isNotEmpty && !kDemoMode` (`DEMO=true` are prioritate).
  - `api_service.dart` deleagă la `HttpApiService` când `kUseRealApi` (semnături publice și `dataVersion` neschimbate; `isSimulated` / `screenTimeIsSimulated` reflectă realitatea).
  - Cold start & erori: `HttpApiService` are timeout 60 s pe prima cerere / după ~14 min de inactivitate + `wakingUp` → `LoadingView` („Se trezește serverul…”); erori `ApiException` în română + `ErrorView` cu „Reîncearcă” pe toate ecranele.
  - Screen time & nudge-uri: `sync()` face `POST /screen-time` fără bucle; `HttpApiService.getGoals()` apelează `cacheGoalsForNudges`, cu fallback pe cache dacă serverul e offline.
  - Verificat: `flutter analyze --no-pub` 0 erori, `flutter test --no-pub` 63/63, verificat endpoint-urile live pe Render (`/health`, `/goals`, `/stats`, `/checkin`, `/screen-time` 200; `/chat` 404 așteptat până e gata R4).

## Urmează
- Verificare manuală pe telefon cu `--dart-define=API_URL=https://hermes-api-ijen.onrender.com` (cold start, upload screen time, goluri/check-in) și cu `--dart-define=DEMO=true` (#18, #19, #31)
- Deschidere PR `feature/integration` → `dev` după verificarea pe telefon
- Pitch (Google Doc), înregistrarea efectivă a `demo-backup.mp4`, rulare `scripts/seed_demo.py --reset` pe Render înainte de demo

## Probleme deschise
- `/chat` lipsește încă din backend (R4): aplicația afișează „Funcția nu e disponibilă încă pe server.” doar în tab-ul Chat
- Fără `SUPABASE_URL`/`SUPABASE_KEY` în Render Environment, datele din backend stau în memorie și se pierd la restart/adormire
- `flutter` în sandbox se blochează (cache-ul SDK e în afara workspace-ului); analyze/test se rulează cu `--no-pub`, în afara sandbox-ului
- Android 16: comutatorul Usage access poate fi blocat → App info → ⋮ → Allow restricted settings
