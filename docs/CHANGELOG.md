# Changelog

O intrare scurtă pentru fiecare PR, cele mai noi sus. Format:
`## AAAA-LL-ZZ – titlu (PR #, issue #)` → ce s-a schimbat → **De știut** pentru ceilalți.

## 2026-12-12 – Mascota vie, chat, notificare zilnică, login + onboarding (branch feature/mascot-chat-onboarding, R2: #4, #5, #6, #7, #28)
- **Mascota** (`mascot_painter.dart`, `mascot_view.dart`): personaj original desenat în cod, 5 stări cu culori și extra-uri proprii (steluțe, lacrimă, „z”), respiră, clipește, sare la schimbarea stării și la tap, se uită la tastatură / se gândește în chat. `MascotView` păstrează semnătura veche.
- **Chat:** mascota sus, puncte animate cât scrie, butoane rapide `Da` / `Nu` / `Check-in`, listă inversată (ultimul mesaj mereu vizibil), setări (notificare, temă, ieșire din cont) din iconița de sus.
- **Notificare zilnică** (`daily_checkin_service.dart`): 7 zile programate înainte, ora din setări (implicit 20:00 RO), alt mesaj în fiecare zi, sare ziua de azi dacă totul e bifat; tap → Chat + check-in.
- **Login + onboarding:** `auth_service.dart` (Supabase, email + parolă, erori în română), `login_screen.dart`, `onboarding_screen.dart` (3 pagini), `AppGate` în `main.dart`. Userul nou ajunge pe Goluri.
- **Redesign simplu:** `theme.dart` (paletă, fontul mascotei Bricolage Grotesque în `assets/fonts/`, butoane-pastilă, fără umbre), `MascotHabitat` (cerul = starea mascotei) în Chat, Login și Onboarding. Onboarding pagina 2: userul alege o zi („5h de scroll” / „o zi normală” / „goluri bifate”) și vede mascota reacționând; pagina 3: ora e cifra mare pe care o atingi.
- **Design system zi + noapte** (`theme.dart`): tokens (`HermesTokens` cu variantă light/dark, `HermesSpace`, `HermesRadius`, `HermesMotion`), paletă crem / indigo / mentă / lavandă, `darkTheme` + alegerea temei salvată (`appearance_service.dart`). Chat, Login și Onboarding pe `HabitatScaffold` (cerul sus, foaia crem peste el). Login cu etichete vizibile (nu doar placeholder).
- **Laborator de test** (`main_playground.dart`, `playground_screen.dart`): `flutter run -t lib/main_playground.dart` → stări/expresii mascotă, temă, login cu conturi de test (`FakeAccounts`), onboarding, chat, notificarea acum / peste 1 minut.
- Teste: 73/73 (24 noi), `flutter analyze` 0 probleme.
- **De știut:**
  - Toți: tema nouă (`buildHermesTheme()` + `darkTheme` în `main.dart`) schimbă aspectul și pe Acasă / Goluri / Screen time (fundal crem, carduri albe cu umbră lavandă discretă, titluri cu fontul mascotei, temă de noapte), fără să le ating codul. Dacă aveți culori fixe (ex. `Colors.black`), pe tema de noapte nu se mai văd: folosiți `HermesTokens.of(context)` sau `Theme.of(context).colorScheme`. `HermesColors.mossInk` / `.action` / `.mintPaper` nu mai există (înlocuite de tokens).
  - R5: am adăugat în `notification_service.dart` (aditiv) `taps`, `launchPayload()`, `scheduleAt()`, `cancel()`; în `AndroidManifest.xml` `RECEIVE_BOOT_COMPLETED` + 2 receivere; `timezone` devine dependență directă. În `demo_mode_test.dart` mascota se caută după stare (`mascotIn(...)`), nu după emoji. La integrare: `HttpApiService(accessToken: () => AuthService.instance.accessToken)`. Conflict probabil cu `feature/integration` în `chat_screen.dart` (`build`): `_load`/`_deliver` nu le-am atins.
  - R3: pentru login aplicația are nevoie de `SUPABASE_URL` + cheia **publishable/anon** (nu `service_role`) prin `--dart-define`; recomand „Confirm email” oprit.
  - R4: numele mascotei e în `kMascotName` (`config.dart`, provizoriu „Hermi”). Chat-ul trimite „Check-in acum” (notificare / long press) și butoanele rapide `Check-in`, `Da`, `Nu` ca mesaje text normale la `POST /chat`: AI-ul trebuie să înceapă check-in-ul la ele.
  - `SUPABASE_PUBLISHABLE_KEY` nu e secret de backend, dar tot nu intră în cod sau în repo.

## 2026-12-12 – `.env` citit și din `backend/` (branch feature/env-loading)
- `backend/main.py` încarcă `backend/.env`, apoi `.env` din rădăcina repo-ului. Variabilele deja setate nu se suprascriu, deci `backend/.env` câștigă, iar pe Render contează doar **Environment** din dashboard.
- **De știut:** `.env` poate sta în oricare din cele două locuri; nimic de schimbat pe Render.

## 2026-12-12 – Deploy backend pe Render (branch feature/deploy, #12)
- Backend-ul este live pe Render la `https://hermes-api-ijen.onrender.com` (creat manual din dashboard: regiune Frankfurt, Python `3.12.8`, plan free, `rootDir: backend`, `branch: dev`, `healthCheckPath: /health`).
- `render.yaml` în rădăcina repo-ului păstrat ca referință (`region: frankfurt`, `PYTHON_VERSION: 3.12.8`, `DEMO_USER_ID=demo-user`, secrete cu `sync: false`).
- Secțiune „Deploy (Render)” în `backend/README.md` și URL-ul live în `docs/api-contract.md`.
- **De știut:** serviciul există deja în dashboard — NU aplicați `render.yaml` ca Blueprint (ar crea un al doilea serviciu). Cheile (`SUPABASE_URL`, `SUPABASE_KEY`, `AI_API_KEY`) se pun doar în **Environment** din dashboard, niciodată în repo. Planul free adoarme după ~15 min (prima cerere 30–60 s — apelați `/health` înainte de demo), iar fără chei Supabase datele în memorie se pierd la fiecare redeploy/restart.

## 2026-12-12 – Nudge-uri la limită (branch feature/nudges, #31)
- `nudge_rules.dart`: logică pură `evaluateNudges` (prag `≥80%` aproape, `≥100%` depășit, max 1/gol/prag/zi pe ora României, ore de liniște `23:00–08:00`, șabloane locale fără AI cu alternativă dintr-un gol `activity` nebifat azi sau „o plimbare”).
- `notification_service.dart` + `AndroidManifest.xml`: wrapper generic peste `flutter_local_notifications` (canal Android `nudges`, cerere `POST_NOTIFICATIONS` pe Android 13+) și persistență `alreadySent` în `shared_preferences`.
- `screen_time_screen.dart` & `screen_time_service.dart`: long press ascuns pe cardul unei limite (`kHiddenToolsEnabled`) pentru demo imediat (forțează pragul „aproape” pe datele demo 42/60 min) + evaluare automată la fiecare `sync()` reușit în afara modului demo.
- `nudge_background_service.dart`: task periodic la 15 min cu `workmanager` pe golurile salvate local la `getGoals()` (verificat cu `flutter build apk --debug`). Teste `49/49`, `flutter analyze` 0 erori.
- **De știut:** R2 poate refolosi `NotificationService.instance.show(title:, body:, id:, channelId:, channelName:)` pentru notificarea zilnică (#6). Dependențe noi în `app/pubspec.yaml`: `shared_preferences` (promovat din tranzitiv) și `workmanager`. Semnăturile `ApiService` rămân neschimbate.

## 2026-12-12 – CI Flutter cu GitHub Actions (branch ci/flutter)
- `.github/workflows/flutter-ci.yml`: rulează `flutter pub get`, `flutter analyze` și `flutter test` pe `ubuntu-latest` (Flutter `3.50.3` stable, cache, concurrency per branch) la PR spre `dev`/`main` și push pe `dev`, filtrat pe `app/**` și workflow.
- Badge CI și secțiune „CI” în `app/README.md`; adăugat „CI-ul e verde pe PR” la checklist-ul din `.claude/agents/reviewer.md`.
- **De știut:** nu necesită secrete (testele folosesc date mock/demo); verificați ca check-ul „Analyze & Test” să fie verde înainte de merge.

## 2026-12-12 – Scheletul backend-ului (branch feature/backend-skeleton, R3)
- FastAPI în `backend/`: `/goals` (CRUD), `/checkin` (GET + POST cu upsert pe zi), `/stats`, `/screen-time` (GET + POST cu upsert), `/health`. Exact după `docs/api-contract.md`.
- `/stats` portează regulile din mock-ul `ApiService` (serii, procente, baseline 6 zile, stările mascotei), deci aplicația vede aceleași cifre.
- `backend/supabase/schema.sql`: tabelele `goals`, `checkins`, `screen_time`. Fără `.env` backend-ul merge cu bază în memorie.
- 15 teste pytest.
- **De știut:** cele două endpoint-uri ⚠️ `GET /checkin` și `GET /screen-time` sunt implementate cum le propune contractul. `/chat` lipsește (R4): `ai_reply` e un text fix în `services/checkins.py`. `SUPABASE_KEY` e cheia `service_role`.

## 2026-12-12 – Stil de cod comun (branch docs/code-style)
- Secțiune nouă „Stil de cod” în `AGENTS.md`: denumiri, structura de foldere și reguli JSON pentru Dart/Flutter și Python/FastAPI.
- **De știut:** toți agenții o citesc automat (prin `CLAUDE.md`). Backend-ul folosește exact câmpurile `snake_case` din `docs/api-contract.md`.

## 2026-12-12 – HttpApiService aliniat cu ApiService (branch feature/real-api, #19)
- Adăugate getterele `isSimulated` (`false`) și `screenTimeIsSimulated` (`false`) în `HttpApiService`, identice ca semnătură cu `ApiService`.
- Verificate toate cele 11 metode publice de instanță față de `ApiService` și `docs/api-contract.md` (semnături identice) + test unitar (35/35 trecute).
- **De știut:** `HttpApiService` rămâne neconectat; semnăturile `ApiService` și contractul din `docs/api-contract.md` sunt neschimbate.

## 2026-12-12 – Scenariu demo, ghid video backup și curățenie status (branch docs/demo-script)
- `docs/demo-script.md`: scenariul live de 2–3 minute pas cu pas (cu datele reale din `demo_data.dart`), pregătire (`--dart-define=DEMO=true`, `Shift+R`), Plan B și 3 întrebări probabile de la juriu.
- `docs/video-backup.md`: lista de cadre (60–90 s) și instrucțiuni de filmare (`scrcpy` + înregistrare ecran Samsung).
- Curățenie: scos „fără TikTok după 22” din `docs/plan.md`; mutat #18 (PR #34) și #19 partea fără backend (PR #35) la „Gata” în `docs/roles/R5-status.md`.
- **De știut:** pentru repetiții și demo folosiți `flutter run --dart-define=DEMO=true` și `Shift+R` pentru reset; cadrele pentru clipul de rezervă sunt în `docs/video-backup.md`.

## 2026-12-12 – Mod demo, date demo, check-in ascuns (PR #35, #19)
- `--dart-define=DEMO=true`: date demo pe 14 zile, fără citirea telefonului și fără upload.
- Long press pe mascota de pe Acasă → check-in imediat (doar demo/debug). Eticheta „Date demo” cât datele sunt simulate.
- Starea mascotei din mock: happy → excited după ce sunt bifate toate golurile.
- `app/README.md` rescris: setup, telefon wireless, structură, mod demo, probleme cunoscute.
- Regula de documentație pentru toți agenții (`AGENTS.md`) + `docs/CHANGELOG.md`.
- Fix: în mod demo datele se reancorează pe ziua nouă (ora României) dacă aplicația trece peste miezul nopții; check-in-ul manual salvează data în ora României. Teste 29/29.
- **De știut:** R3 – `/stats` calculează seria (zile consecutive), procentul (de la `start_date` / target) și starea mascotei după regulile din `AGENTS.md`.

## 2026-12-12 – HttpApiService și contractul API (branch feature/real-api, #19)
- `HttpApiService`: aceleași metode ca `ApiService`, cu apeluri HTTP reale. Încă neconectat.
- `docs/api-contract.md`: request și răspuns JSON pentru fiecare endpoint.
- **De știut:** R3 construiește backend-ul exact după contract.

## 2026-12-12 – Screen time pe Android (PR #34, #18)
- Permisiunea Usage access, citire cu `queryEvents` pe 8 zile (ora României), ecranul Screen time, sync la pornire/revenire/refresh.
- **De știut:** pe Android 15+ → App info → ⋮ → Allow restricted settings. `screen_time` are `app_label`. R3: upsert pe (user_id, date, app), baseline = primele 6 zile cu date fără azi.

## 2026-12-12 – Scheletul Flutter (PR #33, #17)
- Proiectul Flutter, modelele, `ApiService` cu date simulate, navigarea cu 4 tab-uri, agenții `architect` și `reviewer`.
- **De știut:** Flutter 3.50.x, import `material_ui`, NDK 28.2.13676358, semnăturile din `ApiService` sunt înghețate.
