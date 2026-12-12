# backend/ – Python + FastAPI

## Structură
```
main.py          aplicația FastAPI, include routerele, erori → 400/404
routers/         goals.py, checkins.py, stats.py, screen_time.py (+ chat.py, R4)
services/        goals.py, checkins.py, screen_time.py, stats.py (logica),
                 db.py (Supabase sau în memorie), auth.py, dates.py, errors.py (+ ai.py, R4)
models.py        modele Pydantic (identice cu tabelele și cu docs/api-contract.md)
supabase/schema.sql  tabelele
tests/           pytest (`python -m pytest -q`)
requirements.txt
```

## Reguli
- Logica (creare gol, check-in, calcul statistici) stă în `services/`. Routerele doar o apelează.
  AI-ul (`services/ai.py`) apelează **aceleași funcții din `services/`** prin tool calling,
  ca să existe o singură cale pentru fiecare acțiune.
- Cheile se citesc din variabile de mediu (`SUPABASE_URL`, `SUPABASE_KEY`, `AI_API_KEY`).
  Niciodată hardcodate.
- Golurile `screen_limit` se evaluează automat din tabelul `screen_time` (nu au check-in manual).
- Răspunsurile de la `/chat` includ și starea mascotei
  (`happy` | `sad` | `neutral` | `excited` | `sleepy`).
- Orice endpoint nou sau schimbat trebuie anunțat echipei de frontend.
- Erorile întorc mesaje clare în română (`{"detail": ...}`), nu stack trace-uri. În `services/` ridici
  `NotFoundError` / `InvalidInputError` (`services/errors.py`), nu `HTTPException`, ca AI-ul să le poată prinde.
- Doar `services/db.py` vorbește cu baza. `user_id` vine mereu din `current_user_id`, niciodată din corpul cererii.

## Comenzi
- `pip install -r requirements.txt` · `uvicorn main:app --reload` · documentație la `/docs` · `python -m pytest -q`
