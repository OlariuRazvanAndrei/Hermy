# Contractul API (aplicație ↔ backend)

Pentru R3 (`/goals`, `/checkin`, `/stats`, `/screen-time`) și R4 (`/chat`).
Sursa: modelele din `app/lib/models/` (`toJson` / `fromJson`). Clientul: `app/lib/services/http_api_service.dart`.
URL de bază: `https://hermes-api-ijen.onrender.com` (live pe Render, regiune Frankfurt).
Dacă schimbi un câmp aici, anunță echipa: se schimbă și modelul din aplicație.

## Pe scurt

| Metodă | Cale | Request | Răspuns |
|--------|------|---------|---------|
| GET | `/goals` | – | listă de `Goal` |
| POST | `/goals` | `Goal` | `Goal` salvat |
| PUT | `/goals/{id}` | `Goal` complet | `Goal` salvat |
| DELETE | `/goals/{id}` | – | 204, fără corp |
| GET ⚠️ | `/checkin?goal_id=` | – | listă de `Checkin` |
| POST | `/checkin` | `Checkin` | `Checkin` salvat, cu `ai_reply` |
| GET | `/stats` | – | `Stats` |
| GET | `/chat` | – | listă de `ChatMessage` |
| POST | `/chat` | `{"text": "..."}` | `ChatReply` |
| POST ⚠️ | `/chat/goal-draft` | `{"text": "..."}` | `Goal` nesalvat |
| GET ⚠️ | `/screen-time?days=7` | – | listă de `ScreenTimeEntry` |
| POST | `/screen-time` | listă de `ScreenTimeEntry` | 204, fără corp |

⚠️ = **propunere, de confirmat cu R3/R4.** Nu era în lista inițială de endpoint-uri, dar `ApiService` are metodele
`getCheckins`, `getChatHistory` și `getScreenTime`, iar ecranele Chat și Screen time le folosesc pe ultimele două.
`/chat/goal-draft` e nou (R4), pentru „text liber cu AI” din ecranul „Adaugă gol”; `ApiService.createGoalDraft(text)` îl apelează, iar formularul „Gol nou” pune răspunsul în câmpuri (nu salvează).

## Reguli generale
- JSON, UTF-8, câmpuri în `snake_case`. Listele sunt liste simple `[...]`, **nu** `{"goals": [...]}`.
- Trimiteți **toate** câmpurile, cu numele exacte: dacă un câmp lipsește sau e scris greșit, aplicația nu dă eroare,
  ci folosește tăcut o valoare implicită (0, text gol, `neutral`).
- Orice status 2xx înseamnă succes. Căile sunt **fără** `/` la final (`/goals`, nu `/goals/`).
- **Datele** (`date`, `start_date`, `end_date`): `"YYYY-MM-DD"`, fără oră. `sent_at`: ISO 8601.
- **„Azi” înseamnă ziua din România** (`Europe/Bucharest`), nu UTC-ul serverului.
- **id-uri:** aplicația acceptă string sau număr în răspunsuri, dar trimite mereu **string**.
  Dacă în baza de date sunt numere, modelul Pydantic trebuie să accepte `"1"`.
- **Utilizatorul** (propunere, până există login-ul): din `Authorization: Bearer <token Supabase>`.
  Headerul lipsește cât timp aplicația nu are sesiune. Ignorați `user_id` din corpul requestului.
- **Erori:** status 4xx/5xx și `{"detail": "mesaj clar în română"}` (`HTTPException`).
  Aplicația poate afișa `detail` utilizatorului, deci fără detalii tehnice.
- **Timp limită:** 20 s, la `POST /chat` 60 s.

## `/goals`

### Obiectul `Goal`
| Câmp | Tip | Observații |
|------|-----|------------|
| `id` | string | lipsește la creare; îl pune backend-ul |
| `user_id` | string | poate lipsi din request; îl pune backend-ul |
| `title` | string | |
| `type` | `"activity"` \| `"screen_limit"` | |
| `minutes` | int | durata activității sau limita zilnică |
| `app` | string \| null | doar la `screen_limit`, ex: `com.instagram.android` |
| `target` | int | de câte ori |
| `unit` | string | ex: `zile`, `sesiuni` |
| `start_date` | dată | |
| `end_date` | dată \| null | |

### `GET /goals`
Golurile utilizatorului. Fără goluri → `[]`.
```json
[
  {
    "id": "3",
    "user_id": "demo-user",
    "title": "Max 1h pe Instagram",
    "type": "screen_limit",
    "minutes": 60,
    "app": "com.instagram.android",
    "target": 7,
    "unit": "zile",
    "start_date": "2026-12-06",
    "end_date": null
  }
]
```

### `POST /goals`
Request:
```json
{
  "title": "Sala de 3 ori pe saptamana",
  "type": "activity",
  "minutes": 90,
  "app": null,
  "target": 3,
  "unit": "sesiuni",
  "start_date": "2026-12-06",
  "end_date": null
}
```
Răspuns: același obiect, cu `id` și `user_id` completate.

### `PUT /goals/{id}`
Request: obiectul `Goal` **complet** (cu `id`; contează cel din URL). Câmpurile `null` se salvează ca `null`.
Răspuns: golul salvat. Gol inexistent → 404.

### `DELETE /goals/{id}`
Șterge golul **și check-in-urile lui**. Răspuns: 204. Dacă golul nu există, 404 e în regulă: aplicația îl consideră deja șters.

## `/checkin`

### Obiectul `Checkin`
| Câmp | Tip | Observații |
|------|-----|------------|
| `id` | string | lipsește la creare |
| `goal_id` | string | doar goluri `activity` |
| `date` | dată | |
| `done` | bool | |
| `note` | string \| null | |
| `ai_reply` | string \| null | `null` în request; îl completează backend-ul |

### `POST /checkin`
Un singur check-in per gol pe zi: al doilea îl **înlocuiește** pe primul și păstrează `id`-ul. Gol inexistent → 404.

Request:
```json
{
  "goal_id": "1",
  "date": "2026-12-12",
  "done": true,
  "note": null,
  "ai_reply": null
}
```
Răspuns:
```json
{
  "id": "15",
  "goal_id": "1",
  "date": "2026-12-12",
  "done": true,
  "note": null,
  "ai_reply": "Bravo! 90 de minute pentru tine azi."
}
```
Dacă AI-ul nu răspunde, salvați check-in-ul și întoarceți `ai_reply: null`; aplicația afișează „Bifat.”.

### `GET /checkin` ⚠️
Listă de `Checkin`, **cele mai noi primele**. Cu `?goal_id=1`, doar cele ale golului.

## `GET /stats`
```json
{
  "mascot_state": "excited",
  "mascot_message": "Ai recastigat 1h 10m azi. Du-te si fa ceva cu ele!",
  "streak_days": 4,
  "screen_time_today_minutes": 159,
  "baseline_minutes": 229,
  "reclaimed_minutes": 70,
  "invested_minutes": 20,
  "goals": [
    {
      "goal_id": "1",
      "title": "Sala de 3 ori pe saptamana",
      "type": "activity",
      "percent": 66,
      "streak_days": 2,
      "done_today": false,
      "today_minutes": null,
      "limit_minutes": null
    },
    {
      "goal_id": "3",
      "title": "Max 1h pe Instagram",
      "type": "screen_limit",
      "percent": 70,
      "streak_days": 3,
      "done_today": true,
      "today_minutes": 42,
      "limit_minutes": 60
    }
  ]
}
```

| Câmp | Regula |
|------|--------|
| `mascot_state` | `happy` \| `sad` \| `neutral` \| `excited` \| `sleepy` |
| `streak_days` | zile la rând cu cel puțin un gol respectat |
| `screen_time_today_minutes` | suma minutelor de azi, toate aplicațiile |
| `baseline_minutes` | media primelor 6 zile **cu date**, fără azi; 0 dacă nu există nicio zi trecută |
| `reclaimed_minutes` | `max(0, baseline − azi)`; **0 dacă azi nu are date** (necunoscut, nu zero minute) |
| `invested_minutes` | suma `minutes` a golurilor `activity` bifate azi. **Nu se adună** cu `reclaimed_minutes` |

În `goals`, câte un element pentru fiecare gol:

| Câmp | `activity` | `screen_limit` |
|------|------------|----------------|
| `percent` (0–100) | check-in-uri făcute / `target` | minute folosite azi / limită |
| `streak_days` | zile la rând bifate | zile la rând sub limită; zilele fără date nici nu cresc, nici nu rup seria |
| `done_today` | bifat azi | există date pentru azi și minutele ≤ limită |
| `today_minutes` | `null` | minute azi în aplicație; 0 dacă azi are date, dar nu pentru ea; `null` dacă azi nu are date |
| `limit_minutes` | `null` | limita golului |

## `/chat`

### `POST /chat`
Request:
```json
{ "text": "Am fost la sală azi!" }
```
Răspuns (`ChatReply`):
```json
{
  "reply": "Bravo! Am bifat sala. Acum lasă telefonul jos.",
  "mascot_state": "happy",
  "changed_goals": [],
  "checkin_created": true
}
```
- `changed_goals`: golurile create sau editate de mascotă la acest mesaj (obiecte `Goal` complete).
- `checkin_created`: `true` dacă mascota a salvat un check-in.
- Golurile șterse nu au câmp. Aplicația reîncarcă datele după fiecare mesaj, deci nu e nevoie de unul.
- Backend-ul salvează în istoric și mesajul utilizatorului, și răspunsul: aplicația cere `GET /chat` imediat după.
- Mesaj gol sau peste 1000 de caractere → 400.
- Fără AI (cheie lipsă, rețea, cotă depășită) răspunsul vine tot cu 200: textul și starea de la `/stats`.
- `"Check-in acum"` (butonul ascuns) e un mesaj normal: mascota pornește check-in-ul zilnic.
- `"Rezumat săptămânal"` e tot un mesaj normal: mascota rezumă ultimele 7 zile (merge și fără AI, cu un text fix).

### `GET /chat`
Ultimele 100 de mesaje, **cele mai vechi primele**. `mascot_state` apare doar la mesajele mascotei.
```json
[
  {
    "from_user": true,
    "text": "Cred ca ies la o alergare",
    "sent_at": "2026-12-12T18:02:00+02:00"
  },
  {
    "from_user": false,
    "text": "Perfect. Pune telefonul jos!",
    "sent_at": "2026-12-12T18:02:03+02:00",
    "mascot_state": "happy"
  }
]
```
Istoricul stă în tabelul `chat_messages` (`backend/supabase/schema.sql`). Ultimele 20 de mesaje sunt memoria mascotei.

### `POST /chat/goal-draft` ⚠️
Text liber → gol completat de AI, **nesalvat**. Aplicația îl pune în formular, utilizatorul îl verifică
și îl salvează cu `POST /goals` (regula 1: AI-ul doar completează formularul manual).

Request:
```json
{ "text": "vreau la sală 20 de zile, câte o oră" }
```
Răspuns: un `Goal` fără `id` și `user_id`:
```json
{
  "id": null,
  "user_id": null,
  "title": "Sală",
  "type": "activity",
  "minutes": 60,
  "app": null,
  "target": 20,
  "unit": "zile",
  "start_date": "2026-12-12",
  "end_date": null
}
```
AI indisponibil sau text de neînțeles → 400 cu `detail` (ex: „Nu am înțeles golul. Încearcă altfel sau completează-l de mână.”).

## `/screen-time`

### Obiectul `ScreenTimeEntry`
| Câmp | Tip | Observații |
|------|-----|------------|
| `user_id` | string | lipsește din request; îl pune backend-ul |
| `date` | dată | |
| `app` | string | numele pachetului |
| `minutes` | int | totalul zilei, nu diferența față de ultima trimitere |
| `app_label` | string | numele afișat; **câmpul lipsește** din request dacă nu e cunoscut |

### `POST /screen-time`
Aplicația trimite ultimele 7 zile la pornire, la revenirea în aplicație și la refresh.
De aceea, pentru același (`user_id`, `date`, `app`) valoarea nouă o **înlocuiește** pe cea veche (upsert); nu se adună.
Lista poate fi goală: se răspunde tot cu succes.

Request:
```json
[
  {
    "date": "2026-12-12",
    "app": "com.instagram.android",
    "minutes": 42,
    "app_label": "Instagram"
  },
  {
    "date": "2026-12-12",
    "app": "com.example.unknown",
    "minutes": 5
  }
]
```
Răspuns: 204.

### `GET /screen-time?days=7` ⚠️
Intrările din ultimele `days` zile, cu azi inclus, **cele mai multe minute primele**.
Răspuns: listă de `ScreenTimeEntry`, ca mai sus (plus `user_id`; `app_label` poate fi `null`).
