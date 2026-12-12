# Hermes Hackathon – instrucțiuni pentru agenții AI

Proiectul echipei Hermes pentru un hackathon cu tema **Digital Wellbeing**.
Ideea: **schimbă timpul de pe ecran pe viața reală** („Celelalte aplicații vor timpul tău.
A noastră vrea să ți-l dea înapoi.”). Aplicație Android cu o **mascotă AI** (un animăluț) care
urmărește screen time-ul și reacționează la el, propune goluri din viața reală ca alternative
la ecran și face un check-in zilnic scurt. Metrica principală: **timpul recâștigat**.
Screen time-ul e parte din MVP, nu un bonus.

Planul complet: `docs/plan.md`. Task-urile: issue-urile din repo (prefix `[R1]`…`[R5]` = rolul).

## Stack
- `app/`: Flutter (Dart), doar Android
- `backend/`: Python + FastAPI
- Supabase: bază de date + login
- AI: Gemini/Claude API, apelat DOAR din backend

## Reguli de arhitectură (obligatorii)
1. **Tot ce poate face AI-ul poate face și utilizatorul manual.** Orice acțiune a mascotei
   (creare/editare/ștergere gol, check-in) are și un buton sau formular în aplicație.
2. **AI-ul nu scrie direct în baza de date.** Apelează aceleași funcții ca endpoint-urile
   `/goals` și `/checkin` (tool calling).
3. **Logica de calcul stă în backend** (`/stats`: serie de zile, % din țintă, starea mascotei).
   Aplicația doar afișează.
4. **Fără chei API, parole sau URL-uri secrete în cod.** Totul din `.env`
   (vezi `.env.example`). Aplicația Flutter nu conține nicio cheie de AI.
5. **Aplicația însăși se folosește puțin:** fără feed-uri, fără scroll infinit, check-in sub un minut.
   Mascota îl trimite pe utilizator afară din aplicație („Gata, du-te la sală!”).
6. Mascota e un **personaj original**, nu un personaj existent (fără Pokémon, Disney etc.).

## Modelul de date (Supabase) – nu-l schimba fără acordul echipei
- `goals`: id, user_id, title, **type** (`activity` | `screen_limit`), **minutes** (durata activității sau limita), **app** (doar la `screen_limit`, ex: `com.instagram.android`), target, unit, start_date, end_date
- `checkins`: id, goal_id, date, done, note, ai_reply
- `screen_time`: user_id, date, app, app_label (numele afișat, ex: `Instagram`; poate fi null), minutes
- `chat_messages`: id, user_id, from_user, text, mascot_state (doar la mesajele mascotei), sent_at

Stările mascotei: `happy`, `sad`, `neutral`, `excited`, `sleepy`.

## Două tipuri de goluri și două metrici (nu le amesteca)
- **`activity`** (ex: „sală 2 ore zilnic”): se bifează la check-in (chat sau buton). Declarat de user.
- **`screen_limit`** (ex: „max 1h Instagram pe zi”): se verifică **automat** din screen time, fără bifat.
- **Timp recâștigat** = baseline screen time (media primelor zile) − screen time-ul de azi, minim 0. Măsurat de telefon.
- **Timp investit în tine** = suma minutelor din golurile `activity` bifate. Declarat.
- Cele două metrici **nu se adună** niciodată. Mascota le poate menționa împreună în text.

## Stil de cod (toți agenții, toate rolurile)
Scop: codul arată ca scris de o singură persoană și îl poți explica juriului. Copiază stilul fișierelor existente.

**Comun**
- Cod, nume, comentarii, commit-uri: **engleză**. Textele afișate userului și `detail` din erori: **română**.
- Nume care spun ce fac (`getStats`, `current_streak`), fără prescurtări (`g`, `tmp`, `data2`). Funcții scurte, un singur rol.
- Comentezi **de ce**, nu ce. Fără cod comentat lăsat în urmă, fără `print` de debug în PR.

**Dart / Flutter (`app/`)**
- Fișiere `snake_case.dart` (`goal_card.dart`); clase și enum-uri `PascalCase`; variabile, funcții, valori de enum `camelCase`; private cu `_`.
- Un ecran per fișier în `screens/` (`XxxScreen`), widget-uri refolosibile în `widgets/`, modele în `models/`, tot ce e I/O în `services/`.
- Import `package:material_ui/material_ui.dart`, NU `flutter/material.dart`. Importurile din proiect: relative (`../models/goal.dart`).
- Modele imutabile (`final`, constructor `const`) cu `fromJson` / `toJson`. Cheile JSON în `snake_case`, conversia se face doar acolo (`userId` ↔ `user_id`).
- `const` unde se poate, `setState` / `ChangeNotifier` pentru stare. `flutter analyze` fără erori înainte de PR.

**Python / FastAPI (`backend/`)**
- PEP 8: fișiere, funcții, variabile `snake_case`; clase `PascalCase`; constante `UPPER_CASE`. Indentare 4 spații.
- Type hints pe toate funcțiile (`def get_goal(goal_id: str) -> Goal:`). Modelele Pydantic în `models.py`.
- Un router per resursă în `routers/` (`goals.py`, `checkins.py`, `stats.py`, `screen_time.py`, `chat.py`), fiecare cu `APIRouter(prefix=..., tags=[...])`.
- Routerele sunt subțiri: validare + apel în `services/`. Logica și accesul la Supabase stau doar în `services/`.
- Câmpurile JSON sunt **exact** cele din `docs/api-contract.md` (`snake_case`, aceleași nume ca în modelele Flutter și în tabele). Fără alias-uri `camelCase`.
- Erori cu `HTTPException(status_code=..., detail="mesaj în română")`; config doar din variabile de mediu.

## Git
- Lucrezi pe `feature/<ce-faci>`, pornit din `dev`. PR spre `dev`. Niciodată direct pe `main`.
- Commit-uri mici, format: `feat: ...`, `fix: ...`, `docs: ...`, `refactor: ...`, `chore: ...`
- Înainte de commit: verifică să nu fie fișiere `.env`, chei sau fișiere de build.
- Nu face `git push --force` și nu rescrie istoricul.

## Documentație (obligatoriu la fiecare schimbare)
Codul fără documentație nu e „gata”. Colegii (și agenții lor) trebuie să poată folosi ce ai făcut fără să te întrebe.
- **Unde documentezi** (doar locul potrivit, fără dubluri):
  - `app/README.md` / `backend/README.md`: cum se instalează, rulează și folosește partea respectivă; structura; probleme cunoscute
  - `docs/api-contract.md`: orice schimbare de endpoint sau de JSON (și anunți echipa)
  - `AGENTS.md`: reguli și decizii noi de echipă, modelul de date
  - `docs/changelog/AAAA-LL-ZZ-<branch>.md`: **un fișier nou pentru fiecare PR** (vezi `docs/changelog/README.md`); nu edita `docs/CHANGELOG.md` direct.
- **Ce documentezi:** ce face, cum se folosește (comanda exactă), ce trebuie configurat, ce a rămas nefăcut, capcanele găsite pe drum.
- **Ce NU:** nu explica fiecare linie de cod și nu crea fișiere noi de documentație dacă există deja locul potrivit.
- **Scurt și concret:** comenzi exacte, căi exacte, fără text de umplutură.
- Înainte de PR verifică: documentația din zona atinsă mai e adevărată? Dacă nu, o actualizezi în același PR.

## Cum lucrezi cu echipa
- Rămâi în zona task-ului curent. Nu modifica fișierele altui rol fără să spui
  (ex: dacă lucrezi pe `app/`, nu schimba `backend/` din proprie inițiativă).
- Dacă o schimbare afectează pe altcineva (model de date, endpoint, nume de funcție),
  oprește-te și spune clar ce trebuie anunțat echipei.
- Preferă soluții simple care merg azi în locul celor elegante care merg mâine. E hackathon.
- După fiecare schimbare, explică pe scurt **ce** ai făcut și **de ce**: autorul trebuie
  să poată explica codul juriului.
- Comentariile din cod și mesajele de commit: în engleză. Explicațiile pentru om: în română.
