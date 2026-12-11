# Backend (Python + FastAPI)

## Setup (o singură dată)
```bash
cd backend
python -m venv .venv
# Windows: .venv\Scripts\activate    Linux/Mac: source .venv/bin/activate
pip install -r requirements.txt
```
Copiază `../.env.example` în `.env` (în rădăcina repo-ului) și completează valorile.

## Rulare
```bash
uvicorn main:app --reload
```
Documentația API apare automat la http://localhost:8000/docs

## Endpoint-uri planificate
| Endpoint | Ce face |
|----------|---------|
| `/goals` | creează și listează goluri |
| `/checkin` | salvează check-in-ul zilnic |
| `/stats` | serie de zile, % din țintă, starea mascotei |
| `/chat` | conversația cu mascota (AI), cu memorie |
| `/screen-time` | salvează datele de screen time de pe telefon |

## Modelul de date (Supabase)
- `goals`: id, user_id, title, type (activity | screen_limit), minutes, app, target, unit, start_date, end_date
- `checkins`: id, goal_id, date, done, note, ai_reply
- `screen_time`: user_id, date, app, app_label (numele afișat, ex: `Instagram`; poate fi null), minutes
