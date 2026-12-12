## 2026-12-12 – Ecran goluri + formular adăgere/editare (branch feature/goals-form)

- Ecran `GoalsScreen` cu listă goluri, buton FAB „Gol nou”, ștergere goal și check‑in manual („Am făcut azi”)
- Formular `AddEditGoalScreen` nou în `app/lib/screens/add_edit_goal_screen.dart`: tip activitate sau limită de ecran, minute, target, unit, pachet Android exclusiv la limită
- Fiecare card gol are chip tip (Activitate/Limită de ecran), butoane Edit și Ștergere, text „Se verifică automat din screen time” pentru limite
- Metrice afișate: timp recâștigat (încăpălat din `/stats`) și timp investit în tine (din goaluri `activity` bifate)
- Regulă 1 AI: orice acțiune a mascotei are variante manuală în UI
- Schimbări doar în `app/lib/screens/` — nu afectează backend niciodată

**De știut:**
- Formularul așteaptă merge‑ul `nature-polish` pe `dev` înainte de a-l legăna în `goals_screen.dart` (userului Darius îi vine să faca legătura)
- Changelogul trebuie plasat în `docs/changelog/` nu în `docs/CHANGELOG.md`
- PR #68 rămâne închis (are conflict cu redesign-ul), acest feat folosește fișierul separat
- EndDate în model: posibil `DateTime?` — verificați `goal.dart` dacă `endDate` este null-safety compliant