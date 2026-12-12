# Arhitectura tehnică – Hermes

Document de referință pentru evaluarea tehnică (citire ~10 min), bazat direct pe implementarea din `app/` și `backend/`.

**Principii de arhitectură obligatorii:**
1. **Paritate manuală:** tot ce poate face AI-ul (creare/editare/ștergere gol, check-in) are și un buton sau formular manual în aplicație.
2. **AI-ul nu scrie direct în baza de date:** apelează aceleași funcții de serviciu ca endpoint-urile `/goals` și `/checkin` (tool calling).
3. **Logica de calcul stă în backend:** `/stats` și rezumatul săptămânal se calculează pe server; aplicația doar afișează.
4. **Zero chei secrete în aplicație:** `AI_API_KEY` și cheia `service_role` Supabase există exclusiv în variabilele de mediu ale backend-ului.

---

## 1. Privire de ansamblu

```mermaid
flowchart LR
    subgraph Android["Aplicație Android (Flutter / Dart)"]
        UI["4 ecrane: Acasă · Goluri · Chat · Screen time"]
        API["ApiService (mock / DEMO / HttpApiService)"]
        ST["ScreenTimeService (UsageStats.queryEvents)"]
        Nudge["NudgeRules + WorkManager (15 min, local, fără AI)"]
        AuthClient["AuthService (Supabase Auth, opțional)"]
        UI --> API
        UI --> ST
        ST --> API
        ST --> Nudge
        AuthClient -. "Bearer JWT" .-> API
    end

    subgraph Render["Backend FastAPI (Python, Render Frankfurt)"]
        Routers["Routers: /goals /checkin /stats /screen-time /chat /health"]
        AuthSrv["services/auth.py (JWT → user_id sau DEMO_USER_ID)"]
        Services["Services: goals · checkins · screen_time · stats · weekly · chat"]
        AIClient["services/ai.py (httpx direct)"]
        DBLayer["services/db.py (SupabaseDb / MemoryDb)"]
        Routers --> AuthSrv
        Routers --> Services
        Services --> DBLayer
        Services --> AIClient
    end

    subgraph Supabase["Supabase (Postgres + Auth)"]
        PG["Tabele cu RLS activ: goals · checkins · screen_time · chat_messages"]
        SupaAuth["Supabase Auth"]
    end

    subgraph LLM["AI Provider (doar din backend)"]
        Providers["Gemini (generateContent) sau Claude (Messages)"]
    end

    API -- "HTTPS JSON (snake_case)" --> Routers
    AuthClient -. "Email + parolă (publishable key)" .-> SupaAuth
    DBLayer -- "service_role key" --> PG
    AuthSrv -. "verificare token" .-> SupaAuth
    AIClient -- "AI_API_KEY (server-side)" --> Providers
```

- **Contract API:** JSON UTF-8, chei identice `snake_case` în modelele Flutter (`app/lib/models/`), modelele Pydantic (`backend/models.py`) și tabelele Postgres (`backend/supabase/schema.sql`), documentat în [`docs/api-contract.md`](api-contract.md).
- **Fus orar unic:** toate zilele calendaristice și orele de liniște folosesc ora României (`Europe/Bucharest`), atât în backend (`backend/services/dates.py`), cât și în aplicație (`romaniaDay` / `romaniaHour` în `app/lib/services/screen_time_service.dart`).
- **Deploy live:** `https://hermes-api-ijen.onrender.com` (Render Frankfurt, Python `3.12.8`, plan free, health check `/health`; configurație de referință în [`render.yaml`](../render.yaml)).

---

## 2. Fluxuri de date

### 2.1. Screen time (Android → backend → `/stats` și nudge-uri)

1. **Colectare pe telefon** (`app/lib/services/screen_time_service.dart`): la pornire, revenire în prim-plan și pull-to-refresh (în afara modului `DEMO=true`), `ScreenTimeService.sync()` verifică permisiunea Android `PACKAGE_USAGE_STATS` (fără apeluri suprapuse, prin `_syncInFlight`).
2. **Agregare locală:** `readLastDays(days: 7)` cere evenimente brute pe **8 zile** (`today - 7` până la `now`) prin `UsageStats.queryEvents`, iar funcția pură `aggregateEvents()` calculează minutele per aplicație și zi (ora României), eliminând launcher-ul, `com.android.systemui` și zilele trecute incomplete. Numele prietenoase (`app_label`) se rezolvă local prin `UsageStats.getAppInfo`.
3. **Upload idempotent:** `ApiService.uploadScreenTime()` trimite lista agregată la `POST /screen-time` (`204 No Content`). În `backend/services/screen_time.py` și `db.py`, scrierea este un **upsert** pe cheia primară `(user_id, date, app)`, deci retrimiterea ultimelor 7 zile actualizează valorile fără dublare.
4. **Nudge-uri garantate (inclusiv offline):** blocul `finally` din `_sync()` evaluează local regulile de nudge pe intrările citite chiar și dacă upload-ul eșuează (lipsă internet sau server adormit).
5. **Afișare:** `dataVersion++` notifică ecranele din `IndexedStack`, care reîncarcă `GET /screen-time?days=7` (graficul pe 7 zile + top aplicații) și `GET /stats` (timpul recâștigat și limitele respectate).

### 2.2. Check-in (manual vs prin chat)

Doar golurile de tip `activity` se bifează; golurile `screen_limit` se verifică automat din `screen_time` (încercarea de check-in pe un `screen_limit` întoarce `400` în `backend/services/checkins.py::save_checkin`).

- **Calea manuală (`GoalsScreen`):** utilizatorul apasă **„Bifează azi”** → `ApiService.addCheckin()` → `POST /checkin` → `checkin_service.save_checkin()` verifică proprietarul și tipul golului, adaugă un `ai_reply` determinist (`checkin_reply`, rapid, fără latență LLM) și execută `upsert` pe `(goal_id, date)` (un singur check-in pe gol pe zi; al doilea actualizează și păstrează `id`-ul).
- **Calea prin mascotă (`ChatScreen`):** utilizatorul răspunde în chat (sau apasă chip-ul `Da` / `Nu`) → `POST /chat` → AI-ul apelează unealta `save_checkin` → `_GoalTools._save_checkin()` apelează **exact aceeași funcție** `checkin_service.save_checkin()` (cu validare suplimentară împotriva bifării în viitor).
- În ambele cazuri, `dataVersion++` reîncarcă **Acasă** și **Goluri** cu noua stare a mascotei și noile serii.

### 2.3. `/chat` cu tool calling

```mermaid
sequenceDiagram
    participant App as ChatScreen (Flutter)
    participant Chat as services/chat.py
    participant Stats as stats.py / weekly.py
    participant LLM as Gemini / Claude (ai.py)
    participant Srv as goals.py / checkins.py
    participant DB as SupabaseDb / MemoryDb

    App->>Chat: POST /chat {"text": "Am citit 20 min"}
    Chat->>DB: Citește ultimele 20 mesaje (memorie)
    Chat->>Stats: Calculează /stats + rezumatul pe 7 zile
    Chat->>LLM: System prompt (personalitate + reguli + situația de azi) + memorie + 4 unelte
    LLM-->>Chat: tool_call: save_checkin(goal_id, done=true)
    Chat->>Srv: checkin_service.save_checkin(db, user_id, checkin)
    Srv->>DB: upsert_checkin(goal_id, date)
    Srv-->>Chat: {"ok": true, "checkin": ...}
    Chat->>LLM: Rezultatul uneltei (până la max 5 runde)
    LLM-->>Chat: "[excited] Bravo, cititul e bifat! Lasă telefonul jos."
    Chat->>DB: Salvează perechea (mesaj user + răspuns mascotă) în chat_messages
    Chat-->>App: ChatReply {reply, mascot_state, changed_goals, checkin_created}
```

- **Context complet în system prompt** (`services/chat.py::_situation` + `services/mascot.py`): data și ora României, starea calculată a mascotei, seria, screen time azi vs baseline, timp recâștigat vs timp investit, toate golurile cu `id`-urile lor și statusul de azi, top 5 aplicații de azi și rezumatul ultimelor 7 zile (`services/weekly.py`). AI-ul nu trebuie să ghicească cifre sau `id`-uri.
- **Cele 4 unelte expuse** (`TOOLS` în `services/chat.py`): `create_goal`, `update_goal`, `delete_goal`, `save_checkin`. `_GoalTools` filtrează câmpurile permise (AI-ul nu poate seta `id`, `user_id` sau `start_date`) și nu aruncă excepții către client: erorile de validare (`InvalidInputError`, `NotFoundError`, `ValueError`) se întorc la AI ca `{"ok": false, "error": "..."}` pentru ca mascota să explice natural ce a mers greșit.
- **Starea mascotei:** promptul cere prefixul `[happy|sad|neutral|excited|sleepy]`; `split_state()` îl extrage și cade pe `stats.mascot_state` dacă lipsește.
- **Endpoint auxiliar:** `POST /chat/goal-draft` transformă text liber într-un obiect JSON `Goal` validat cu Pydantic (`ai.complete_json`), **fără să salveze în bază**, pentru precompletarea formularului manual.

---

## 3. Baseline și cele două metrici (separate)

Toate calculele stau în funcția pură `compute_stats()` din [`backend/services/stats.py`](../backend/services/stats.py) (fără DB și fără ceas intern, ușor de testat determinist). Aceleași reguli se aplică și în [`backend/services/weekly.py`](../backend/services/weekly.py) pe ultimele 7 zile.

| Concept | Formulă exactă în cod | Sursă |
|---|---|---|
| **Baseline** (`baseline_minutes`) | Media rotunjită a totalului zilnic de screen time din **primele 6 zile calendaristice cu date anterioare zilei de azi** (`BASELINE_DAYS = 6`). Ziua curentă e exclusă (e încă în curs). Dacă nu există zile anterioare → `0`. | Măsurat (telefon) |
| **Timp recâștigat** (`reclaimed_minutes`) | `max(0, baseline_minutes - screen_time_today_minutes)` dacă există date azi; altfel `0` (lipsa datelor azi = „necunoscut”, nu 0 minute). | Măsurat (telefon) |
| **Timp investit în tine** (`invested_minutes`) | `sum(g.minutes)` pentru toate golurile `activity` cu check-in `done == True` azi. | Declarat (utilizator) |

**De ce nu se adună niciodată:** cele două metrici au surse și definiții diferite (o activitate de 1h poate coincide cu ora în care nu ai stat pe telefon). Adunarea lor ar dubla artificial progresul. Mascota le poate menționa în aceeași propoziție, dar separat.

**Serii, procente și starea mascotei:**
- **Procent `activity`:** `min(100, checkins_done_de_la_start_date * 100 // target)`.
- **Procent `screen_limit`:** `min(100, (today_minutes or 0) * 100 // limit_minutes)`; `done_today = today_minutes is not None and today_minutes <= limit_minutes`.
- **Serii (`streak_days`):** ziua de azi încă deschisă nu rupe seria generală sau a unei activități (se numără de ieri dacă azi nu e bifat încă); la `screen_limit`, zilele fără date nici nu cresc, nici nu rup seria (`limit_streak`).
- **Ordinea de evaluare a stării mascotei (`mascot_mood`):**
  1. `sleepy` — ora României `≥ 23:00` și 0 activități bifate azi;
  2. `excited` — există activități, toate sunt bifate azi și toate limitele de ecran sunt respectate (lipsa datelor azi nu contează ca încălcare);
  3. `happy` — cel puțin o activitate bifată azi;
  4. `sad` — nimic bifat azi, există date azi și `today_minutes > baseline_minutes` (cu `baseline > 0`);
  5. `neutral` — orice altă situație.

---

## 4. Modurile aplicației: `mock`, `DEMO` și `API_URL`

Ecranele apelează exclusiv `ApiService.instance` (semnături înghețate). Sursa de date se alege o singură dată la pornire în [`app/lib/config.dart`](../app/lib/config.dart) și [`app/lib/services/api_service.dart`](../app/lib/services/api_service.dart):

| Mod | Cum îl pornești | Date & rețea | Screen time telefon | Login & Onboarding | Etichetă `Date demo` & scurtături ascunse |
|---|---|---|---|---|---|
| **Mock** *(implicit)* | `flutter run` | Date simulate în memorie (`_legacyMockData`), **0 apeluri HTTP** | Da (la primul upload real înlocuiește datele simulate) | Onboarding activ; Login doar dacă sunt date `SUPABASE_*` | `Date demo` activ (până la upload real pentru screen time); scurtături doar în debug |
| **DEMO** *(prezentare)* | `flutter run --dart-define=DEMO=true` | Date fixe pe 14 zile (`demo_data.dart`), reancorate la miezul nopții RO, **0 apeluri HTTP** | **Oprit complet** (nu cere permisiune, nu face upload, nu pornește WorkManager) | **Sărite ambele** (pornește direct pe Acasă) | `Date demo` activ; scurtături active și în release (`long press` Hermi → check-in, `long press` limită Instagram → nudge) |
| **Backend real** (`API_URL`) | `flutter run --dart-define=API_URL=https://hermes-api-ijen.onrender.com` | Toate apelurile trec prin `HttpApiService` către FastAPI | Da (`POST /screen-time` + nudge-uri locale și în fundal la 15 min) | Onboarding activ; Login activ dacă se pasează `SUPABASE_URL` + `SUPABASE_PUBLISHABLE_KEY` | `Date demo` **ascuns**; scurtături ascunse doar în debug |

- **Regula de prioritate (`useRealApi`):** `DEMO=true` câștigă întotdeauna peste `API_URL` și `SUPABASE_*`, ca datele de prezentare să nu poată fi suprascrise accidental.
- **Cold start pe Render free (`HttpApiService`):** prima cerere a sesiunii și orice cerere după `14 min` de inactivitate primesc timeout de **60 s** (normal: **20 s**; `POST /chat`: mereu **60 s**) și setează `serverWakingUp = true` → UI-ul afișează *„Se trezește serverul…”* în loc de eroare.
- **Mod dual și pe backend (`services/db.py`):** dacă `SUPABASE_URL` și `SUPABASE_KEY` lipsesc, backend-ul pornește automat pe `MemoryDb` (același protocol `Db` ca `SupabaseDb`), permițând dezvoltare locală și `pytest` fără internet.

---

## 5. Decizii tehnice și motivația lor

### 5.1. `queryEvents` în loc de `queryUsageStats` (Android screen time)
- **Problema:** `UsageStatsManager.queryUsageStats(INTERVAL_DAILY, ...)` agregă pe ferestre interne ale sistemului de operare (adesea decalate față de miezul nopții `Europe/Bucharest`, cu durate ce pot depăși 24h sau pot include comportamente inconsistente la ecran stins).
- **Soluția aleasă (`screen_time_service.dart::aggregateEvents`):** citim fluxul brut de evenimente cu `UsageStats.queryEvents` (pe 8 zile ca să prindem ce era deschis la miezul nopții primei zile raportate) și reconstruim sesiunile foreground într-o funcție pură:
  - tratează `ACTIVITY_RESUMED` (1), `ACTIVITY_PAUSED` (2, ignorând pause-urile tardive de la activitatea anterioară din aceeași aplicație), `SCREEN_NON_INTERACTIVE` (16), `SCREEN_INTERACTIVE` (15), `KEYGUARD_HIDDEN` (18), `DEVICE_SHUTDOWN` (26) și `DEVICE_STARTUP` (27 — închide sesiunea la ultimul eveniment dacă a murit bateria);
  - împarte sesiunile care trec peste miezul nopții exact la `00:00 Europe/Bucharest` (cu regula UE de oră de vară/iarnă);
  - exclude launcher-ele (`*launcher*`, `com.miui.home`, `com.sonymobile.home`) și `com.android.systemui`;
  - elimină zilele trecute incomplete (unde primul eveniment e după `00:00` al zilei respective), pentru ca o zi parțială să nu pară fals mică și să strice baseline-ul.

### 5.2. Evaluare locală de nudge-uri fără AI (inclusiv în fundal)
- **Cum funcționează (`nudge_rules.dart`, `nudge_background_service.dart`, `notification_service.dart`):** reguli pure pe telefon pentru golurile `screen_limit` — prag `≥80%` (`near`) și `≥100%` (`exceeded`), maxim un nudge per `(goalId, threshold, zi RO)` salvat în `shared_preferences`, ore de liniște `23:00–08:00`, șabloane în română care propun automat prima activitate nebifată azi (sau *„o plimbare”*).
- **Rulare:** atât la fiecare `ScreenTimeService.sync()`, cât și periodic la **15 minute** prin `workmanager` (într-un isolate de fundal care citește screen time-ul de azi și golurile salvate local în `shared_preferences` la fiecare `getGoals()`).
- **De ce fără AI și fără backend:** funcționează complet offline, nu trezește serverul Render, nu consumă token-uri LLM la fiecare 15 minute, nu depinde de latența rețelei și garantează protecție deterministă împotriva spam-ului.

### 5.3. Fallback `/chat` fără AI (degradare grațioasă)
- **Cum funcționează (`services/ai.py`, `services/chat.py`):** dacă lipsește `AI_API_KEY`, dacă `AI_PROVIDER` e invalid sau dacă apelul HTTP la Gemini/Claude eșuează (`AiError`: rețea, HTTP `≥400`, timeout `25 s` pe apel cu un singur retry, max `50 s` pe tot răspunsul, filtru de siguranță, >5 runde de tool calling), `POST /chat` **nu întoarce eroare 500**:
  - dacă utilizatorul a cerut rezumatul săptămânal (`rezumat` / `cum a fost saptamana`), răspunde cu `weekly_service.weekly_message(...)`;
  - altfel răspunde cu mesajul și starea calculate de `/stats`;
  - dacă eroarea AI a apărut *după* ce o unealtă salvase deja un gol sau un check-in (`tools.changed_anything`), evită mesajul `/stats` (acum învechit) și întoarce un mesaj sigur (`AI_DOWN_REPLY`) împreună cu `changed_goals` și `checkin_created`, ca aplicația să reflecte imediat schimbarea.
- **De ce:** aplicația rămâne complet utilizabilă la demonstrație și în producție indiferent de cota sau disponibilitatea furnizorului AI.

### 5.4. Client AI minimal fără SDK-uri (`httpx`) și comutare de provider
- `backend/services/ai.py` implementează atât `GeminiClient`, cât și `ClaudeClient` peste HTTP simplu cu `httpx` (~210 linii, un singur fișier), selectați din `.env` prin `AI_PROVIDER` (`gemini` sau `claude`) și `AI_MODEL`. Fără SDK-uri grele, ușor de inspectat și schimbat în caz de limită de rată la hackathon.

---

## 6. Securitate și confidențialitate

### Ce date pleacă de pe telefon (și ce rămâne strict local)
- **Pleacă spre backend (doar cu `API_URL` activ, niciodată în `mock`/`DEMO`):**
  - totaluri zilnice agregate per aplicație (`date`, `app`, `app_label`, `minutes`), fără timestamp-uri individuale de sesiune;
  - golurile, check-in-urile și mesajele scrise explicit de utilizator în Chat.
- **Nu pleacă niciodată de pe telefon:** conținutul din alte aplicații, mesaje/notificări din alte aplicații, launcher/System UI, contacte, locație. Setările de notificare zilnică, tema, starea onboarding-ului, cache-ul local de goluri și cheile `alreadySent` pentru nudge-uri rămân în `shared_preferences`.

### Gestionarea secretelor și autentificarea
- **Fără secrete în client sau în Git:** `.env` este ignorat de `.gitignore`; `AI_API_KEY` și `SUPABASE_KEY` (`service_role`) există doar pe server (Render → Environment). Dacă login-ul este activat, aplicația primește la build prin `--dart-define` doar `SUPABASE_URL` și cheia publică `SUPABASE_PUBLISHABLE_KEY` (publishable/anon), niciodată `service_role`.
- **Row Level Security (RLS):** toate cele 4 tabele din [`backend/supabase/schema.sql`](../backend/supabase/schema.sql) (`goals`, `checkins`, `screen_time`, `chat_messages`) au `ENABLE ROW LEVEL SECURITY` fără politici publice, deci cheia publishable din aplicație nu poate citi/scrie direct tabelele.
- **Verificarea identității pe backend (`services/auth.py`):** la fiecare cerere cu `Authorization: Bearer <JWT>`, backend-ul validează token-ul prin `Supabase Auth` (`db.user_id_from_token`) și întoarce `401` dacă a expirat/e invalid; fără header (modul fără conturi) folosește `DEMO_USER_ID`. `user_id` din corpul request-ului este ignorat, iar toate interogările filtrează explicit după `user_id`-ul rezolvat pe server.
- **Permisiuni Android (`app/android/app/src/main/AndroidManifest.xml`):** doar 4 permisiuni — `INTERNET`, `PACKAGE_USAGE_STATS` (acordată manual de utilizator în Setări), `POST_NOTIFICATIONS` (Android 13+) și `RECEIVE_BOOT_COMPLETED` (pentru a păstra notificarea zilnică după restart).

---

## 7. Testare și CI

Cifrele de mai jos sunt obținute prin rularea efectivă a suitelor (`pytest` în `backend/`, `flutter test --no-pub` în `app/`):

| Componentă | Comandă | Teste | Ce acoperă |
|---|---|---:|---|
| **Backend** (`backend/tests/`) | `python -m pytest` | **35** *(35/35 trecute)* | `test_api.py` (7: CRUD goluri, validare, upsert check-in/screen-time, cascade delete), `test_stats.py` (8: baseline 6 zile, metrici separate, serii, ordine stări mascotă), `test_chat.py` (11: tool calling, memorie, fallback fără AI, goal-draft), `test_ai.py` (4: bucle tool calling Gemini/Claude, parsing JSON, env), `test_weekly.py` (5: cifre pe 7 zile, rezumat fără AI). Rulează 100% offline pe `MemoryDb` + AI simulat. |
| **App – unit, widget & integrare** (`app/test/`) | `flutter test --no-pub --exclude-tags golden` | **105** *(105/105 trecute)* | 18 fișiere: agregare `queryEvents` + fus orar RO, selecție moduri `mock`/`DEMO`/`API_URL`, `HttpApiService` (cold start 60 s, erori RO, cache nudge-uri), reguli nudge + worker fundal, notificări zilnice, login (`FakeAccounts`), onboarding, mascotă, widget tests pentru cele 4 ecrane și polish/dark theme. |
| **App – golden tests** (`app/test/screens/goldens_test.dart`) | `flutter test --no-pub --tags golden` | **7** | 4 capturi pe tema de zi (`acasa`, `goluri`, `chat`, `screen-time`) + 3 pe tema de noapte (`acasa-dark`, `goluri-dark`, `screen-time-dark`) la `412×915 dp` @2x cu ceas fix (`2026-12-12 14:00` RO) și `disableAnimations: true`. Sărite automat când `CI` este setat (diferențe de randare Windows vs Linux). *(Notă: după înlocuirea mascotei cu hamsterul în PR #62, 3 imagini golden cu mascota — `acasa`, `chat`, `acasa-dark` — necesită regenerare locală cu `flutter test --no-pub --update-goldens --tags golden`.)* |
| **Total automatizat** | — | **147** | 35 backend + 112 Flutter (105 unit/widget/integrare + 7 golden) |

### GitHub Actions & verificări operaționale
- **Backend CI** (`.github/workflows/backend-ci.yml`): `ubuntu-latest`, Python `3.12`, cache `pip`, rulează `python -m pytest -q` pe PR spre `dev`/`main` și push pe `dev` când se modifică `backend/**` (fără secrete).
- **Flutter CI** (`.github/workflows/flutter-ci.yml`): `ubuntu-latest`, Flutter `3.50.3` stable, cache SDK/pub, rulează `flutter pub get` → `flutter analyze` → `flutter test` pe PR spre `dev`/`main` și push pe `dev` când se modifică `app/**` (fără secrete; golden tests sărite automat prin env `CI`).
- **Keep Backend Alive** (`.github/workflows/keep-alive.yml`): apelează `/health` la fiecare 10 minute (`*/10 * * * *`) + declanșare manuală (`workflow_dispatch`) pentru a preveni cold start-ul de pe planul free Render în timpul hackathon-ului.
- **Verificare producție:** [`scripts/smoke_test.py`](../scripts/smoke_test.py) verifică `/health`, dacă backend-ul folosește Supabase sau `MemoryDb` și dacă `POST /screen-time` se citește înapoi fără să modifice datele.
