# Backend (Python + FastAPI)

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
3. În rădăcina repo-ului: `cp .env.example .env`, completezi `SUPABASE_URL` și `SUPABASE_KEY`.
4. Repornești `uvicorn`. Mesajul „using the in-memory database” nu mai trebuie să apară.

Cheia `service_role` ocolește regulile de securitate (RLS), de aceea stă **doar** în backend
și backend-ul filtrează singur după `user_id`. Nu o pune niciodată în aplicație sau pe GitHub.

## Teste
```bash
python -m pytest -q          # din backend/, nu au nevoie de Supabase sau internet
```

## Structură
```
main.py             aplicația: include routerele, transformă erorile în 400/404
models.py           modelele Pydantic = JSON-ul din docs/api-contract.md
routers/            goals.py, checkins.py, stats.py, screen_time.py: doar HTTP → apel în services/
services/
  goals.py, checkins.py, screen_time.py   regulile (validare, un check-in pe zi, upsert)
  stats.py          serii, procente, starea mascotei, timp recâștigat / investit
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
Serviciul este configurat ca Render Blueprint în [`render.yaml`](../render.yaml) (rădăcina repo-ului, `rootDir: backend`, `branch: dev`, `autoDeploy: true`).

1. În dashboard-ul Render: **New → Blueprint** → selectezi repo-ul Hermes și apeși **Apply** (creează serviciul `hermes-api`).
2. Completezi cheile (`SUPABASE_URL`, `SUPABASE_KEY`, `AI_API_KEY`) la pasul de creare sau ulterior din **Service → Environment**. Valorile sunt marcate `sync: false` în `render.yaml` și **nu se pun niciodată în repo**.
3. După deploy, verifici `GET https://hermes-api.onrender.com/health` → `{"status": "ok"}`.

De știut pe planul free:
- Serviciul adoarme după ~15 minute de inactivitate; prima cerere după pauză durează **30–60 s**. Înainte de demo, trezește-l cu un apel la `/health`.
- Dacă `SUPABASE_URL` / `SUPABASE_KEY` lipsesc sau sunt lăsate goale, backend-ul pornește cu **baza în memorie** și toate datele se pierd la restart sau la adormire.

## Ce lipsește
- `/chat` și `services/ai.py` (R4). AI-ul apelează funcțiile din `services/goals.py` și `services/checkins.py`, nu baza direct.
- `ai_reply` la check-in e un text fix (`checkin_reply` în `services/checkins.py`), până îl înlocuiește R4.
- Istoricul chat-ului nu are tabel: de decis cu R4.

## Capcane
- Windows cu MSYS2 (`C:\msys64\...\python.exe`): `python` nu are pip și nu poate instala `pydantic`. Instalează Python 3.13 de pe python.org și folosește `py -3.13 -m venv .venv`.
- PowerShell: dacă `Activate.ps1` dă „running scripts is disabled”: `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned`. Dacă dă „could not be loaded”, nu ești în `backend/` sau `.venv` nu s-a creat (`python -m venv .venv`).
- Pe Windows, fusul orar `Europe/Bucharest` are nevoie de pachetul `tzdata` (e în `requirements.txt`).
- `/goals/` cu `/` la final dă redirect 307; aplicația folosește `/goals`.
- Id-urile sunt numere în Supabase, dar ies ca string (`"1"`) în JSON, cum cere aplicația.
