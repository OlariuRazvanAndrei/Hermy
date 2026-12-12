# Hermes Hackathon

**Tema:** Digital Wellbeing

## Ideea
**„Celelalte aplicații vor timpul tău. A noastră vrea să ți-l dea înapoi.”**

Aplicație Android care te ajută să schimbi timpul de pe ecran pe viața reală.
O **mascotă AI** (un animăluț) urmărește cât stai pe telefon (screen time) și reacționează:
e obosită și tristă după 3 ore de scroll, plină de energie când lași telefonul jos.
Îți setezi goluri din viața reală, ca alternative la ecran (ex: „în loc de o oră de Instagram, 20 de minute de citit”),
iar o dată pe zi mascota face un check-in scurt (sub un minut) și îți salvează progresul.
Metrica principală e **timpul recâștigat**: câte ore ai luat înapoi de la telefon și ce ai făcut cu ele.
Aplicația însăși e gândită să fie folosită puțin: fără feed-uri, fără scroll infinit.

## Echipa
| Nume | GitHub | Rol |
|------|--------|-----|
| Vlad | [@VladCosteaSi](https://github.com/VladCosteaSi) | R1: frontend, ecranele de goluri |
| Darius | [@DARIUSQS](https://github.com/DARIUSQS) | R2: chat, mascota, notificări |
| Popescu Alexandru-Augustin | [@alexaugustinp](https://github.com/alexaugustinp) | R3: backend (FastAPI + Supabase) |
| Bogdan | [@Griamo](https://github.com/Griamo) | R4: AI + personalitatea mascotei |
| Olariu Răzvan | [@OlariuRazvanAndrei](https://github.com/OlariuRazvanAndrei) | R5: setup, screen time, integrare, deploy, pitch |

## Stack
| Parte | Tehnologie |
|-------|------------|
| Aplicația | Flutter (Dart), Android |
| Backend | Python + FastAPI, pe Render |
| Bază de date + login | Supabase |
| AI | Gemini / Claude API, apelat doar din backend |

## Structura
```
app/       aplicația Flutter
backend/   API-ul FastAPI (goluri, check-in, statistici, chat cu AI)
scripts/   unelte (ex: seed_demo.py pune datele demo în backend)
docs/      plan, contract API, scenariul demo-ului
```

## Cum rulezi proiectul
- Aplicația: vezi [app/README.md](app/README.md)
- Backend-ul: vezi [backend/README.md](backend/README.md)
- Datele demo pe backend: vezi [scripts/README.md](scripts/README.md)

## Demo
- **Backend live:** https://hermes-api-ijen.onrender.com (verificare: `/health`; prima cerere după pauză poate dura până la un minut)
- **Aplicația în mod demo (fără internet):** `flutter run --dart-define=DEMO=true` din `app/`
- **Aplicația pe backend-ul real:** `flutter run --dart-define=API_URL=https://hermes-api-ijen.onrender.com`
- **Scenariul demo-ului:** [docs/demo-script.md](docs/demo-script.md)

## Cum lucrăm
Planul complet e în [docs/plan.md](docs/plan.md), iar regulile în [CONTRIBUTING.md](CONTRIBUTING.md).
Task-urile sunt issue-uri pe board: https://github.com/users/OlariuRazvanAndrei/projects/1 (și în tab-ul **Projects** din repo).
Un PR cu „Closes #N” mută automat cardul în Done la merge.
