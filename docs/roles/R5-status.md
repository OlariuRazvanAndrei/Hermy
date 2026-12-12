# Status Rolul 5 (Răzvan)

Fișier de predare între Claude Code și Antigravity. Actualizat la finalul fiecărui task.

## Gata
- #17 Scheletul Flutter (PR #33, pe `dev`)

## În lucru
- #18 Screen time pe Android, branch `feature/screen-time`
  - Decizii: baseline = primele 6 zile cu date fără azi (ora României); timp recâștigat = „azi, până acum”;
    „fără TikTok după 22” scos din MVP; citire cu queryEvents, nu queryUsageStats.
  - Stare: **cod scris, necomis, netestat pe telefon.**
  - Făcut:
    - manifest: `PACKAGE_USAGE_STATS` + `<queries>` MAIN/LAUNCHER
    - `app/lib/services/screen_time_service.dart`: acces, citire, agregare pe zile, `sync()` la pornire / revenire / refresh
    - `app/lib/widgets/usage_access_view.dart`: ecranul de permisiune („Nu acum” → banner „Date demo”)
    - `app/lib/screens/screen_time_screen.dart`: total + recâștigat, limite, top 5, ultimele 7 zile
    - mock-ul din `ApiService`: baseline și serie la limite calculate din date; primul upload real șterge datele simulate. Semnături neschimbate.
  - Reguli alese la implementare: zi fără date = necunoscut (recâștigat 0, seria nu crește și nu se rupe);
    prima zi incompletă nu se trimite; launcherul e recunoscut după numele pachetului.
  - Testat automat: `flutter analyze` fără probleme, `flutter test` 12/12 (agregare, miezul nopții și
    schimbarea orei, permisiune → demo → date reale cu Android simulat, fără buclă de sync).
  - Netestat: build APK, permisiunea și citirea reală pe telefon.
  - Rămas de făcut:
    - [ ] `flutter run` pe telefon: aplicația apare în Setări → Usage access
    - [ ] după acordarea accesului și revenire, „Date demo” dispare singur
    - [ ] cifrele de azi comparate cu Digital Wellbeing; launcherul nu apare în top 5 (altfel: `_otherLaunchers`)
    - [ ] commit, PR spre `dev`

- #19 (partea fără backend): mod demo + date de demo + „Check-in acum”, branch `feature/demo-tools`
  - Stare: **cod scris, analyze + test OK (29/29), necomis.**
  - `app/lib/config.dart`: `kDemoMode` (`--dart-define=DEMO=true`, implicit false) și `kHiddenToolsEnabled` (demo sau debug).
  - `app/lib/services/demo_data.dart`: 14 zile relative la azi (ora României). Baseline 5h (primele 6 zile), scade la 3h azi
    (recâștigat 2h). Goluri: Sală (60 min, ~70%, bifat azi), Citit (20 min, ~80%, serie 5, azi nebifat),
    Max 60 min Instagram (depășit la început, respectat ultimele 4 zile). Note + ai_reply în română.
  - `ApiService`: în demo folosește datele de mai sus; `uploadScreenTime` nu face nimic; `ScreenTimeService.sync()`
    întoarce `unsupported` fără să ceară permisiunea. Semnături existente neschimbate; adăugate doar getterele
    `isSimulated`, `screenTimeIsSimulated` și constructorul `ApiService.create` (pentru teste).
  - Mock-ul calculează acum serii reale (serie la activități, serie generală în loc de `4` fix, progres pe ultimele 7 zile).
  - Long press pe mascota din Acasă → tab Chat + mesaj „Check-in acum” (doar demo/debug, vibrație ușoară).
    Mock-ul răspunde cu golurile încă nebifate azi.
  - Eticheta „Date demo” (`widgets/demo_label.dart`) pe Acasă (cât timp e mock) și Screen time (cât timp nu sunt date reale).
  - Procent la goluri activity = check-in-uri done de la `startDate` / `target` (ca în `docs/api-contract.md`, aflat pe `feature/real-api`).
    Demo: Sală target 16 → 62%, Citit target 25 → 40% (44% după check-in-ul de azi).
  - Teste: `app/test/demo_mode_test.dart` (29/29 în total, inclusiv cazurile după miezul nopții și trecerea peste miezul nopții).
  - Fix trecere peste miezul nopții + fus orar: `ApiService` regenerează automat datele de demo dacă se schimbă ziua României (`_refreshDemoIfDayChanged`), deci aplicația rămasă deschisă / hot-reloaded peste 00:00 nu pierde bifarea de azi pentru „Sală”; `GoalsScreen` trimite `romaniaDay(DateTime.now())` la check-in manual; `_legacyMockData` folosește și el `romaniaDay`.
  - Starea mascotei (`mascotMoodFor` în `api_service.dart`, folosit de `getStats`): sleepy (după 23:00 fără nimic bifat) → excited
    (toate activity bifate + limite respectate) → happy (cel puțin una bifată) → sad (nimic bifat, peste baseline) → neutral.
    Demo la pornire = happy, după „Citit” = excited, imediat pe Acasă (reload prin `dataVersion`).
  - Check-in-ul din chat (mock) întreabă pe rând golurile nebifate și, la „da”/„nu”, apelează `addCheckin` (ca butonul din Goluri).
  - [ ] de verificat pe telefon cu `--dart-define=DEMO=true`; commit, PR spre `dev`

- #19 Pregătirea integrării, branch `feature/real-api` (worktree `hermes-real-api`), comis; PR abia după merge-ul `feature/demo-tools`
  - `app/lib/services/http_api_service.dart`: aceleași metode ca `ApiService`, prin HTTP. **Neconectat** în aplicație.
  - `docs/api-contract.md`: contractul JSON pentru R3/R4. Testat doar cu server simulat, nu cu backend real.
  - Decizie: `percent` la `activity` = check-in-uri făcute / `target`, de la `start_date` (ca în contract).
    Mock-ul din `feature/demo-tools` numără doar ultimele 7 zile: de aliniat.
  - Rămas: confirmarea cu R3/R4 a `GET /checkin`, `GET /chat`, `GET /screen-time` și a autentificării;
    comutarea după merge-ul `feature/demo-tools` (care adaugă în `ApiService` și `isSimulated`, `screenTimeIsSimulated`)

## Urmează
- Integrare `ApiService` cu backend-ul real (când e gata R3): la integrare, `Date demo` de pe Acasă trebuie legat de `useMockData`
- Pitch (Google Doc), video de backup, script Python pentru date demo în Supabase

## Probleme deschise
- De anunțat R3: `/stats` trebuie să aplice aceleași reguli (baseline pe primele 6 zile cu date, fără azi; ora României;
  `today_minutes: null` când nu sunt date pentru azi)
- `flutter` în sandbox se blochează (cache-ul SDK e în afara workspace-ului); analyze/test se rulează cu `--no-pub`, în afara sandbox-ului
- `docs/plan.md:19` încă pomenește „fără TikTok după 22”
- Android 16: comutatorul Usage access poate fi blocat → App info → ⋮ → Allow restricted settings
