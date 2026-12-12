## 2026-12-12 – Borcanele de pe Screen time ca grafic real: axa Y în ore, borcane cât planta, fără cutii (branch feature/jars-polish)

- `widgets/screen_time_chart.dart`: graficul „Timp recâștigat, ultimele 7 zile” stă direct pe fundalul cald, fără cutia albă din jur. Fiecare borcan de sticlă se ridică de pe raft împreună cu planta lui, într-o singură intrare staggered (~600 ms, de la stânga la dreapta, ease-out); sub reduce motion apare direct la înălțimea finală.
- „Azi” iese mai clar în evidență: borcan cu ~9% mai mare, contur caramel mai gros, halo cald discret în spate și eticheta „Azi” ca pastilă caramel cu text crem; celelalte 6 zile rămân estompate.
- Graficul se citește ca un chart: axa Y în stânga cu ore întregi (0, 1h, 2h…, până la cea mai bună zi rotunjită în sus) și linii de grilă punctate; axa X sunt zilele de sub borcane. Fiecare borcan e cât planta lui (vârful plantei = valoarea zilei pe axa Y), deci borcanele funcționează ca bare. Zilele fără date sau cu 0 recâștigat au un borcan scund.
- Scoasă cutia de deasupra plantelor (detaliile zilei atinse): acum apar ca un rând de text simplu sub grafic; implicit rândul explică „Înălțimea borcanului = timpul recâștigat în ziua aceea” (înlocuiește „Borcanul plin = media ta”).
- Teste: `screen_time_screen_test.dart` și `ui_polish_test.dart` verifică lipsa cardului și ordinea intrării (borcanul din stânga urcă înaintea celui de azi).
- **De știut:** golden-urile `screen-time.png` / `screen-time-dark.png` se regenerează local cu `flutter test --no-pub --update-goldens --tags golden` (în CI testele golden sunt sărite).
