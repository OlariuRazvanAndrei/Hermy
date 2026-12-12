# Backend (Python + FastAPI)

[![Backend CI](https://github.com/OlariuRazvanAndrei/hermes-hackathon/actions/workflows/backend-ci.yml/badge.svg?branch=dev)](https://github.com/OlariuRazvanAndrei/hermes-hackathon/actions/workflows/backend-ci.yml)

Contractul JSON (ce primește și ce întoarce fiecare endpoint): `docs/api-contract.md`.

## Setup (o singură dată)
```bash
cd backend
python -m venv .venv
# Windows (PowerShell): .\.venv\Scripts\Activate.ps1   Linux/Mac: source .venv/bin/activate
pip install -r requirements.txt
```

## Rulare
```bash
uvicorn main:app --reload            # din backend/
```
- http://localhost:8000/docs: toate endpoint-urile, le poți încerca direct din browser („Try it out”).
- http://localhost:8000/health: `{"status": "ok"}` dacă serverul merge.
- Fără `.env` pornește cu **baza de date în memorie** (datele dispar la restart). Bun pentru încercări și teste.
- De pe telefon (aceeași rețea Wi-Fi): `uvicorn main:app --reload --host 0.0.0.0`, apoi în app `http://<IP-ul laptopului>:8000`.

## Conectarea la Supabase
1. Supabase → proiectul → **SQL Editor** → lipești `supabase/schema.sql` → **Run** (o singură dată).
2. **Project Settings → API**: copiezi `Project URL` și cheia **`service_role`** (nu `anon`).
3. `cp .env.example .env` în rădăcina repo-ului **sau** în `backend/` (merg ambele; dacă există amândouă, `backend/.env` are prioritate), completezi `SUPABASE_URL` și `SUPABASE_KEY`.
4. Repornești `uvicorn`. Mesajul „using the in-memory database” nu mai trebuie să apară.

Cheia `service_role` ocolește regulile de securitate (RLS), de aceea stă **doar** în backend
și backend-ul filtrează singur după `user_id`. Nu o pune niciodată în aplicație sau pe GitHub.

## Teste
```bash
python -m pytest -q          # din backend/, nu au nevoie de Supabase sau internet
```
PR-urile care ating `backend/` rulează `pytest` automat prin GitHub Actions (`.github/workflows/backend-ci.yml`, fără secrete, pe baza în memorie).

## Structură
```
main.py             aplicația: include routerele, transformă erorile în 400/404
models.py           modelele Pydantic = JSON-ul din docs/api-contract.md
routers/            goals.py, checkins.py, stats.py, screen_time.py, chat.py: doar HTTP → apel în services/
services/
  goals.py, checkins.py, screen_time.py   regulile (validare, un check-in pe zi, upsert)
  stats.py          serii, procente, starea mascotei, timp recâștigat / investit
  chat.py           /chat: contextul pentru AI, uneltele (tool calling), istoricul; text liber → gol
  ai.py             apelul la Gemini sau Claude (HTTP simplu cu httpx)
  weekly.py         rezumatul săptămânal: timp recâștigat/investit pe 7 zile, cel mai bun și cel mai slab gol
  mascot.py         ce i se spune AI-ului: personalitatea lui Hermi și regulile
  db.py             singurul fișier care vorbește cu baza: SupabaseDb sau MemoryDb
  auth.py           cine face cererea (token Supabase sau DEMO_USER_ID)
  dates.py          „azi” = ziua din România
  errors.py         NotFoundError (404), InvalidInputError (400)
supabase/schema.sql tabelele
tests/              pytest
```
Drumul unei cereri: `router` → `services/<resursă>.py` (reguli) → `services/db.py` (bază) → înapoi ca model Pydantic → JSON.

## Utilizatorul
Până există login în aplicație, cererile vin fără header și toate datele sunt ale lui `DEMO_USER_ID` (implicit `demo-user`).
Când aplicația trimite `Authorization: Bearer <token Supabase>`, backend-ul întreabă Supabase Auth al cui e tokenul.
Token invalid → 401 „Sesiunea a expirat”.

## Deploy (Render)
Backend-ul este live la `https://hermes-api-ijen.onrender.com` (regiune **Frankfurt**, Python `3.12.8`, plan free, `rootDir: backend`, `branch: dev`, `autoDeploy: true`, health check `/health`).

> **Important:** Serviciul există deja, creat din dashboard. **NU aplica `render.yaml` ca Blueprint**, ar crea un al doilea serviciu. Fișierul [`render.yaml`](../render.yaml) din rădăcina repo-ului este păstrat doar ca referință.

- **Chei și variabile:** `SUPABASE_URL`, `SUPABASE_KEY` și `AI_API_KEY` se completează doar în dashboard-ul Render (**Service → Environment**), niciodată în repo.
- **Verificare:** `GET https://hermes-api-ijen.onrender.com/health` → `{"status": "ok"}`.
- **Verificare Supabase (#11):** `python scripts/smoke_test.py --base-url https://hermes-api-ijen.onrender.com` (detalii în `scripts/README.md`).
- **Planul free (cold start):** serviciul adoarme după ~15 minute de inactivitate; prima cerere după pauză durează **30–60 s**. Înainte de demo, trezește-l cu un apel la `/health`.
- **Keep-alive (GitHub Actions):** `.github/workflows/keep-alive.yml` apelează `/health` la fiecare 10 minute (și manual prin `workflow_dispatch`, fără secrete) ca să țină serviciul treaz. Se poate dezactiva din tab-ul **Actions** după hackathon.
- **Date în memorie:** cât timp `SUPABASE_URL` / `SUPABASE_KEY` lipsesc (sau sunt goale) din **Environment**, backend-ul folosește baza în memorie — **la fiecare redeploy, restart sau adormire datele se pierd**, până se pun cheile Supabase în Environment.

## AI-ul (chat-ul cu mascota)
- În `.env`: `AI_API_KEY`, `AI_PROVIDER` (`gemini` sau `claude`, implicit `gemini`), opțional `AI_MODEL`.
- Fără `AI_API_KEY` totul merge, dar mascota răspunde cu textul de la `/stats` și `/chat/goal-draft` dă 400.
- AI-ul nu scrie în bază: uneltele din `services/chat.py` (`create_goal`, `update_goal`, `delete_goal`, `save_checkin`)
  apelează aceleași funcții ca `/goals` și `/checkin`. Erorile lor (ex: „Golul nu există.”) se întorc la AI ca text.
- AI-ul primește în system prompt situația de azi (goluri cu id-uri, bifat/nebifat, screen time, top 5 aplicații)
  și ultimele 20 de mesaje ca memorie. Starea mascotei o alege AI-ul (`[happy] ...` la începutul răspunsului);
  dacă lipsește, rămâne cea de la `/stats`.
- Rezumatul săptămânal: cifrele (ultimele 7 zile, azi inclus) se calculează în `services/weekly.py` și intră în contextul AI-ului.
  Userul scrie „Rezumat săptămânal” în chat; fără AI răspunde `weekly_message()`.
- Personalitatea e în `services/mascot.py` → `PERSONALITY` (Hermi, hamsterul cu lăstar). `MASCOT_NAME` trebuie să fie același cu `kMascotName` din `app/lib/config.dart` (un test verifică).
- Check-in-ul întreabă de o singură activitate pe mesaj, cu o întrebare care se termină cu „?”, ca butoanele „Da” / „Nu” din chat să aibă un singur sens.
- Testare fără telefon: `/docs` → `POST /chat` → „Try it out”. Erorile AI-ului apar doar în logul serverului.
- Timpi (`services/ai.py`): max 25 s pe un apel, un retry dacă apelul expiră, max 50 s pe tot răspunsul (aplicația așteaptă 60 s). Gemini 3+ primește `thinkingConfig.thinkingLevel: "low"` (implicit e `medium`, prea lent pentru 2-3 propoziții); modelele `gemini-1`/`gemini-2` nu (dau 400). În log: `AI call timed out, retrying once`, apoi `timed out twice` sau `out of time` dacă tot pică.
- Supabase: rulează din nou `supabase/schema.sql` (are tabelul nou `chat_messages`; `create table if not exists` nu strică nimic).

## Ce lipsește
- `ai_reply` la check-in e un text fix (`checkin_reply` în `services/checkins.py`). Un apel la AI aici ar încetini fiecare bifare.
- Testat doar cu AI simulat: formatul cererilor e cel din documentația Gemini/Claude, dar nu a rulat încă cu o cheie reală.

## Capcane
- Windows cu MSYS2 (`C:\msys64\...\python.exe`): `python` nu are pip și nu poate instala `pydantic`. Instalează Python 3.13 de pe python.org și folosește `py -3.13 -m venv .venv`.
- PowerShell: dacă `Activate.ps1` dă „running scripts is disabled”: `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned`. Dacă dă „could not be loaded”, nu ești în `backend/` sau `.venv` nu s-a creat (`python -m venv .venv`).
- Pe Windows, fusul orar `Europe/Bucharest` are nevoie de pachetul `tzdata` (e în `requirements.txt`).
- `/goals/` cu `/` la final dă redirect 307; aplicația folosește `/goals`.
- Id-urile sunt numere în Supabase, dar ies ca string (`"1"`) în JSON, cum cere aplicația.
