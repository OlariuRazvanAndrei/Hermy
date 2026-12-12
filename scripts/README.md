# Scripturi

## `seed_demo.py`

Umple un backend Hermes cu aceleași date demo pe 14 zile ca `app/lib/services/demo_data.dart` (ora României, `Europe/Bucharest`), exclusiv prin endpoint-urile din `docs/api-contract.md` (`POST /goals`, `POST /checkin`, `POST /screen-time`, fără acces direct la Supabase).

Nu necesită pachete externe — folosește doar biblioteca standard Python 3.

### Ce încarcă
- **Screen time (14 zile):** scade de la 5h (baseline = primele 6 zile, 300 min) la 3h azi (180 min → **2h recâștigate**), pe Instagram, TikTok, YouTube, WhatsApp și Chrome.
- **Goluri:** `Sală` (60 min, target 16, bifat azi → 62%, serie 3 zile), `Citit` (20 min, target 25, nebifat azi → 40%, serie 5 zile), `Max 60 min Instagram` (limită 60 min, 42 min azi → 70%, serie 4 zile).
- La final apelează `GET /stats` și afișează starea mascotei, timpul recâștigat și procentele pe goluri.

### Rulare

Pe backend-ul live de pe Render (URL-ul implicit `https://hermes-api-ijen.onrender.com`):
```bash
python scripts/seed_demo.py --reset
```

Pe un backend local pornit din `backend/` (`uvicorn main:app`):
```bash
python scripts/seed_demo.py --base-url http://localhost:8000 --reset
```

### Opțiuni
- `--base-url URL` – adresa backend-ului (implicit `https://hermes-api-ijen.onrender.com`).
- `--reset` – șterge golurile existente (`DELETE /goals/{id}`, împreună cu check-in-urile lor) înainte de a crea datele demo.

### Atenție înainte de demo
- **Datele în memorie se pierd la redeploy, restart sau adormire** (cât timp Render rulează fără `SUPABASE_URL`/`SUPABASE_KEY`). Rulează din nou `python scripts/seed_demo.py --reset` cu câteva minute înainte de prezentare.
- **Cold start pe Render free:** prima cerere (`GET /health`) poate dura 30–60 s; scriptul așteaptă până la 60 s cu mesajul `Se trezește serverul…`.
- Folosește `--reset` când rulezi din nou pe aceeași bază, altfel `POST /goals` va crea goluri duplicate.

## `smoke_test.py`

Verifică un backend pornit (#11): `/health`, dacă folosește **Supabase sau baza în memorie** (un token fals primește 401 doar de la Supabase) și că `POST /screen-time` se citește înapoi. Retrimite un rând existent neschimbat (upsert): nu șterge și nu modifică date. Doar biblioteca standard.

```bash
python scripts/smoke_test.py --base-url https://hermes-api-ijen.onrender.com
```
- `IN-MEMORY` → lipsesc `SUPABASE_URL` / `SUPABASE_KEY` în Render → Environment.
- 500 la POST → tabelul `screen_time` nu e ca în `backend/supabase/schema.sql`.
- Tabel gol → nu scrie nimic; cu `--allow-test-row` adaugă un rând de 0 minute azi pentru `hermes.smoke_test`.
