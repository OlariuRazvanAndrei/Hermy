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

- #19 Pregătirea integrării, branch `feature/real-api` (worktree `hermes-real-api`), comis; PR abia după merge-ul `feature/demo-tools`
  - `app/lib/services/http_api_service.dart`: aceleași metode ca `ApiService`, prin HTTP. **Neconectat** în aplicație.
  - `docs/api-contract.md`: contractul JSON pentru R3/R4. Testat doar cu server simulat, nu cu backend real.
  - Decizie: `percent` la `activity` = check-in-uri făcute / `target`, de la `start_date` (ca în contract).
    Mock-ul din `feature/demo-tools` numără doar ultimele 7 zile: de aliniat.
  - Rămas: confirmarea cu R3/R4 a `GET /checkin`, `GET /chat`, `GET /screen-time` și a autentificării;
    comutarea după merge-ul `feature/demo-tools` (care adaugă în `ApiService` și `isSimulated`, `screenTimeIsSimulated`)

## Urmează
- Integrare `ApiService` cu backend-ul real (când e gata R3)
- Date de demo, buton „Check-in acum”, pitch (Google Doc), video de backup

## Probleme deschise
- De anunțat R3: `/stats` trebuie să aplice aceleași reguli (baseline pe primele 6 zile cu date, fără azi; ora României;
  `today_minutes: null` când nu sunt date pentru azi)
- Acasă arată aceleași cifre simulate, dar fără eticheta „Date demo” (nemodificat, nu era în #18)
- `docs/plan.md:19` încă pomenește „fără TikTok după 22”
- Android 16: comutatorul Usage access poate fi blocat → App info → ⋮ → Allow restricted settings
