# Hermes

[![Flutter CI](https://github.com/OlariuRazvanAndrei/hermes-hackathon/actions/workflows/flutter-ci.yml/badge.svg?branch=dev)](https://github.com/OlariuRazvanAndrei/hermes-hackathon/actions/workflows/flutter-ci.yml)
[![Backend CI](https://github.com/OlariuRazvanAndrei/hermes-hackathon/actions/workflows/backend-ci.yml/badge.svg?branch=dev)](https://github.com/OlariuRazvanAndrei/hermes-hackathon/actions/workflows/backend-ci.yml)

**„Celelalte aplicații vor timpul tău. A noastră vrea să ți-l dea înapoi.”**
Hermes este o aplicație Android de Digital Wellbeing cu o mascotă AI originală (**Hermi**) care urmărește screen time-ul real și te ajută să schimbi timpul de pe ecran pe goluri din viața reală printr-un check-in zilnic sub un minut.
Măsoară separat **timpul recâștigat** (față de media ta inițială) și **timpul investit în tine** (activități bifate), fără feed-uri și fără scroll infinit.

## Descarcă aplicația (Android)
| Varianta | Pentru cine | Link |
|----------|-------------|------|
| **Aplicația cu cont** | oricine: îți faci cont, screen time real, Hermi cu AI | [hermes-aplicatie.apk (Google Drive)](https://drive.google.com/file/d/10D1CaQPCdFWToUYMCUIjzXZqcuWLNmk0/view?usp=sharing) |
| **Demo** | prezentare: 14 zile de date demo, funcționează offline | [hermes-demo.apk (Google Drive)](https://drive.google.com/file/d/15FrGQGGBl0XkqQWj7t81M2nR4_ff3-eO/view?usp=sharing) |

<img src="docs/assets/qr-aplicatie.png" alt="Cod QR pentru descărcarea aplicației Hermes cu cont" width="180">

Instalare: Drive poate avertiza că fișierul nu a fost scanat (e mare) → „Descarcă oricum”; Android cere permisiunea de instalare din surse necunoscute. Pentru „Acces la datele de utilizare”, pe Android 13+ poate fi nevoie de Setări → Aplicații → Hermes → ⋮ → „Permite setările restricționate”. Media (și timpul recâștigat) apare după primele 6 zile cu date.

## Tehnologii folosite
**Limbaje:** Dart (aplicația), Kotlin (cod nativ Android: widget pe ecranul principal, cronometru anti-scroll), Python (backend), SQL (schema Postgres).

**Framework-uri:**
- **Flutter 3.50** (aplicația Android, `app/`)
- **FastAPI** (API-ul REST, `backend/`), cu Pydantic și Uvicorn

**Biblioteci principale – aplicație:** `supabase_flutter` (login + sesiune), `http` (apeluri la backend), `usage_stats` (screen time din Android), `workmanager` (verificări în fundal pentru nudge-uri), `flutter_local_notifications` + `timezone` (notificări zilnice, ora României), `home_widget` (widget Android), `shared_preferences` (setări locale), `flutter_animate` (animații), `fl_chart`, `phosphoricons_flutter` (iconițe Phosphor duotone).

**Biblioteci principale – backend:** `supabase` (client Python), `httpx` (apeluri la API-ul AI), `python-dotenv`, `tzdata`, `pytest` (teste).

**API-uri și servicii:**
- **Google Gemini API** (model `gemini-3.5-flash`, cu tool calling), apelat doar din backend; alternativ **Anthropic Claude API**
- **Supabase**: PostgreSQL cu Row Level Security + Supabase Auth (email și parolă)
- **Android UsageStatsManager** (prin `usage_stats`): totaluri zilnice de screen time pe aplicație, fără conținut
- **Render**: hosting pentru backend (https://hermes-api-ijen.onrender.com)
- **GitHub Actions**: CI pentru Flutter (analyze + test) și backend (pytest), plus keep-alive pentru Render

## Documentație tehnică & demo
- **[Arhitectura tehnică (`docs/architecture.md`)](docs/architecture.md)** – diagramă Mermaid, fluxuri (screen time, check-in, `/chat` cu tool calling), calcul baseline & metrici, moduri de rulare, decizii tehnice, securitate și teste
- **[Contractul API (`docs/api-contract.md`)](docs/api-contract.md)** – toate endpoint-urile și payload-urile JSON (`snake_case`)
- **[Scenariul demo (`docs/demo-script.md`)](docs/demo-script.md)** – ghidul de prezentare live și Plan B
- **Backend live (Render):** https://hermes-api-ijen.onrender.com (verificare: [`/health`](https://hermes-api-ijen.onrender.com/health); pe planul free, prima cerere după pauză poate dura 30–60 s)
- **Release-uri:** [GitHub Releases](https://github.com/OlariuRazvanAndrei/hermes-hackathon/releases)

## Structura
```text
app/       aplicația Flutter (Android) – 112 teste (105 unit/widget/integrare + 7 golden)
backend/   API-ul FastAPI (goluri, check-in, statistici, screen time, chat AI) – 35 teste pytest
scripts/   unelte CLI fără dependențe (seed_demo.py, smoke_test.py)
docs/      arhitectură, contract API, scenariu demo, plan, changelog
```

## Cum rulezi

### 1. Backend local (`backend/`)
Necesită Python 3.12+. Fără fișier `.env`, serverul pornește automat cu **baza de date în memorie** și fallback fără AI (ideal pentru testare rapidă).

```bash
cd backend
python -m venv .venv
# Windows (PowerShell): .\.venv\Scripts\Activate.ps1
# Linux / macOS:        source .venv/bin/activate
pip install -r requirements.txt
uvicorn main:app --reload
```

- Verificare: http://localhost:8000/health → `{"status": "ok"}`, documentație interactivă la http://localhost:8000/docs.
- Pentru telefon pe același Wi-Fi: `uvicorn main:app --reload --host 0.0.0.0`.
- Opțional, pentru Supabase + AI (Gemini/Claude): copiază `.env.example` în `.env` (în rădăcină sau în `backend/`) și completează cheile (`SUPABASE_URL`, `SUPABASE_KEY`, `AI_API_KEY`, `AI_PROVIDER`).
- Teste backend: `python -m pytest -q` (din `backend/`). Detalii complete: [backend/README.md](backend/README.md).

### 2. Aplicația Android (`app/`) – cele 3 moduri
Necesită Flutter 3.50.x, Android SDK + NDK `28.2.13676358` și un telefon/emulator conectat (`flutter devices`).

```bash
cd app
flutter pub get
```

1. **Mod mock (implicit – date simulate în memorie, zero apeluri HTTP):**
   ```bash
   flutter run
   ```
   Pornește cu date simulate și eticheta `Date demo`; dacă acorzi *Usage access*, primul upload real înlocuiește screen time-ul simulat.

2. **Mod demo (offline – date fixe pe 14 zile pentru prezentare):**
   ```bash
   flutter run --dart-define=DEMO=true
   ```
   Sare automat peste login și onboarding, nu citește telefonul, nu face apeluri HTTP și activează scurtăturile de prezentare (*long press* pe Hermi → check-in; *long press* pe limita Instagram → nudge). `DEMO=true` are prioritate peste `API_URL`.

3. **Mod backend real (`API_URL` – date persistente, screen time real și chat AI):**
   ```bash
   # Backend-ul live de pe Render:
   flutter run --dart-define=API_URL=https://hermes-api-ijen.onrender.com

   # Sau backend-ul local (telefon pe același Wi-Fi; pe emulator Android folosește 10.0.2.2):
   flutter run --dart-define=API_URL=http://<IP-laptop>:8000
   ```
   Opțional, pentru login cu conturi Supabase, adaugă `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_PUBLISHABLE_KEY=...` (doar cheia publishable/anon, niciodată `service_role`).

- Teste aplicație (din `app/`): `flutter analyze --no-pub` și `flutter test --no-pub`.
- Detalii setup telefon, permisiuni Android 13+/15+ și Laboratorul de test: [app/README.md](app/README.md).
- Populare date demo pe backend / smoke test: [scripts/README.md](scripts/README.md).

## Echipa
| Nume | GitHub | Rol |
|------|--------|-----|
| Vlad | [@VladCosteaSi](https://github.com/VladCosteaSi) | R1: frontend, ecranele de goluri |
| Darius | [@DARIUSQS](https://github.com/DARIUSQS) | R2: chat, mascota, notificări |
| Popescu Alexandru-Augustin | [@alexaugustinp](https://github.com/alexaugustinp) | R3: backend (FastAPI + Supabase) |
| Bogdan | [@Griamo](https://github.com/Griamo) | R4: AI + personalitatea mascotei |
| Olariu Răzvan | [@OlariuRazvanAndrei](https://github.com/OlariuRazvanAndrei) | R5: setup, screen time, integrare, deploy, pitch |

## Cum lucrăm
Planul complet e în [docs/plan.md](docs/plan.md), regulile de contribuție în [CONTRIBUTING.md](CONTRIBUTING.md), iar istoricul schimbărilor în [docs/CHANGELOG.md](docs/CHANGELOG.md).
Task-urile sunt issue-uri pe board: https://github.com/users/OlariuRazvanAndrei/projects/1 (și în tab-ul **Projects** din repo).
Un PR cu „Closes #N” mută automat cardul în Done la merge.
