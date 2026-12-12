## 2026-12-12 – Formularul de gol legat în ecranul Goluri (issue #2, #22, #24)

- `app/lib/screens/goals_screen.dart`: butonul „Gol nou” (și cel din ecranul gol) deschide `AddEditGoalScreen`; fiecare card are un creion („Editează golul”) care deschide formularul în modul editare, cu ștergere după confirmare. Lista se reîncarcă după salvare sau ștergere.
- Teste noi în `app/test/screens/goals_screen_test.dart`: gol nou apare în listă; ștergerea din formular scoate golul din listă.

**De știut**
- Goldens „Goluri” (zi și noapte) vor arăta creionul nou: regenerează-le pe Windows cu `flutter test --update-goldens --tags golden` (în CI sunt sărite).
- Partea de AI din #2 (text liber → `POST /chat/goal-draft` → formular precompletat) nu e legată încă: `AddEditGoalScreen.open(context, goal: draft)` cu un `Goal` fără `id` precompletează formularul și creează golul (nu îl editează).
