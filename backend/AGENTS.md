# backend/ – Python + FastAPI

## Structură
```
main.py          aplicația FastAPI, include routerele
routers/         goals.py, checkins.py, stats.py, chat.py, screen_time.py
services/        db.py (Supabase), ai.py (apeluri la modelul AI + tool calling), stats.py
models.py        modele Pydantic (identice cu tabelele)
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
- Erorile întorc mesaje clare (HTTPException cu `detail`), nu stack trace-uri.

## Comenzi
- `pip install -r requirements.txt` · `uvicorn main:app --reload` · documentație la `/docs`
