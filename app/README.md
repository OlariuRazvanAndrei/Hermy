# App (Flutter, Android)

[![Flutter CI](https://github.com/OlariuRazvanAndrei/hermes-hackathon/actions/workflows/flutter-ci.yml/badge.svg?branch=dev)](https://github.com/OlariuRazvanAndrei/hermes-hackathon/actions/workflows/flutter-ci.yml)

Ghid pentru oricine lucrează în `app/`. Regulile generale sunt în `../AGENTS.md` și `AGENTS.md`.

## Setup (o singură dată)
1. **Flutter 3.50.x** (verifică cu `flutter --version`). Cel mai simplu: extensia Flutter din VS Code → „Download SDK”.
2. **Android Studio** (pentru Android SDK). În SDK Manager → SDK Tools → bifează **Show Package Details**:
   - **NDK (Side by side) → doar 28.2.13676358** (fără el pică build-ul)
   - **Android SDK Command-line Tools (latest)**
3. `flutter doctor` → trebuie verde la **Flutter** și **Android toolchain** (Visual Studio nu contează).
4. Telefonul (vezi mai jos).

## Conectarea telefonului
- **Cu cablu:** Developer options → USB debugging → la conectare alegi „Transfer fișiere” și accepți „Permiți depanarea USB?”. La Samsung poate fi nevoie de driverul Samsung USB.
- **Fără cablu (recomandat, Android 11+), laptop și telefon pe același Wi-Fi:**
  1. Telefon: Opțiuni dezvoltator → Wireless debugging → Pair device with pairing code
  2. Laptop:
     ```powershell
     $adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
     & $adb pair IP:PORT_DE_PAIRING      # codul de 6 cifre de pe telefon
     & $adb connect IP:PORT_PRINCIPAL    # portul de pe ecranul principal Wireless debugging
     ```
  3. `flutter devices` → telefonul apare ca „(wireless)”. Data viitoare ajunge doar `adb connect`.

## Rulare
```bash
cd app
flutter pub get
flutter run                                                              # mock în memorie
flutter run --dart-define=API_URL=https://hermes-api-ijen.onrender.com   # backend real (Render)
flutter run --dart-define=DEMO=true                                      # mod demo (pentru prezentare)
```
În terminal: `r` = hot reload (păstrează starea), **`R` = hot restart** (repornește de la zero), `q` = stop.
Primul build durează câteva minute (Gradle). Rulează un singur `flutter run` odată.

## Structura
```
lib/
  main.dart            navigarea de jos: Acasă, Goluri, Chat, Screen time
  config.dart          kDemoMode (--dart-define=DEMO=true), kApiUrl (--dart-define=API_URL=...), kUseRealApi
  models/              Goal, Checkin, ScreenTimeEntry, MascotState, Stats, ChatMessage
                       = contractul cu backend-ul (cheile din toJson/fromJson)
  services/
    api_service.dart             SINGURUL loc prin care ecranele iau/trimit date (mock / demo / delegare la HttpApiService)
    http_api_service.dart        clientul HTTP real către FastAPI (cold start 60 s, erori în română, cache goluri)
    demo_data.dart               datele pentru modul demo (14 zile)
    screen_time_service.dart     citirea screen time-ului de pe telefon
    nudge_rules.dart             reguli pure pentru nudge-uri (80% / 100%, ore de liniște)
    notification_service.dart    wrapper generic flutter_local_notifications + alreadySent
    nudge_background_service.dart  task periodic la 15 min (workmanager) + cache local goluri
  screens/             un fișier per ecran
  widgets/             MascotView, StatCard, DemoLabel, UsageAccessView, LoadingView, ErrorView
  assets/mascot/       imaginile mascotei (de înregistrat în pubspec.yaml când există)
```

## Reguli pentru cod
- **Import:** `package:material_ui/material_ui.dart`, NU `package:flutter/material.dart` (schimbare din Flutter 3.50).
- **Ecranele nu fac HTTP direct.** Totul trece prin `ApiService`.
- **Semnăturile din `ApiService` sunt înghețate.** Cine le schimbă anunță echipa pe Discord.
- Metodele care modifică date cresc `dataVersion` → ecranele se reîncarcă singure.
- Pentru orice acțiune a mascotei/AI există și buton sau formular manual.
- Calculele (serie, procente, timp recâștigat, starea mascotei) se fac în backend (`/stats`). Mock-ul le imită doar până la integrare.

## Backend real
Ecranele apelează mereu `ApiService.instance` (semnături neschimbate); sursa de date se alege la pornire din `config.dart`:
- **Backend real (Render):**
  ```bash
  flutter run --dart-define=API_URL=https://hermes-api-ijen.onrender.com
  ```
  Pentru backend local pe același Wi-Fi: `flutter run --dart-define=API_URL=http://<IP-laptop>:8000` (`10.0.2.2` merge doar pe emulator).
- **Fără `API_URL`:** rămâne mock-ul în memorie (cu eticheta „Date demo”).
- **Prioritate `DEMO=true`:** dacă dai ambele flag-uri (`DEMO=true` și `API_URL=...`), câștigă modul demo (zero apeluri HTTP, datele demo rămân intacte).
- **Cold start (Render free):** după ~15 min de inactivitate serverul adoarme; prima cerere are timeout de **60 s** (celelalte 20 s; `POST /chat` 60 s) și ecranele afișează „Se trezește serverul…” în loc de eroare.
- **Erori și offline:** orice eroare de rețea/server apare ca mesaj scurt în română cu buton „Reîncearcă” (`ErrorView`), fără crash. Nudge-urile salvează golurile local la fiecare `getGoals()` (inclusiv din backend) și folosesc cache-ul dacă serverul nu răspunde.
- **Contract:** `docs/api-contract.md`. Cât `/chat` nu e încă implementat în backend (R4), tab-ul Chat afișează „Funcția nu e disponibilă încă pe server.” fără să afecteze celelalte ecrane.

## Screen time (cum funcționează)
- Permisiunea **Usage access** nu are popup: utilizatorul e trimis în setări din ecranul Screen time („Deschide setările”). La revenire se reverifică singur.
- **Android 15+:** dacă comutatorul e gri/blocat → Setări → Aplicații → hermes_app → ⋮ → **Allow restricted settings**, apoi din nou Usage access.
- Citire cu `queryEvents` (nu `queryUsageStats`), pe ultimele 8 zile, pe ora României. Se exclud launcherul și System UI.
- Sync la pornire, la revenirea în aplicație și la refresh (`ScreenTimeService.sync()` → `ApiService.uploadScreenTime`). Evaluarea nudge-urilor rulează atât la fiecare `sync()` reușit, cât și periodic în fundal la 15 min (`workmanager`, în afara modului demo).
- Primul upload real șterge datele simulate de screen time din mock.

## Nudge-uri la limită (#31)
- **Reguli (`nudge_rules.dart`):** doar goluri `screen_limit` cu `app` setat; prag „aproape” la `≥80%`, prag „depășit” la `≥100%`; max 1 nudge/gol/prag/zi (ora României, chei `goalId|prag|yyyy-MM-dd` persistate în `shared_preferences`); ore de liniște `23:00–08:00` (ora României); mesaje locale fără AI, cu alternativă din golurile `activity` nebifate azi (altfel „o plimbare”).
- **Notificări (`notification_service.dart`):** canal Android `nudges` („Nudge-uri de la mascotă”), permisiune `POST_NOTIFICATIONS` pe Android 13+. `NotificationService.instance.show(title:, body:, id:, channelId:, channelName:)` e generic și refolosibil de R2 pentru notificarea zilnică (#6).
- **Fundal (`nudge_background_service.dart`):** `workmanager` la 15 min (doar în afara modului demo), citește screen time-ul de azi și golurile salvate local în `shared_preferences` la fiecare `getGoals()`.
- **Cum testezi pe telefon:**
  1. **Demo rapid (imediat):** `flutter run --dart-define=DEMO=true` (sau orice build debug) → tab **Screen time** → **long press** pe cardul limitei (`Max 60 min Instagram`) → vibrație ușoară + notificare imediată (forțează pragul „aproape” pe 42/60 min și ignoră orele de liniște / `alreadySent`). Pe Android 13+, acceptă popup-ul de permisiune notificări la prima încercare.
  2. **Automat pe date reale:** `flutter run` (fără `DEMO=true`), cu **Usage access** acordat și o limită setată → la deschidere, revenire în prim-plan sau refresh (sau la ~15 min din fundal) apare notificarea o singură dată per prag pe zi.

## Mod demo (`--dart-define=DEMO=true`)
- Folosește doar `demo_data.dart`, nu citește telefonul și nu face upload (datele demo nu se pot șterge).
- 14 zile: screen time de la ~5h/zi la ~3h azi; goluri Sală (bifat azi), Citit (serie 5 zile, nebifat azi – pentru check-in live), Max 60 min Instagram.
- **Check-in ascuns:** long press pe mascota de pe Acasă → deschide Chat și pornește check-in-ul (doar în demo/debug).
- Pentru reset: `R` (hot restart).
- APK pentru telefonul de demo: `flutter build apk --release --dart-define=DEMO=true`

## APK pentru instalare
APK-urile pre-construite (pre-release `v0.1-hackathon`) se descarcă din [GitHub Releases](https://github.com/OlariuRazvanAndrei/hermes-hackathon/releases) (semnate cu cheia `debug`, doar pentru hackathon).

- **`hermes-demo.apk`** (`DEMO=true`): mod demo offline cu date simulate pe 14 zile, fără screen time real și fără apeluri HTTP; include scurtăturile de prezentare (long press pe mascotă → check-in; long press pe limita Instagram → nudge).
- **`hermes-live.apk`** (`API_URL=https://hermes-api-ijen.onrender.com`): conectat la backend-ul live de pe Render, citește și sincronizează screen time-ul real al telefonului (prima cerere după inactivitate poate dura 30–60 s).

**Pași de instalare pe Android:**
1. Descarcă APK-ul dorit din [Releases](https://github.com/OlariuRazvanAndrei/hermes-hackathon/releases) pe telefon și deschide-l.
2. Dacă Android cere, permite **„Instalare din surse necunoscute”** (*Install unknown apps*) pentru browser sau aplicația de fișiere.
3. *(Pentru `hermes-live.apk`)* În aplicație, mergi în tab-ul **Screen time** → **Deschide setările** și activează **Usage access** pentru `hermes_app`.
4. **Android 13+:** dacă comutatorul **Usage access** e gri/blocat → **Setări → Aplicații → hermes_app → ⋮ → Allow restricted settings**, apoi revino la **Usage access**.
5. Acceptă permisiunea de notificări pentru nudge-uri. Pentru trecerea între `demo` și `live`, dezinstalează mai întâi varianta instalată (au același `applicationId`).

**Reconstruire locală** (din `app/`, rezultatele se copiază în `release/`, ignorat de git):
```bash
flutter build apk --release --dart-define=DEMO=true
flutter build apk --release --dart-define=API_URL=https://hermes-api-ijen.onrender.com
```

## Teste de UI și screenshot-uri
- **Teste widget pe ecrane (`test/screens/`):** `home_screen_test.dart`, `goals_screen_test.dart`, `chat_screen_test.dart` și `screen_time_screen_test.dart` rulează în modul demo cu o dată fixă (`2026-12-12 14:00`, ora României) prin `ApiService.create(demo: true, clock: ...)` și `ApiService.instanceOverride`.
- **Golden tests (`test/screens/goldens_test.dart`):** generează și verifică 4 capturi PNG (viewport `412×915 dp` @2x, temă luminoasă) în `app/test/goldens/`, cu copii pentru documentație în `docs/screenshots/` (`acasa.png`, `goluri.png`, `chat.png`, `screen-time.png`).
- **Rulare și regenerare:**
  ```bash
  cd app
  flutter analyze --no-pub
  flutter test --no-pub                                              # toate testele + verificare goldens
  flutter test --no-pub --update-goldens test/screens/goldens_test.dart  # regenerează app/test/goldens/*.png
  ```
  După regenerare, copiază `app/test/goldens/*.png` în `docs/screenshots/`.
- **Note și limitări:** fonturile `Roboto` și `MaterialIcons` sunt încărcate direct din cache-ul Flutter SDK (fără dependențe noi); emoji-urile placeholder ale mascotei (`😊`, `🤩`) apar ca glif lipsă (`⊠`) în mediul headless `flutter_test` până la înlocuirea cu imaginile din `assets/mascot/`. Comparatorul golden acceptă o toleranță de 2% pentru diferențele de anti-aliasing între Windows și Linux CI.

## CI
- **Ce rulează:** `.github/workflows/flutter-ci.yml` instalează Flutter `3.50.3` (`stable`, cu cache) pe `ubuntu-latest` și rulează în `app/`: `flutter pub get` → `flutter analyze` → `flutter test`. Nu folosește secrete (testele rulează pe date mock/demo).
- **Când:** automat la fiecare `pull_request` spre `dev` sau `main` și la `push` pe `dev`, doar dacă sunt modificate fișiere din `app/**` sau workflow-ul însuși (un singur run activ per branch).
- **Cum vezi rezultatul în PR:** în josul paginii de PR, secțiunea **Checks** (check-ul **Analyze & Test**), sau în tab-ul **Actions → Flutter CI** din repository.

## Probleme cunoscute
| Problemă | Soluție |
|---|---|
| Lipsește NDK 28.2.13676358 | Android Studio → SDK Manager → SDK Tools → Show Package Details → bifezi doar versiunea asta |
| „compile against Android SDK 37” | deja rezolvat în `android/app/build.gradle.kts` (compileSdk 37 + desugaring) |
| „Unable to delete directory … build” | alt proces folosește `build/`: `cd android; .\gradlew --stop; cd ..` și/sau `flutter clean` |
| Avertisment KGP pentru `usage_stats` / `workmanager_android` | inofensiv, se ignoră |
| Telefonul nu apare | `adb connect IP:PORT` (portul se schimbă la fiecare activare Wireless debugging) |

Aplicația nu conține chei API. Toate apelurile la AI trec prin backend.
