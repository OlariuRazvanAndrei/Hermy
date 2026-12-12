## 2026-12-12 – Formular manual pentru gol: adaugă, editează, șterge (issue #22, #24)

- Ecran nou `app/lib/screens/add_edit_goal_screen.dart` (`AddEditGoalScreen`), refăcut de la zero pe baza PR #68 (închis), cu tema nouă: doar `HermesTokens`, `HermesSpace` și `PhosphorIconsDuotone`.
- Câmpuri: tip (`Activitate` / `Limită de ecran`), titlu, minute (pe sesiune sau limită pe zi), aplicație (doar la limită, cu scurtături Instagram / TikTok / YouTube / Facebook), țintă, unitate, dată de start, dată de final opțională.
- Salvează prin `ApiService.instance.addGoal` / `updateGoal`; în modul editare, butonul de coș șterge prin `deleteGoal` după un dialog de confirmare.
- Teste: `app/test/screens/add_edit_goal_screen_test.dart` (creare, validare la limită de ecran, ștergere cu Renunță / Șterge).

**De știut**
- Ecranul NU e încă legat în `goals_screen.dart` (R5 lucrează acolo pe `feature/nature-polish`). Legarea, după merge:
  `final changed = await AddEditGoalScreen.open(context);` pentru „Gol nou”, `AddEditGoalScreen.open(context, goal: goal)` pentru editare; dacă `changed` e `true`, reîncarcă lista.
- Erorile de salvare apar sub formular, nu în SnackBar, ca să nu se piardă ce ai scris. Fără `Navigator.pop` în `dispose`.
- În testele de widget, `ApiService` demo așteaptă cu un timer real: citește datele cu `tester.runAsync(api.getGoals)`, altfel testul se blochează.
