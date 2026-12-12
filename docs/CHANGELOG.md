# Changelog

O intrare scurtă pentru fiecare PR, cele mai noi sus. Format:
`## AAAA-LL-ZZ – titlu (PR #, issue #)` → ce s-a schimbat → **De știut** pentru ceilalți.

## 2026-12-12 – Redesign temă de natură, iconițe Phosphor duotone și bifare optimistă fără lag (branch feature/nature-theme)
- **Paletă nouă de natură (`app/lib/theme.dart`, `HermesTokens` zi + noapte, contrast WCAG AA ≥ 4.5:1 text normal / ≥ 3:1 text mare):**
  - **Zi (light):** fundal Crem `#FDEEDB`, foaie `#FFF7EC`, card primar `#FFFBF5`, card secundar Nisip moale `#F4DEC4`, nisip/track-uri `#EBC6A0`, text și acțiuni Petrol `#1E4D5B` (text pe acțiune `#FDEEDB`), text secundar `#456873`, accent Caramel `#C28452` (variantă AA-normal pentru text/FAB `#9F6230` cu `#FFFBF5`), contur `#E4CBB0`, eroare/limită depășită `#B54635`, **Salvie `#8FA67A` (doar stări de succes: bifă gol, frunze; text AA `#4E683B`, bifă internă `#13323C`)**.
  - **Noapte (dark):** fundal Petrol închis `#13323C`, foaie `#1A424E`, card primar `#204E5C`, card secundar `#275B6B`, text Crem `#FDEEDB`, text secundar `#D5CFC2`, acțiune/buton Caramel `#D69764` (cu `#13323C`), accent Caramel `#E8B180`, Nisip `#D6B08A`, contur `#326575`, eroare `#F4A293`, **Salvie `#8FA67A` (text AA `#AFC69A`, bifă internă `#13323C`)**.
  - Nicio culoare fixă în ecrane sau widget-uri (doar tokens); colțuri organice pe rol (`sheet: 34`, `hero: 28`, `card: 24`, `badge: 14`, `field: 28`).
- **Personalitate organică (`widgets/nature_decor.dart`, `widgets/stat_card.dart`, `widgets/empty_view.dart`):** antete organice (`NaturePageHeader`) cu blob și frunză discretă pe Goluri și Screen time, decor discret cu frunze în colțul cardului hero „Timp recâștigat” (`HeroLeafBackdrop`), ilustrații simple cu formă organică pentru stările goale (`NatureEmptyIllustration`) și o singură intrare animată (`HermesEntrance`, 300 ms `easeOut`, oprită pe reduced motion) per ecran în locul intrărilor pe fiecare card.
- **Iconițe Phosphor Duotone (`phosphoricons_flutter` `^1.1.0`):** toate `Icons.*` din UI-ul aplicației au fost înlocuite cu `PhosphorIcon(PhosphorIconsDuotone.*)` la aceeași greutate și opacitate secundară (`0.25`). Pe Flutter 3.50 / Dart 3.14, `IconData` este `final class`, iar `phosphor_flutter 2.1.0` nu compilează (`extends IconData`); `phosphoricons_flutter 1.1.1` oferă același set Phosphor Duotone compatibil Dart 3.14.
- **Bifare gol fără lag (`widgets/goal_tick.dart`, `screens/goals_screen.dart`):** eliminat complet `confetti` din `pubspec.yaml` și cod; înlocuit cu cerc propriu `GoalCheckinControl` (`RepaintBoundary` + un singur `AnimationController`: umplere Salvie ~250 ms `easeOut`, apoi frunzuliță care răsare ~400 ms + `HapticFeedback.lightImpact()`, oprită când `MediaQuery.disableAnimations` e activ). Update optimist izolat per card prin `ValueNotifier<bool>` (fără `setState` pe tot ecranul și fără flash de `LoadingView`); dacă API-ul eșuează, cardul revine la starea anterioară cu `SnackBar`. Pe Acasă, rândurile folosesc `GoalTickBadge` în locul iconițelor generice.
- **Teste, profilare și capturi:** `flutter analyze --no-pub` 0 probleme; `flutter test --no-pub` 114/114 (actualizate testele de ecrane, adăugate teste pentru update optimist, revert la eroare API și reduced motion + golden `Chat (noapte)` cu fontul `PhosphorDuotone` și precache pentru Hermi); verificat în `flutter run --profile --dart-define=DEMO=true` pe telefon (`SM S908B`, Impeller Vulkan): bifarea golului rulează cu avg `2.13 ms` / p90 `2.65 ms` / max `13.96 ms` pe UI thread (0 cadre > 16.7 ms) și avg `3.08 ms` / p90 `4.50 ms` pe raster; 16 capturi înainte/după (zi + noapte pentru Acasă, Goluri, Screen time, Chat) în `docs/screenshots/`.
- **De știut:**
  - Rulați `flutter pub get` în `app/` (eliminat `confetti`, adăugat `phosphoricons_flutter`).
  - Nu au fost modificate fișierele mascotei (`mascot_*`, `playground_screen.dart`, `main_playground.dart`), modelele, serviciile sau `ApiService`.
  - **Pentru Darius (cerul și dealul din `theme.dart` / `mascot_habitat.dart`, lăsate neschimbate):** ca habitatul să se lege perfect de paleta nouă (Crem `#FDEEDB` / Petrol `#1E4D5B` / Salvie `#8FA67A`), recomandăm:
    - `HermesColors.meadow`: `#C5D6B5` (salvie caldă în loc de mentă `#CFE8D8`), `sad` `#B8C5B0`, `sleepy` `#6E8775`;
    - `skyFor`: `excited` `#F6D79A` → `#FDEEDB`, `happy` `#A7D3DC` → `#E8F1EC`, `neutral` `#C8D6D8` → `#EFE9DE`, `sad` `#8EA0A6` → `#CED5D4`, `sleepy` `#13323C` → `#275B6B`;
    - `dusk` (modul de noapte din `skyFor`/`hillFor`): `#13323C` (petrol închis în loc de indigo `#171A2C`).
## 2026-12-12 – Documentație tehnică pentru jurizare și README actualizat (branch docs/technical-overview)
- `docs/architecture.md`: prezentare tehnică pentru juriu bazată pe codul real — diagrame Mermaid (arhitectura Flutter → FastAPI/Render → Supabase + Gemini/Claude și secvența `/chat` cu tool calling), fluxurile de date (screen time, check-in manual vs chat, `/chat`), formulele exacte pentru baseline (6 zile anterioare) și metricile separate (timp recâștigat vs timp investit), comparația modurilor `mock` / `DEMO` / `API_URL`, deciziile tehnice (`queryEvents` vs `queryUsageStats`, nudge-uri locale fără AI + WorkManager, fallback `/chat` fără AI, client `httpx` fără SDK), securitate & confidențialitate (RLS, zero secrete în app, permisiuni minime) și testare/CI cu cifre verificate efectiv (`35` teste `pytest` în `backend/`, `112` teste Flutter în `app/`: `105` unit/widget/integrare + `7` golden).
- `README.md`: rezumat clar în 3 rânduri sus, badge-uri CI (`Flutter CI` și `Backend CI`), linkuri directe spre `docs/architecture.md`, `docs/api-contract.md` și `docs/demo-script.md`, secțiune „Cum rulezi” pas cu pas (backend local + aplicație în cele 3 moduri `mock` / `DEMO` / `API_URL`) și tabelul echipei păstrat neschimbat.
- **De știut:** la rularea locală `flutter test --no-pub`, cele `105` teste non-golden trec (`105/105`), iar 3 din cele `7` golden tests cu mascota (`acasa`, `chat`, `acasa-dark`) așteaptă încă regenerarea de după PR #62 (notat explicit în `docs/architecture.md`).
> De la 2026-12-12 seara, intrările noi stau în `docs/changelog/` (un fișier per PR). Mai jos e istoricul de până atunci.

## 2026-12-12 – Script PowerShell pentru build release APK (branch chore/release-script)
- `scripts/build_release.ps1`: rulează din `app/` `flutter clean`, `flutter pub get` și cele două build-uri release (`--dart-define=DEMO=true` și `--dart-define=API_URL=https://hermes-api-ijen.onrender.com`), copiază APK-urile în `dist/` cu data în nume (`hermes-demo-AAAA-LL-ZZ.apk`, `hermes-live-AAAA-LL-ZZ.apk`), afișează la final căile și dimensiunile și se oprește cu mesaj în română dacă un pas eșuează.
- `scripts/README.md`: documentație pentru `build_release.ps1` (rulare, fișiere generate, regula că APK-urile nu se comit, livrare către juriu pe Google Drive cu link public + QR). `dist/` era deja în `.gitignore`.
- **De știut:** rulați `.\scripts\build_release.ps1` în PowerShell pe Windows (sau cu `-ExecutionPolicy Bypass`); APK-urile rămân în `dist/` și nu se adaugă în git.
## 2026-12-12 – Pregătire Q&A pentru juriu (branch docs/pitch-qa)
- `docs/pitch-qa.md`: ghid Q&A în română bazat pe codul și documentația actuală (`README.md`, `docs/api-contract.md`, `docs/demo-script.md`, `backend/services/`, `app/lib/services/screen_time_service.dart`): 14 întrebări probabile de la juriu (grupate pe produs și impact, tehnic, confidențialitate și siguranță, business și viitor, echipă), secțiunea „Slăbiciuni pe care le recunoaștem” cu răspunsuri oneste și secțiunea „Ce am face cu încă o lună” (marcată explicit ca plan).
- **De știut:** documentație de pregătire pentru pitch; nu s-au modificat codul, contractul API sau cifrele din demo.

## 2026-12-12 – Mascota nouă: hamsterul (PR #62, R2: #5, #28)
- Mascota desenată în cod a fost înlocuită cu un hamster original cu un lăstar (generat cu Gemini): 15 imagini WebP aliniate în `app/lib/assets/mascot/` (5 stări + clipit + reacțiile `tapped` / `thinking` / `listening` / `shy` / `talking`), ~400 KB, înregistrate în `pubspec.yaml`.
- `mascot_view.dart` alege imaginea și face toată mișcarea în cod (respirat, clipit, săritură, umbră, steluțe, „z”-uri, gura care se mișcă la mesaj nou). Șters `mascot_painter.dart`; `MascotExpression` stă acum în `mascot_view.dart` (+ valoarea nouă `talking`).
- Când e `sad` / `sleepy` (fără imagini proprii de reacție) își păstrează fața și joacă reacția: bulă de gând cu puncte, dă din cap la „ascultă”, sare pe silabe la „vorbește”.
- `MascotView` / `MascotHabitat` / `HabitatScaffold` au parametrul nou opțional `speech`; semnăturile vechi rămân valabile.
- **De știut:**
  - Toți: mascota arată altfel peste tot (Acasă, Chat, Login, Onboarding), fără schimbări în ecranele voastre.
  - Cine are `test/screens/goldens_test.dart` (#54): imaginile de referință din `app/test/goldens/` arată mascota veche, trebuie regenerate (`flutter test --update-goldens --tags golden`). Pe Linux helper-ul nu găsește fonturile (caută `roboto-regular.ttf`, fișierul e `Roboto-Regular.ttf`).
  - R5: `docs/demo-script.md` și `docs/roles/R5-status.md` pomenesc mascota desenată; pitch-ul poate spune „hamsterul Hermi”.
  - R4: personalitatea din `backend/services/mascot.py` („animăluț”) se potrivește; dacă vreți, AI-ul poate ști că e un hamster cu un lăstar.

## 2026-12-12 – Keep-alive pentru backend-ul Render (branch ci/keep-alive)
- `.github/workflows/keep-alive.yml`: cron la fiecare 10 minute (`*/10 * * * *`) + `workflow_dispatch` (fără secrete), un singur job care apelează `curl -fsS --max-time 90 https://hermes-api-ijen.onrender.com/health` pentru a evita cold start-ul de pe planul free Render.
- Notă despre workflow adăugată în `backend/README.md` (secțiunea „Deploy (Render)”).
- **De știut:** se poate dezactiva din tab-ul **Actions** după hackathon; cron-ul GitHub Actions rulează automat doar după merge pe branch-ul default al repo-ului (între timp poate fi testat cu „Run workflow”).
## 2026-12-12 – Scenariu demo v2, cadre video backup și curățare CHANGELOG (branch docs/demo-script-v2)
- `docs/demo-script.md`: eliminată nota DRAFT; scenariul de maxim 3 minute rescris după aplicația actuală (deschidere cu cifrele ANCOM / OMS 2022 / Eurobarometru, onboarding cu Hermi, Acasă cu metrici separate, Goluri, long press pe limita Instagram = nudge, Chat cu check-in live / `Check-in acum`, Screen time), plus secțiunile „Pregătire cu 30 min înainte” și „Plan B” (video de backup + APK demo).
- `docs/video-backup.md`: lista de cadre actualizată după același flux (onboarding cu Hermi, Acasă, Goluri, nudge pe limita Instagram, Chat check-in, Screen time).
- `docs/CHANGELOG.md`: ștearsă linia rătăcită ` feature/chat` și actualizat titlul intrării „Chat cu mascota + AI” cu `PR #52`.
- **De știut:** în `DEMO=true` aplicația sare automat peste login și onboarding; long press-ul pentru nudge este pe rândul `Max 60 min Instagram` din tab-ul **Screen time** (secțiunea **Limite**), activ în `DEMO=true` sau build debug.
## 2026-12-12 – Polish vizual unitar pentru Acasă, Goluri și Screen time (branch feature/ui-polish)
- **Acasă (`home_screen.dart`):** mutat pe `HabitatScaffold` (același sistem cu cer + foaie rotunjită ca în Chat/Login/Onboarding, păstrând long-press-ul ascuns pe Hermi), ierarhie clară pentru metrici — card hero „Timp recâștigat” (mentă, măsurat) separat vizual de „Timp investit în tine” (lavandă, declarat) și „Screen time azi” — și carduri de goluri cu bare de progres fără culori fixe (`Colors.green` eliminat).
- **Goluri (`goals_screen.dart`):** carduri aliniate cu design tokens (`HermesTokens`, `HermesSpace`, `HermesRadius`), badge-uri compacte pentru tipul golului, buton „Bifează azi” cu feedback tactil + confetti scurt și discret (`confetti`) la bifarea golurilor `activity` (oprit când reduce motion e activ), plus `EmptyView` consecvent.
- **Screen time (`screen_time_screen.dart`, `widgets/screen_time_chart.dart`):** înlocuită lista „Ultimele 7 zile” cu grafic cu bare `fl_chart` (`ScreenTimeWeekChart`) și linie punctată de baseline (`Media`), tooltip la atingere, carduri grupate pentru Limite și Top aplicații cu bare rotunjite.
- **Tema, animații și stări (`theme.dart`, `widgets/hermes_motion.dart`, `widgets/empty_view.dart`, `loading_view.dart`, `error_view.dart`, `usage_access_view.dart`, `stat_card.dart`, `demo_label.dart`):** adăugate `flutter_animate`, `fl_chart` și `confetti`; intrări discrete (`HermesEntrance`) și apăsare subtilă (`HermesPressable`) cu durate/curbe din `HermesMotion` și respectarea `MediaQuery.disableAnimations`; conținut centrat responsiv (`HermesContentWidth`); teme complete pentru FAB, SnackBar, Divider, ProgressIndicator și tema de noapte.
- **Teste și capturi:** `flutter analyze --no-pub` 0 probleme, `flutter test --no-pub` 109/109 (actualizate `screen_time_screen_test.dart`, `widget_test.dart`, `goldens_test.dart` cu 3 capturi suplimentare pe tema de noapte + `ui_polish_test.dart`); screenshot-uri înainte/după în `docs/screenshots/` (`*-before.png`, `*.png`, `*-dark.png`).
- **De știut:** rulați `flutter pub get` în `app/` pentru cele 3 pachete noi (`flutter_animate`, `fl_chart`, `confetti`). Nu au fost modificate fișierele mascotei (`mascot_*`, `playground_*`), modelele, serviciile sau `ApiService`.
## 2026-12-12 – Rezumat săptămânal al mascotei (branch feature/weekly-summary, #16)
- `services/weekly.py`: timp recâștigat și investit pe ultimele 7 zile (separat), cel mai bun și cel mai slab gol. Aceleași reguli ca `/stats`.
- Userul scrie „Rezumat săptămânal” în chat; AI-ul primește cifrele în context, iar fără AI răspunde un text fix.
- **De știut:** nu e endpoint nou. R2 poate adăuga un buton care trimite „Rezumat săptămânal” în chat.

## 2026-12-12 – README cu rolurile echipei (PR #49) și R5-status pentru predare (branch docs/r5-status-handoff)
- `README.md`: tabelul „Echipa” cu rolurile (corectate apoi în docs/team-roles: R1 Vlad, R2 Darius, R3 Alex, R4 Bogdan, R5 Răzvan), backend-ul pe Render, folderul `scripts/` și secțiunea „Demo” (backend live, modurile DEMO / API_URL, scenariul demo-ului).
- `docs/roles/R5-status.md`: rescris ca document de predare: ce e gata, cum e configurată infrastructura (Render, Supabase, `DEMO_USER_ID=hermes-demo`, board), ce urmează.
- **De știut:** pe Render datele sunt pe user-ul `hermes-demo`, separat de `demo-user` (testele locale ale lui Alex). La pitch se folosește `--dart-define=DEMO=true`.

## 2026-12-12 – Roluri corectate în README (branch docs/team-roles)
- Tabelul echipei din `README.md`: **Vlad = R1** (frontend, ecranele de goluri), **Darius = R2** (chat, mascota, notificări). Erau inversate.
- **De știut:** issue-urile `[R1]` sunt ale lui Vlad, cele `[R2]` (#4, #5, #6, #7, #28) ale lui Darius.

## 2026-12-12 – Teste de UI pe ecrane și screenshot-uri golden (branch test/screens)
- `app/test/screens/`: 9 teste widget (câte un fișier pentru Acasă, Goluri, Chat, Screen time + helper comun) în modul demo cu ceas fix (`2026-12-12 14:00` ora României), adaptate la noul UI cu mascotă desenată, chat redesenat și onboarding (`onboarding_done: true` în setup).
- `app/test/screens/goldens_test.dart` + `app/test/goldens/*.png` + `docs/screenshots/{acasa,goluri,chat,screen-time}.png`: 4 golden tests (`412×915 dp` @2x, temă luminoasă) marcate cu tag-ul `golden` și sărite automat când `CI` este setat (diferențe de randare Windows vs Linux); încarcă `Roboto`, `MaterialIcons` și `BricolageGrotesque` fără dependențe noi.
- Hook minim de testabilitate (`ApiService.instanceOverride` și `ApiService.now()` folosit în `GoalsScreen`/`ScreenTimeScreen`), fără modificări de API public.
- Adăugată secțiunea „Teste de UI și screenshot-uri” în `app/README.md`.
- **De știut:** dacă schimbați UI-ul unui ecran, regenerați golden-urile local cu `flutter test --no-pub --update-goldens test/screens/goldens_test.dart` și copiați PNG-urile din `app/test/goldens/` în `docs/screenshots/`. În CI testele cu tag `golden` sunt sărite automat; local rulează toate cu `flutter test --no-pub`.

## 2026-12-12 – Mascota vie, chat, notificare zilnică, login + onboarding (PR #53, R2: #4, #5, #6, #7, #28)
- **Mascota** (`mascot_painter.dart`, `mascot_view.dart`): personaj original desenat în cod, 5 stări cu culori și extra-uri proprii (steluțe, lacrimă, „z”), respiră, clipește, sare la schimbarea stării și la tap, se uită la tastatură / se gândește în chat. `MascotView` păstrează semnătura veche.
- **Chat:** mascota sus, puncte animate cât scrie, butoane rapide `Da` / `Nu` / `Check-in`, listă inversată (ultimul mesaj mereu vizibil), setări (notificare, temă, ieșire din cont) din iconița de sus.
- **Notificare zilnică** (`daily_checkin_service.dart`): 7 zile programate înainte, ora din setări (implicit 20:00 RO), alt mesaj în fiecare zi, sare ziua de azi dacă totul e bifat; tap → Chat + check-in.
- **Login + onboarding:** `auth_service.dart` (Supabase, email + parolă, erori în română), `login_screen.dart`, `onboarding_screen.dart` (3 pagini), `AppGate` în `main.dart`. Userul nou ajunge pe Goluri.
- **Redesign simplu:** `theme.dart` (paletă, fontul mascotei Bricolage Grotesque în `assets/fonts/`, butoane-pastilă, fără umbre), `MascotHabitat` (cerul = starea mascotei) în Chat, Login și Onboarding. Onboarding pagina 2: userul alege o zi („5h de scroll” / „o zi normală” / „goluri bifate”) și vede mascota reacționând; pagina 3: ora e cifra mare pe care o atingi.
- **Design system zi + noapte** (`theme.dart`): tokens (`HermesTokens` cu variantă light/dark, `HermesSpace`, `HermesRadius`, `HermesMotion`), paletă crem / indigo / mentă / lavandă, `darkTheme` + alegerea temei salvată (`appearance_service.dart`). Chat, Login și Onboarding pe `HabitatScaffold` (cerul sus, foaia crem peste el). Login cu etichete vizibile (nu doar placeholder).
- **Laborator de test** (`main_playground.dart`, `playground_screen.dart`): `flutter run -t lib/main_playground.dart` → stări/expresii mascotă, temă, login cu conturi de test (`FakeAccounts`), onboarding, chat, notificarea acum / peste 1 minut.
- Teste: 87/87 după merge cu `dev` (24 noi), `flutter analyze` 0 probleme.
- **De știut:**
  - Toți: tema nouă (`buildHermesTheme()` + `darkTheme` în `main.dart`) schimbă aspectul și pe Acasă / Goluri / Screen time (fundal crem, carduri albe cu umbră lavandă discretă, titluri cu fontul mascotei, temă de noapte), fără să le ating codul. Dacă aveți culori fixe (ex. `Colors.black`), pe tema de noapte nu se mai văd: folosiți `HermesTokens.of(context)` sau `Theme.of(context).colorScheme`. `HermesColors.mossInk` / `.action` / `.mintPaper` nu mai există (înlocuite de tokens).
  - R5: am adăugat în `notification_service.dart` (aditiv) `taps`, `launchPayload()`, `scheduleAt()`, `cancel()`; în `AndroidManifest.xml` `RECEIVE_BOOT_COMPLETED` + 2 receivere; `timezone` devine dependență directă. În `demo_mode_test.dart` mascota se caută după stare (`mascotIn(...)`), nu după emoji. În `api_service.dart` (`ApiService.forConfig`) am legat tokenul de login: `HttpApiService(..., accessToken: () => AuthService.instance.accessToken)`; fără login tokenul e `null`, deci nimic nu se schimbă. La merge cu `dev`, în `chat_screen.dart` am păstrat `_load`/`_deliver` și `LoadingView`/`ErrorView` (cu „Reîncearcă”) în noul layout.
  - R3: pentru login aplicația are nevoie de `SUPABASE_URL` + cheia **publishable/anon** (nu `service_role`) prin `--dart-define`; recomand „Confirm email” oprit.
  - R4: numele mascotei e în `kMascotName` (`config.dart`, provizoriu „Hermi”). Chat-ul trimite „Check-in acum” (notificare / long press) și butoanele rapide `Check-in`, `Da`, `Nu` ca mesaje text normale la `POST /chat`: AI-ul trebuie să înceapă check-in-ul la ele.
  - `SUPABASE_PUBLISHABLE_KEY` nu e secret de backend, dar tot nu intră în cod sau în repo.

## 2026-12-12 – Chat cu mascota + AI (PR #52, R4: #13, #14, #15, #26, #30)
- `POST /chat` și `GET /chat` după contract. AI-ul (Gemini sau Claude, ales din `AI_PROVIDER`) creează, editează și șterge goluri și bifează check-in-uri prin aceleași funcții ca `/goals` și `/checkin`.
- Mascota vede goluri, bifări, screen time și top aplicații de azi; ține minte ultimele 20 de mesaje; alege starea la fiecare răspuns.
- `POST /chat/goal-draft`: text liber → gol nesalvat, pentru formularul „Adaugă gol”.
- Fără cheie sau cu AI-ul căzut, `/chat` răspunde tot, cu mesajul de la `/stats`.
- 15 teste noi (AI simulat, fără rețea).
- **De știut:** tabel nou `chat_messages` → R3: rulați din nou `backend/supabase/schema.sql` în Supabase. Variabilă nouă `AI_PROVIDER` în `.env` și în Render. R1: endpoint nou `/chat/goal-draft`, fără metodă în `ApiService` încă. Personalitatea din `services/mascot.py` e ciornă, de aprobat de echipă.


## 2026-12-12 – CI Backend cu GitHub Actions (branch ci/backend)
- `.github/workflows/backend-ci.yml`: rulează `pip install -r requirements.txt` și `python -m pytest -q` în `backend/` pe `ubuntu-latest` (Python `3.12`, cache `pip`, concurrency per branch) la PR spre `dev`/`main` și push pe `dev`, filtrat pe `backend/**` și workflow.
- Badge CI și notă despre rularea automată `pytest` în `backend/README.md`; actualizat punctul CI din `.claude/agents/reviewer.md` să acopere ambele workflow-uri (`Flutter CI` și `Backend CI`).
- **De știut:** nu necesită secrete (`conftest.py` folosește `MemoryDb` și șterge `SUPABASE_URL`; 15/15 teste trecute local); verificați ca check-ul „Test” să fie verde înainte de merge pe PR-urile din `backend/`.

## 2026-12-12 – APK-uri instalabile și pre-release v0.1-hackathon (branch chore/release-apk)
- Construite două APK-uri release din `origin/dev`: `hermes-demo.apk` (49,1 MB, `DEMO=true`) și `hermes-live.apk` (49,2 MB, `API_URL=https://hermes-api-ijen.onrender.com`), publicate ca GitHub pre-release [`v0.1-hackathon`](https://github.com/OlariuRazvanAndrei/hermes-hackathon/releases/tag/v0.1-hackathon) („Hermes – build hackathon”).
- Verificat `app/android/app/build.gradle.kts` (folosește deja `signingConfigs.getByName("debug")` pentru `release`, fără modificări necesare); adăugat `release/` în `.gitignore` ca APK-urile să nu ajungă în git.
- Adăugată secțiunea „APK pentru instalare” în `app/README.md` (link Releases, diferența demo/live, pașii de instalare și permisiuni Android 13+).
- **De știut:** APK-urile sunt semnate cu cheia debug (doar pentru hackathon) și împart același `applicationId` (`com.hermes.hermes_app`); la instalarea pe Android 13+ trebuie permis „Instalare din surse necunoscute” și „Allow restricted settings” înainte de Usage access.


## 2026-12-12 – Smoke test pentru Supabase (#11)
- `scripts/smoke_test.py --base-url <URL>`: verifică `/health`, dacă backend-ul e pe Supabase sau în memorie, și că `POST /screen-time` se citește înapoi. Nu șterge și nu modifică date.
- **De știut:** rulați-l după orice schimbare de chei pe Render. „IN-MEMORY” = lipsesc `SUPABASE_URL` / `SUPABASE_KEY` în Environment; 500 la POST = tabelul `screen_time` nu e ca în `backend/supabase/schema.sql`.

## 2026-12-12 – Script de seed date demo prin API (branch feature/seed-demo)
- `scripts/seed_demo.py`: încarcă datele demo pe 14 zile din `demo_data.dart` (ora României, `Europe/Bucharest`) în orice backend Hermes exclusiv prin endpoint-urile din contract (`POST /goals`, `POST /checkin`, `POST /screen-time`, fără acces direct la Supabase), folosind doar biblioteca standard Python 3.
- Opțiuni `--base-url` (implicit `https://hermes-api-ijen.onrender.com`) și `--reset` (`DELETE /goals/{id}`), timeout 60 s pe prima cerere (`GET /health`, mesaj „Se trezește serverul…”) și rezumat `GET /stats` la final.
- `scripts/README.md`: instrucțiuni de rulare și nota despre pierderea datelor în memorie la redeploy/restart.
- **De știut:** cât backend-ul de pe Render rulează cu baza în memorie, rulați `python scripts/seed_demo.py --reset` înainte de demo (testat local pe `localhost:8000`: mascotă `happy`, 2h recâștigate, Sală 62%, Citit 40%, Instagram 70%).

## 2026-12-12 – Integrare app ↔ backend real (branch feature/integration, #19)
- `config.dart`: adăugate `kApiUrl` (`--dart-define=API_URL=...`) și `kUseRealApi = kApiUrl.isNotEmpty && !kDemoMode` (`DEMO=true` are prioritate).
- `api_service.dart` + `http_api_service.dart`: `ApiService.instance` deleagă la `HttpApiService` când `kUseRealApi` este `true`, păstrând toate semnăturile publice și `dataVersion` neschimbate; `isSimulated` / `screenTimeIsSimulated` sunt `false` pe backend real (dispare eticheta „Date demo”).
- Cold start & erori: prima cerere (și după ~14 min de inactivitate) primește timeout de 60 s și expune `serverWakingUp` → `LoadingView` afișează „Se trezește serverul…”; cererile următoare au 20 s (`POST /chat` 60 s). Erorile HTTP/rețea devin `ApiException` cu mesaj în română + buton „Reîncearcă” (`ErrorView`) pe toate cele 4 ecrane (fără crash și fără SnackBar fals din tab-ul Chat pe Acasă).
- Screen time & nudge-uri: `ScreenTimeService.sync()` trimite la `POST /screen-time` fără bucle de sync; `HttpApiService.getGoals()` actualizează cache-ul `cacheGoalsForNudges`, iar nudge-urile cad pe cache dacă serverul e offline.
- Teste noi (`api_integration_test.dart` + `http_api_service_test.dart`): selecția mock/demo/real, toate endpoint-urile cu `MockClient`, cold start, cache nudge-uri și upload screen time (`flutter analyze --no-pub` 0 erori, `flutter test --no-pub` 63/63).
- **De știut:** pentru rulare cu backend-ul live folosiți `flutter run --dart-define=API_URL=https://hermes-api-ijen.onrender.com` (numele flag-ului este `API_URL`, înlocuind vechiul `API_BASE_URL` nefolosit). Semnăturile `ApiService` și contractul din `docs/api-contract.md` sunt neschimbate.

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
