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
# cu login (Supabase); fără ele aplicația merge fără conturi:
flutter run --dart-define=SUPABASE_URL=https://<proiect>.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=<cheia publishable/anon>
flutter run -t lib/main_playground.dart                                  # Laboratorul de test (vezi mai jos)
```
În terminal: `r` = hot reload (păstrează starea), **`R` = hot restart** (repornește de la zero), `q` = stop.
Primul build durează câteva minute (Gradle). Rulează un singur `flutter run` odată.

## Structura
```
lib/
  main.dart            AppGate (login → onboarding → aplicație) + navigarea de jos: Acasă, Goluri, Chat, Screen time
  main_playground.dart Laboratorul de test (alt punct de intrare, nu intră în aplicația normală)
  config.dart          kDemoMode (--dart-define=DEMO=true), kApiUrl (--dart-define=API_URL=...), kUseRealApi,
                       kMascotName, SUPABASE_*
  theme.dart           design tokens (HermesTokens zi/noapte, HermesSpace, HermesRadius, HermesMotion),
                       cerul per stare (skyFor), fontul mascotei, buildHermesTheme(brightness:)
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
    scroll_timer_service.dart    cronometrul anti-scroll (canalul `hermes/scroll_timer` spre ScrollTimerService.kt)
    auth_service.dart            login Supabase (email + parolă), accessToken pentru backend
    onboarding_service.dart      „onboarding văzut” salvat pe telefon
    daily_checkin_service.dart   notificarea zilnică de la mascotă (programare pe 7 zile, ora din setări)
    appearance_service.dart      tema aleasă (ca telefonul / zi / noapte), salvată pe telefon
  screens/             un fișier per ecran (+ login_screen, onboarding_screen, playground_screen)
  widgets/             MascotView (imaginile mascotei + toată mișcarea), MascotHabitat (cer + deal),
                       HabitatScaffold (cerul sus fixat la tastatură + foaia crem peste el), StatCard, DemoLabel,
                       UsageAccessView, LoadingView, ErrorView, EmptyView, GoalCheckinControl/GoalTickBadge,
                       LeafBurstOverlay (ploaie de frunze în Overlay la bifare),
                       HermesEntrance/HermesPressable/HermesContentWidth, HermesRefreshIndicator/HermesRefreshButton,
                       ScreenTimeWeekChart (borcane de sticlă 7 zile în CustomPainter), ReminderSettingsSheet, TypingDots
  assets/mascot/       mascota: 15 imagini WebP 512×512 (5 stări + clipit + 5 reacții), vezi README-ul din folder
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
- **Notificări (`notification_service.dart`):** canal Android `nudges` („Nudge-uri de la mascotă”), permisiune `POST_NOTIFICATIONS` pe Android 13+. `NotificationService.instance.show(title:, body:, id:, channelId:, channelName:)` e generic și refolosibil de R2 pentru notificarea zilnică (#6). Toate notificările au aceeași înfățișare:
  - în bara de stare, un cap de hamster alb (`res/drawable-*/ic_stat_hermi.png`);
  - antetul colorat petrol (`kNotificationColor`);
  - în dreapta, Hermi care face cu mâna (`res/drawable-nodpi/hermi_notification.png`).
  
  Cele două imagini sunt păstrate în release prin `res/raw/keep.xml`, pentru că sunt folosite doar din Dart.
- **Iconița și splash-ul (`android/app/src/main/res/`):**
  - **Iconița:** adaptive icon, Hermi pe mentă (`mipmap-anydpi-v26/ic_launcher.xml`, `mipmap-*/ic_launcher_foreground.png`, culoarea `ic_launcher_background`), plus stratul monocrom pentru iconițele tematice.
  - **Splash:** crem, sau petrol în dark mode. Înainte de Android 12: `drawable*/launch_background.xml` + `splash_hermi`. De la Android 12: `values-v31` + `splash_icon`.
  - **Altă imagine:** păstrezi numele fișierului.
- **Fundal (`nudge_background_service.dart`):** `workmanager` la 15 min (doar în afara modului demo), citește screen time-ul de azi și golurile salvate local în `shared_preferences` la fiecare `getGoals()`.
- **Cum testezi pe telefon:**
  1. **Demo rapid (imediat):** `flutter run --dart-define=DEMO=true` (sau orice build debug) → tab **Screen time** → **long press** pe cardul limitei (`Max 60 min Instagram`) → vibrație ușoară + notificare imediată (forțează pragul „aproape” pe 42/60 min și ignoră orele de liniște / `alreadySent`). Pe Android 13+, acceptă popup-ul de permisiune notificări la prima încercare.
  2. **Automat pe date reale:** `flutter run` (fără `DEMO=true`), cu **Usage access** acordat și o limită setată → la deschidere, revenire în prim-plan sau refresh (sau la ~15 min din fundal) apare notificarea o singură dată per prag pe zi.

## Cronometrul anti-scroll
- **Ce face:** când e deschisă una dintre aplicațiile de scroll (Instagram, YouTube cu tot cu Shorts, TikTok și TikTok Lite, Facebook, Snapchat, X, Reddit, plus aplicația oricărui gol `screen_limit`), apare în colțul ecranului un ceas mic, semi-transparent, care numără cât stai acolo („04:32 pe Instagram”). După 10 minute devine Caramel. Ieșirile scurte (o notificare, sub 30 s) nu resetează ceasul; o pauză mai lungă îl pornește de la zero. Cu ecranul stins nu numără.
- **Mutare:** îl tragi cu degetul oriunde; la eliberare se lipește de marginea cea mai apropiată și poziția rămâne salvată.
- **Pornire:** tab **Screen time** → **Cronometru anti-scroll** → comutatorul. Prima dată trimite în **Setări → Afișare peste alte aplicații** pentru `hermes_app`; la revenire pornește singur. Are nevoie și de **Usage access** (același ca pentru screen time).
- **Cum e făcut:** `android/.../ScrollTimerService.kt` este un foreground service (notificare silențioasă „Hermi ține ceasul”, tip `specialUse`) care la fiecare secundă citește din `UsageStatsManager` ce aplicație e în față și desenează ceasul cu `WindowManager` (`TYPE_APPLICATION_OVERLAY`). Nu vede ce e pe ecran, doar numele aplicației. Shorts nu se poate separa de restul YouTube fără un serviciu de accesibilitate, deci se numără tot YouTube-ul.
- **Flutter:** `services/scroll_timer_service.dart` (start/stop/permisiune prin `MethodChannel('hermes/scroll_timer')` din `MainActivity.kt`; „pornit” salvat în `shared_preferences`) și `widgets/scroll_timer_card.dart`. La fiecare încărcare a ecranului Screen time, dacă era pornit, îl repornește cu lista actualizată de aplicații.
- **Cum testezi:** pornește comutatorul, deschide Instagram sau YouTube → ceasul apare în colț în ~1 s; trage-l în altă parte; închide aplicația → dispare. Merge și cu `DEMO=true` (e nativ, nu folosește datele demo).
- **Xiaomi / MIUI:** pe lângă „Afișare peste alte aplicații”, poate cere și **Setări → Aplicații → hermes_app → Alte permisiuni → Afișare ferestre pop-up în fundal**.

## Mascota (R2)
- **Design:** mascota stă în „habitatul” ei (`widgets/mascot_habitat.dart`): un cer care e starea ei (`excited` soare, `happy` senin, `neutral` pal, `sad` înnorat, `sleepy` noapte cu lună) și un deal. Când se schimbă starea, se schimbă vremea. E singurul element „îndrăzneț”; restul interfeței e simplu.
- **Font:** mascota vorbește cu **Bricolage Grotesque** (`assets/fonts/`, licență OFL), userul și interfața cu fontul sistemului. În Chat mesajele mascotei nu au bulă, ale userului sunt pastile verzi. Culorile și fontul: `lib/theme.dart`.
- **Două straturi** (`widgets/habitat_scaffold.dart`): pe Chat, Login și Onboarding cerul mascotei e sus, iar conținutul stă pe o „foaie” crem cu colțuri mari care urcă peste marginea cerului. Pe telefoane în portret, `HabitatScaffold` îngheață înălțimea și poziția habitatului când se deschide/închide tastatura (iar `MascotHabitat` are înălțime fixă și animă doar culorile cerului și ale dealului), astfel încât doar foaia cu mesaje și câmpul de text urcă deasupra tastaturii; ansamblul urcă doar pe ecrane foarte joase / landscape (< `130 dp` rămași pentru foaie).
- **Zi și noapte:** `buildHermesTheme()` și `buildHermesTheme(brightness: Brightness.dark)`. Alegerea: Chat → iconița de setări → „Ca telefonul / Zi / Noapte”. Noaptea cerurile sunt mai stinse.
- **Design tokens** (`lib/theme.dart`): în ecrane nu se scriu culori hex. Culori: `HermesTokens.of(context)` (`ink`, `mutedInk`, `action`, `onAction`, `accent`, `accentStrong`, `onAccent`, `sand`, `surface`, `secondarySurface`, `sheet`, `background`, `success`, `successInk`, `onSuccess`, `danger`, `outline`); spațieri `HermesSpace.xs/s/m/l/xl`; colțuri organice `HermesRadius` (`sheet`, `hero`, `card`, `badge`, `field`); durate/curbe `HermesMotion`. Paletă de natură: zi — fundal Crem `#FDEEDB`, text/acțiuni Petrol `#1E4D5B`, accent Caramel `#C28452` (`#9F6230` AA), carduri secundare/track-uri Nisip `#EBC6A0` (`#F4DEC4`), succes Salvie `#8FA67A` (`#4E683B` AA); noapte — Petrol închis `#13323C`, foaie `#1A424E`, card `#204E5C`, text Crem `#FDEEDB` și aceleași accente calde.
- **Pachete de UI (`pubspec.yaml`):**
  - `phosphoricons_flutter` (`^1.1.0`): toate iconițele din UI folosesc setul Phosphor în stilul `duotone` (`PhosphorIcon(PhosphorIconsDuotone.*)`), la aceeași grosime. Folosim `phosphoricons_flutter` în locul `phosphor_flutter` (`2.1.0`) deoarece pe Flutter 3.50 / Dart 3.14 `IconData` este `final class`, iar `phosphor_flutter` nu compilează (`extends IconData`).
  - `ScreenTimeWeekChart` (`widgets/screen_time_chart.dart`): graficul „Timp recâștigat, ultimele 7 zile” desenat direct în cod cu `CustomPainter` — fiecare plantă crește într-un borcan cilindric de sticlă cât ea (direct pe fundal, fără card; axa Y în ore cu grilă punctată, borcanul se ridică odată cu planta, iar „Azi” e mai mare, cu contur caramel și halo; detaliile zilei atinse apar ca text simplu sub grafic), cu linie punctată + marcaje pe sticlă la vârful plantei, mugur mic la 0, borcan gol cu bază punctată la zile fără date, creștere staggered ~600 ms și tooltip la atingere.
  - `HermesRefreshIndicator` și `HermesRefreshButton` (`widgets/hermes_refresh.dart`): indicator de pull-to-refresh și buton de reîmprospătare cu rotație calmă liniară (~1,2 s / rotație), colorate exclusiv din `HermesTokens` și oprite la `MediaQuery.disableAnimations`.
  - **Detaliu gol (`screens/goal_detail_screen.dart`, `widgets/goal_calendar.dart`):** se deschide din cardul golului. Bară de progres, serie și „mai ai N până la țintă” vin din `/stats` (aplicația doar afișează), calendarul lunar marchează zilele bifate din `/checkin`, iar la golurile `activity` sunt butoanele „Am făcut azi” / „N-am făcut azi” cu notă opțională. La `screen_limit` nu există bifat, doar minutele de azi față de limită.
  - **Text liber → gol:** în formularul „Gol nou”, `ApiService.createGoalDraft` (`POST /chat/goal-draft`) completează câmpurile; golul se salvează abia când apeși butonul. În mock, răspunsul e doar o ghicire simplă (titlu + primul număr ca țintă).
  - **Bifare goluri (`widgets/goal_tick.dart`, `widgets/leaf_burst.dart`):** `GoalCheckinControl` (în Goluri) și `GoalTickBadge` interactiv (pe cercul golurilor `activity` din Acasă) fac update optimist izolat per card fără flash de `LoadingView`, cu `HapticFeedback.lightImpact()`, umplere Salvie (~250 ms) + ploaie de 10 frunze (Salvie, Nisip, Caramel) într-un `Overlay` cu `RepaintBoundary` (~800 ms, `easeOut` + gravitație simplă). Când `MediaQuery.disableAnimations` e activ, nu apar frunze, cercul se umple instant + face o scurtă tranziție de opacitate de 150 ms.
  - Intrările animate generice pe fiecare card au fost eliminate; `HermesEntrance` (`widgets/hermes_motion.dart`) animă un singur element focal per ecran (< 300 ms, `easeOut`).
- **Personajul:** un hamster original cu un lăstar în lăbuțe (timp dat înapoi vieții reale), imagini generate cu Gemini, decupate și aliniate (aceeași mărime și poziție în fiecare fișier). 15 imagini WebP în `lib/assets/mascot/` (~400 KB în total): 5 stări (`happy`, `sad`, `neutral`, `excited`, `sleepy`), fiecare cu varianta `_blink`, plus reacțiile `tapped`, `thinking`, `listening`, `shy`, `talking`. Fără pachete noi.
- **Pare vie** (`widgets/mascot_view.dart`): imaginile sunt statice, mișcarea e în cod. Respiră, clipește, sare când i se schimbă starea; la **tap** chicotește și sare; umbra de sub ea se micșorează când e în aer. `excited` țopăie și are steluțe, `sleepy` are „z”-uri. `sad` și `sleepy` sunt puțin mai șterse (#28).
- **Reacționează la ce faci** (`MascotExpression`, doar în aplicație, nu vine din backend): în Chat se uită la tastatură cât scrii, „se gândește” cât așteaptă răspunsul și mișcă gura câteva secunde la fiecare mesaj nou al ei (`speech`); la login își acoperă ochii cât scrii parola. Când e `sad` sau `sleepy` își păstrează fața (starea venită din backend rămâne vizibilă) și joacă reacția: bulă de gând cu puncte, dă din cap când asculți, sare pe silabe când vorbește.
- **Altă imagine:** păstrezi numele fișierului, 512×512, aceeași poziție a personajului; apoi `flutter test test/mascot_view_test.dart` (verifică să existe toate fișierele).
- Starea vine mereu din backend (`/stats` pe Acasă, `mascot_state` din `/chat` în Chat). `MascotView(state:, size:, message:)` are aceeași semnătură ca înainte; `animated: false` pentru copii mici statice.
- Numele e în `kMascotName` (`config.dart`, acum „Hermi”): o singură linie de schimbat când R4 decide personalitatea.

## Login + onboarding (R2, #7)
- **Fără `SUPABASE_URL` / `SUPABASE_PUBLISHABLE_KEY`** (sau în mod demo): nu există ecran de login, aplicația merge fără cont.
- **Cu ele:** ecran de login (cont nou / am cont, email + parolă). Dacă proiectul Supabase cere confirmarea emailului, userul e rugat să-l confirme; pentru hackathon e mai simplu să dezactivați „Confirm email” în Supabase → Authentication.
- **Onboarding** (3 pagini, o singură dată pe telefon): mascota se prezintă, arată cum reacționează la screen time și întreabă ora notificării zilnice. Apoi userul nou ajunge pe tab-ul **Goluri**.
- Ieșire din cont: Chat → iconița de setări din dreapta sus → „Ieși din cont”.
- Cu backend-ul real (`API_URL`) și login, fiecare cerere trimite `Authorization: Bearer <token>` (`AuthService.instance.accessToken`, legat în `ApiService.forConfig`).
- Reset onboarding pe telefon: dezinstalezi aplicația sau ștergi datele ei (Setări → Aplicații → hermes_app → Stocare).

## Chat + notificarea zilnică (R2, #4, #6)
- **Chat:** mascota animată sus (starea ultimului ei mesaj), avatar în fiecare bulă, „scrie...” cu puncte animate, butoane rapide `Da` / `Nu` când mascota întreabă ceva și `Check-in` altfel (check-in sub un minut).
- **Notificarea zilnică** (`daily_checkin_service.dart`): implicit la **20:00 ora României**, alt mesaj în fiecare zi. Se programează pe următoarele 7 zile la pornire și după fiecare schimbare de date; dacă toate golurile `activity` sunt bifate azi, cea de azi se sare. Canal Android `daily_checkin` („Check-in zilnic”).
- **Tap pe notificare** → se deschide Chat și pornește check-in-ul (același drum ca „Check-in acum”), și când aplicația era închisă.
- **Setări:** Chat → iconița de setări (dreapta sus) → pornit/oprit, ora și tema. Salvate pe telefon (`shared_preferences`), nu în backend.
- **Cum testezi pe telefon:** Chat → iconița de setări → **„Trimite notificarea acum”** (doar demo/debug) → apasă pe notificare → Chat cu check-in pornit. Pentru programare reală: pune ora la 2 minute în viitor și închide aplicația (poate întârzia câteva minute: alarmă inexactă, fără permisiune de exact alarm).
- Manifest: `RECEIVE_BOOT_COMPLETED` + receiverele `ScheduledNotificationReceiver` / `ScheduledNotificationBootReceiver` (fără ele notificările programate nu apar / se pierd la restart).

## Laboratorul de test (R2)
`flutter run -t lib/main_playground.dart` pornește **Laboratorul**, o aplicație separată (același cod, alt `main`) pentru testat părțile R2 fără Supabase și fără backend:
- **Mascota:** toate cele 5 stări și 5 expresii, live în habitat; tap pe ea = reacția; toate stările una lângă alta; animată / statică.
- **Temă:** comutare Zi / Noapte / Ca telefonul.
- **Login cu conturi de test** (în memorie, `FakeAccounts` din `auth_service.dart`): `test@hermes.ro` / `parola123` există deja; un email care începe cu `offline` simulează lipsa internetului; un cont nou cu `confirm` în email cere confirmarea emailului. Erorile trec prin aceeași traducere în română ca la Supabase.
- **Onboarding** (deschidere + reset), **Chat** (date simulate), **aplicația completă** (login → onboarding → tab-uri).
- **Notificarea zilnică:** „Trimite-o acum” sau „Programeaz-o peste 1 minut” (drumul real, cu aplicația închisă); tap pe ea → Chat cu check-in.
- Instalat pe telefon, Laboratorul **înlocuiește** aplicația normală (același package); revii cu `flutter run`.
- Teste automate: `test/login_test.dart` (conturi de test, login greșit → cer înnorat, ochi închiși la parolă, cont nou → onboarding → Goluri), `test/playground_test.dart`.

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
- **Teste widget pe ecrane (`test/screens/`):** `home_screen_test.dart`, `goals_screen_test.dart`, `chat_screen_test.dart` și `screen_time_screen_test.dart` rulează în modul demo cu o dată fixă (`2026-12-12 14:00`, ora României) prin `ApiService.create(demo: true, clock: ...)` și `ApiService.instanceOverride` (cu `onboarding_done: true` în setup).
- **Golden tests (`test/screens/goldens_test.dart`):** marcate cu tag-ul `golden` (definit în `dart_test.yaml`) și sărite automat când variabila de mediu `CI` este setată (pentru a evita diferențele de randare Windows vs Linux în CI). Generează și verifică local 9 capturi PNG (`412×915 dp` @2x: 4 pe tema de zi, Chat cu tastatura deschisă + 4 pe tema de noapte pentru Acasă, Goluri, Chat și Screen time) în `app/test/goldens/`, cu copii în `docs/screenshots/`.
- **Rulare și regenerare:**
  ```bash
  cd app
  flutter analyze --no-pub
  flutter test --no-pub                                                  # local: toate testele + goldens
  flutter test --no-pub --update-goldens test/screens/goldens_test.dart  # regenerează app/test/goldens/*.png
  ```
  După regenerare, copiază `app/test/goldens/*.png` în `docs/screenshots/`.
- **Note și limitări:** fonturile `Roboto`, `MaterialIcons` (din cache-ul Flutter SDK), `BricolageGrotesque` (`assets/fonts/`) și `PhosphorDuotone` (`phosphoricons_flutter`) sunt încărcate în `loadAppFonts()`.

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
| Notificarea zilnică nu apare | Setări → Aplicații → hermes_app → Notificări pornite; la unele telefoane (Xiaomi, Samsung) scoate aplicația din optimizarea bateriei |

Aplicația nu conține chei API. Toate apelurile la AI trec prin backend.
