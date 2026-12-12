# Changelog

O intrare scurtă pentru fiecare PR, cele mai noi sus. Format:
`## AAAA-LL-ZZ – titlu (PR #, issue #)` → ce s-a schimbat → **De știut** pentru ceilalți.

## 2026-12-12 – HttpApiService aliniat cu ApiService (branch feature/real-api, #19)
- Adăugate getterele `isSimulated` (`false`) și `screenTimeIsSimulated` (`false`) în `HttpApiService`, identice ca semnătură cu `ApiService`.
- Verificate toate cele 11 metode publice de instanță față de `ApiService` și `docs/api-contract.md` (semnături identice) + test unitar (35/35 trecute).
- **De știut:** `HttpApiService` rămâne neconectat; semnăturile `ApiService` și contractul din `docs/api-contract.md` sunt neschimbate.

## 2026-12-12 – Mod demo, date demo, check-in ascuns (branch feature/demo-tools, #19)
- `--dart-define=DEMO=true`: date demo pe 14 zile, fără citirea telefonului și fără upload.
- Long press pe mascota de pe Acasă → check-in imediat (doar demo/debug). Eticheta „Date demo” cât datele sunt simulate.
- Starea mascotei din mock: happy → excited după ce sunt bifate toate golurile.
- `app/README.md` rescris: setup, telefon wireless, structură, mod demo, probleme cunoscute.
- Regula de documentație pentru toți agenții (`AGENTS.md`) + `docs/CHANGELOG.md`.
- **De știut:** R3 – `/stats` calculează seria (zile consecutive), procentul (de la `start_date` / target) și starea mascotei după regulile din `AGENTS.md`.

## 2026-12-12 – HttpApiService și contractul API (branch feature/real-api, #19)
- `HttpApiService`: aceleași metode ca `ApiService`, cu apeluri HTTP reale. Încă neconectat.
- `docs/api-contract.md`: request și răspuns JSON pentru fiecare endpoint.
- **De știut:** R3 construiește backend-ul exact după contract.

## 2026-12-12 – Screen time pe Android (PR #34, #18)
- Permisiunea Usage access, citire cu `queryEvents` pe 8 zile (ora României), ecranul Screen time, sync la pornire/revenire/refresh.
- **De știut:** pe Android 15+ → App info → ⋮ → Allow restricted settings. `screen_time` are `app_label`. R3: upsert pe (user_id, date, app), baseline = primele 6 zile cu date fără azi.

## 2026-12-12 – Scheletul Flutter (PR #33, #17)
- Proiectul Flutter, modelele, `ApiService` cu date simulate, navigarea cu 4 tab-uri, agenții `architect` și `reviewer`.
- **De știut:** Flutter 3.50.x, import `material_ui`, NDK 28.2.13676358, semnăturile din `ApiService` sunt înghețate.
- Fix: �n mod demo datele se reancoreaza pe ziua noua (ora Rom�niei) daca aplica?ia trece peste miezul nop?ii; check-in-ul manual salveaza data �n ora Rom�niei. Teste 29/29.
