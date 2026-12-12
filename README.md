# Hermes

[![Flutter CI](https://github.com/OlariuRazvanAndrei/hermes-hackathon/actions/workflows/flutter-ci.yml/badge.svg?branch=dev)](https://github.com/OlariuRazvanAndrei/hermes-hackathon/actions/workflows/flutter-ci.yml)
[![Backend CI](https://github.com/OlariuRazvanAndrei/hermes-hackathon/actions/workflows/backend-ci.yml/badge.svg?branch=dev)](https://github.com/OlariuRazvanAndrei/hermes-hackathon/actions/workflows/backend-ci.yml)

**„Celelalte aplicații vor timpul tău. A noastră vrea să ți-l dea înapoi.”**
Hermes este o aplicație Android de Digital Wellbeing cu o mascotă AI originală (**Hermi**) care urmărește screen time-ul real și te ajută să schimbi timpul de pe ecran pe goluri din viața reală printr-un check-in zilnic sub un minut.
Măsoară separat **timpul recâștigat** (față de media ta inițială) și **timpul investit în tine** (activități bifate), fără feed-uri și fără scroll infinit.

## Documentație tehnică & demo
- **[Arhitectura tehnică (`docs/architecture.md`)](docs/architecture.md)** – diagramă Mermaid, fluxuri (screen time, check-in, `/chat` cu tool calling), calcul baseline & metrici, moduri de rulare, decizii tehnice, securitate și teste
- **[Contractul API (`docs/api-contract.md`)](docs/api-contract.md)** – toate endpoint-urile și payload-urile JSON (`snake_case`)
- **[Scenariul demo (`docs/demo-script.md`)](docs/demo-script.md)** – ghidul de prezentare live (3 min) și Plan B
- **Backend live (Render):** https://hermes-api-ijen.onrender.com (verificare: [`/health`](https://hermes-api-ijen.onrender.com/health); pe planul free, prima cerere după pauză poate dura 30–60 s)
- **APK-uri pre-construite:** [GitHub Releases](https://github.com/OlariuRazvanAndrei/hermes-hackathon/releases) (`hermes-demo.apk` și `hermes-live.apk`)

## Stack
| Parte | Tehnologie |
|-------|------------|
| Aplicația | Flutter (Dart), Android (`app/`) |
| Backend | Python + FastAPI, pe Render (`backend/`) |
| Bază de date + login | Supabase (Postgres cu RLS + Auth) |
| AI | Gemini / Claude API, apelat doar din backend |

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
