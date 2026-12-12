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

## `build_release.ps1`

Script PowerShell (Windows) care construiește ambele APK-uri release Android din `app/` (`flutter clean` → `flutter pub get` → două build-uri release) și le copiază în `dist/` (în rădăcina repo-ului) cu data în nume. Se oprește imediat cu mesaj clar în română dacă un pas eșuează (`$ErrorActionPreference = 'Stop'` și verificarea codului de ieșire după fiecare comandă `flutter`).

### Rulare
Din rădăcina repo-ului, în PowerShell:
```powershell
.\scripts\build_release.ps1
```

Dacă Windows blochează rularea scripturilor locale (ExecutionPolicy):
```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\build_release.ps1
```

Opțional, pentru alt URL de backend la build-ul live:
```powershell
.\scripts\build_release.ps1 -ApiUrl https://hermes-api-ijen.onrender.com
```

### Ce iese
În `dist/` (la final scriptul afișează căile complete și dimensiunile în MB):
- `dist/hermes-demo-AAAA-LL-ZZ.apk` (`--dart-define=DEMO=true`) – mod demo offline cu date simulate pe 14 zile și scurtăturile de prezentare.
- `dist/hermes-live-AAAA-LL-ZZ.apk` (`--dart-define=API_URL=https://hermes-api-ijen.onrender.com`) – conectat la backend-ul live de pe Render.

### Reguli și livrare către juriu
- **APK-urile nu se comit în git** (`dist/` este deja în `.gitignore`).
- **Pentru juriu:** urcă APK-urile din `dist/` pe **Google Drive** cu **link public** („Oricine are linkul – Cititor”) și generează un **cod QR** pentru link (de pus în prezentare, ca juriul să poată instala rapid aplicația pe Android).
