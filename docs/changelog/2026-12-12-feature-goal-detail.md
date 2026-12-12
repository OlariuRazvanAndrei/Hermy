## 2026-12-12 – Ecran detaliu gol + text liber cu AI (issue #3, #2)

- Ecran nou `app/lib/screens/goal_detail_screen.dart`, deschis la apăsarea cardului din Goluri: bară de progres, serie de zile, „mai ai N până la țintă” (din `/stats`), calendar lunar (`widgets/goal_calendar.dart`) cu zilele bifate, buton de editare. La `activity`: „Am făcut azi” / „N-am făcut azi” cu notă opțională, prin `ApiService.addCheckin` (același `/checkin` ca AI-ul). La `screen_limit`: doar minutele de azi față de limită.
- `ApiService.createGoalDraft(text)` (+ `HttpApiService.createGoalDraft`) apelează `POST /chat/goal-draft`; formularul „Gol nou” are câmpul „Spune-i lui Hermi ce vrei” care completează câmpurile, fără să salveze. Eroare sau AI indisponibil: mesaj sub câmp, formularul rămâne de completat de mână.
- Teste: `test/screens/goal_detail_screen_test.dart`, un test nou în `add_edit_goal_screen_test.dart`.

**De știut**
- **R4/R3:** `POST /chat/goal-draft` e încă ⚠️ în `docs/api-contract.md`; până există în backend, aplicația arată eroarea în română sub câmp.
