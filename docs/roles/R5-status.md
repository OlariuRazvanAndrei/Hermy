# Status Rolul 5 (Răzvan)

Fișier de predare între sesiuni și agenți (Claude, Antigravity). Actualizat la finalul fiecărui task.
Ultima actualizare: 2026-12-12 16:30.

## Gata (toate în `dev`)
- #17 Scheletul Flutter (PR #33)
- #18 Screen time pe Android (PR #34)
  - Decizii: baseline = primele 6 zile cu date fără azi (ora României); timp recâștigat = „azi, până acum”; citire cu `queryEvents`; zi fără date = necunoscut; prima zi incompletă nu se trimite; launcherul e recunoscut după numele pachetului.
- #19 Integrare + date demo + „Check-in acum” (închis): PR #35 (mod demo, `demo_data.dart`, long press pe mascotă), PR #37 (`HttpApiService` + `docs/api-contract.md`), PR #44 (integrare cu backend-ul real prin `--dart-define=API_URL=...`, cold start „Se trezește serverul…”, erori prietenoase, upload screen time, cache nudge-uri), PR #45 (`scripts/seed_demo.py`). Testat pe telefon în mod demo și cu backend real (persistența în Supabase).
- #31 Nudge-uri la limită (PR #41): reguli 80% / 100%, `NotificationService` comun (folosit și de R2 la notificarea zilnică), long press pe limita Instagram în demo, `workmanager` la 15 min (oprit în demo).
- #12 Deploy backend pe Render (PR #42): https://hermes-api-ijen.onrender.com
- #47 APK-uri de release (PR #50): pre-release `v0.1-hackathon` cu `hermes-demo.apk` și `hermes-live.apk`.
- #48 CI backend (PR #51): `backend-ci.yml` (pytest pe `backend/**`). CI Flutter (PR #40): `flutter-ci.yml` (analyze + test pe `app/**`).
- Teste de UI + screenshot-uri (PR #54): 13 teste în `app/test/screens/`, golden tests sărite în CI, imagini în `docs/screenshots/`.
- Documentație: scenariu demo `docs/demo-script.md` (PR #36, încă marcat DRAFT), `docs/video-backup.md`, README cu rolurile echipei și secțiunea Demo (PR #49).

## Infrastructură (cum e configurată acum)
- **Render** (serviciul `hermes-api`): plan free, Frankfurt, Python 3.12.8, rootDir `backend`, auto-deploy din `dev`, health check `/health`. Creat manual din dashboard; `render.yaml` e doar referință (NU se aplică ca Blueprint). Environment: `PYTHON_VERSION`, `SUPABASE_URL`, `SUPABASE_KEY` (cheia secret), `DEMO_USER_ID=hermes-demo`. Pe planul free serviciul adoarme după ~15 min: înainte de demo, deschide `/health`.
- **Supabase**: proiectul lui Alex (R3), schema din `backend/supabase/schema.sql` rulată. Render scrie pe user-ul `hermes-demo`; Alex testează local pe `demo-user` (date separate, aceeași bază).
- **Moduri de rulare a aplicației**: fără flag = mock; `--dart-define=DEMO=true` = date demo offline (de folosit la pitch); `--dart-define=API_URL=https://hermes-api-ijen.onrender.com` = backend real (telefonul urcă screen time-ul real, deci cifrele demo se schimbă).
- **Date demo pe backend**: `python scripts/seed_demo.py --reset` (doar pentru user-ul `hermes-demo`).
- **Board**: workflow-uri auto-add, closed/merged → Done, reopened → In Progress; un PR cu „Closes #N” mută singur cardul.

## În lucru
- #20 Pitch (eu): de verificat `docs/demo-script.md` după UI-ul nou din PR #53 (mascota Hermi desenată, chat nou, onboarding) și de scos nota DRAFT; video de backup; slide-uri; QR spre APK (repo privat → APK pe Drive public); repetiție.

## Urmează
- Widget Android pe ecranul principal: pornește doar după ce Darius confirmă că a terminat cu `pubspec.yaml` și `AndroidManifest.xml` (ating doar: dependența `home_widget`, un receiver în manifest, fișiere noi în `android/`, `home_widget_service.dart`, un apel în `getStats()`).
- Când intră `/chat` (#15, Bogdan): `AI_API_KEY` se pune manual în Environment pe Render.
- Mic: detaliu la apăsarea pe golurile de tip limită („42 din 60 min azi · respectat de N zile”).
- Opțional: screenshot manual pentru Chat (în golden-ul generat, chip-ul „Check-in” apare ca bară, din cauza fontului de test).

## Probleme deschise
- `/chat` lipsește încă din backend (R4): în aplicație, tab-ul Chat cu backend real afișează un mesaj prietenos.
- Golden tests: diferențe de randare Windows vs Linux, de aceea sunt sărite în CI; se regenerează local.
- `flutter` în sandbox-ul agenților se blochează: analyze/test se rulează cu `--no-pub`.
- Android 16: comutatorul Usage access poate fi blocat → App info → ⋮ → Allow restricted settings.
- Antigravity: la o conversație nouă pe `hermes-hackathon`, întâi se bifează „Work in a New Worktree”, apoi se alege branch-ul (altfel face checkout în folderul principal).
