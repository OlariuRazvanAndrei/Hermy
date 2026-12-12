## 2026-12-12 – AI-ul știe că e Hermi + check-in cu butoanele Da / Nu (branch feature/hermi-personality, #13)
- `backend/services/mascot.py`: personalitatea nu mai e ciornă fără nume. AI-ul e **Hermi**, hamsterul cu lăstar din onboarding: îl obosește ecranul, îi dă energie timpul petrecut departe de telefon, același motto ca în aplicație.
- Check-in-ul din chat întreabă de **o singură activitate pe mesaj**, cu o întrebare care se termină cu „?”, ca butoanele rapide „Da” / „Nu” să se refere clar la ea. Mesajul „Check-in” (butonul rapid) pornește check-in-ul, la fel ca „Check-in acum”.
- Test nou: `MASCOT_NAME` din backend = `kMascotName` din `app/lib/config.dart`.
- **De știut:** dacă se schimbă numele mascotei în aplicație, se schimbă și `MASCOT_NAME` în `backend/services/mascot.py` (testul pică altfel). Nu atinge nimic din `app/`.
