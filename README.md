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
| Olariu Răzvan | [@OlariuRazvanAndrei](https://github.com/OlariuRazvanAndrei) | |
| | [@VladCosteaSi](https://github.com/VladCosteaSi) | |
| | [@DARIUSQS](https://github.com/DARIUSQS) | |
| Popescu Alexandru-Augustin | [@alexaugustinp](https://github.com/alexaugustinp) | |
| | [@Griamo](https://github.com/Griamo) | |

## Stack
| Parte | Tehnologie |
|-------|------------|
| Aplicația | Flutter (Dart), Android |
| Backend | Python + FastAPI |
| Bază de date + login | Supabase |
| AI | Gemini / Claude API, apelat doar din backend |

## Structura
```
app/       aplicația Flutter
backend/   API-ul FastAPI (goluri, check-in, statistici, chat cu AI)
docs/      plan, idei, pitch
```

## Cum rulezi proiectul
- Aplicația: vezi [app/README.md](app/README.md)
- Backend-ul: vezi [backend/README.md](backend/README.md)

## Demo
_Link și screenshots._

## Cum lucrăm
Planul complet e în [docs/plan.md](docs/plan.md), iar regulile în [CONTRIBUTING.md](CONTRIBUTING.md).
Task-urile sunt issue-uri pe board: https://github.com/users/OlariuRazvanAndrei/projects/1
