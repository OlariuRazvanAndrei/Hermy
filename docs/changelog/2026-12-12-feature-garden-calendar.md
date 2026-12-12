## 2026-12-12 – Calendar-grădină pe detaliul unui gol (branch feature/garden-calendar)

- `widgets/goal_calendar.dart`: fiecare zi bifată e un lăstar desenat în cod, care crește cu seria din ziua aceea (1–2: mugur, 3–6: două frunze, 7+: floare caramel). Zilele consecutive de pe același rând sunt legate de o liană salvie.
- Azi are un inel caramel; zilele ratate de la startul golului au un punct de pământ; zilele viitoare sau dinainte de start au doar numărul estompat.
- Fără cutie în jur, doar `HermesTokens` (zi și noapte); săgețile de lună sunt `PhosphorIconsDuotone`. Celulele au înălțime fixă (58 dp).
- Lăstarii răsar o singură dată la intrarea pe ecran (~500 ms); sub reduce motion apar direct.
- Fiecare zi are etichetă Semantics („8 decembrie, bifat, seria 5 zile”, „ratat”, „viitor”). API-ul `GoalCalendar` nu s-a schimbat.
- Teste: `test/goal_calendar_test.dart`.
- **De știut:** dacă nu există nicio zi bifată, nu apar puncte „ratat”. Golurile `screen_limit` nu trimit zile calendarului, deci la ele se vede doar azi; „frunza uscată” pentru limită depășită cere date noi din ecranul de detaliu (nefăcut).
