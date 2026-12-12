# Scenariu demo live (2–3 minute)

> **⚠️ DRAFT NEVERIFICAT.** Idee de bază generată de un agent AI (Gemini), încă nu e de încredere: cifrele, afirmațiile despre confidențialitate (ex. „System UI exclus”) și textul prezentatorului trebuie verificate de Răzvan înainte de folosire. Nu folosi la pitch până nu dispare această notă.

Demo-ul rulează în modul offline cu date simulate pe 14 zile (`app/lib/services/demo_data.dart`), fără dependență de rețea sau backend și fără permisiuni Android în timpul prezentării.

## Pregătire (cu 10 minute înainte de pitch)

1. **Conectează telefonul** (cablu USB sau Wireless debugging — pașii exacti sunt în `app/README.md`). Verifică în terminal cu `flutter devices`.
2. **Pornește aplicația în mod demo:**
   ```bash
   cd app
   flutter run --dart-define=DEMO=true
   ```
   - Opțional, dacă prezinți fără laptop atașat, instalează din timp APK-ul de demo: `flutter build apk --dart-define=DEMO=true`.
3. **Telefon curat pentru scenă:** activează **Nu deranjați (Do Not Disturb)**, luminozitate 80–100%, oprește auto-rotate, pornește oglindirea ecranului (`scrcpy` sau Chromecast/HDMI).
4. **Reset instant înainte de a intra pe scenă (sau după o repetiție):** apasă **`Shift+R`** (Hot restart) în terminalul unde rulează `flutter run`. Starea revine la început: `Citit` nebifat (`40%`), mascota `happy`, `Timp investit în tine` = `1h`.
5. **Verificare rapidă pe ecranul Acasă:**
   - Apare eticheta **Date demo**.
   - Mascota e **happy** (*„Bun început! Mai ai de bifat: Citit.”*).
   - **Timp recâștigat:** `2h` (*față de media de 5h*) | **Timp investit în tine:** `1h` | **Screen time azi:** `3h`.
   - Goluri azi: **Sală** bifat (`62% · serie 3 zile`), **Citit** nebifat (`40% · serie 5 zile`), **Max 60 min Instagram** bifat (`42 min din 1h folosite`).

---

## Scenariul pas cu pas (~2 min 30 s)

| Timp | Ecran | Ce apeși / ce se vede | Ce spune prezentatorul |
|---|---|---|---|
| **0:00–0:35** | **Acasă** | Deschizi aplicația pe tab-ul **Acasă**. Arăți mascota (`happy`), cardurile `Timp recâștigat: 2h` (față de media de `5h`), `Screen time azi: 3h`, `Timp investit în tine: 1h` și lista celor 3 goluri. | „Celelalte aplicații vor timpul tău. A noastră vrea să ți-l dea înapoi. Pe ecranul principal vedem imediat esențialul: față de media lui de 5 ore pe zi, utilizatorul are azi 3 ore de ecran — deci **2 ore recâștigate**. Separat, a investit **1 oră** în el, mergând la sală. Mascota e fericită, dar îi amintește că mai are de bifat Citit. Nu avem feed, nu avem scroll infinit.” |
| **0:35–1:05** | **Screen time** | Apeși tab-ul **Screen time**. Arăți `Total azi: 3h`, `Timp recâștigat: 2h`, secțiunea **Limite** (`Max 60 min Instagram` → `42 din 60 min`), **Top aplicații azi** (Instagram 42 min, TikTok 41 min, YouTube 41 min, WhatsApp 28 min, Chrome 28 min) și faci scurt scroll la **Ultimele 7 zile** (scădere de la `4h 30m` la `3h`). | „De unde vin cifrele? Pe Android citim direct timpul pe aplicații prin Usage access. Limita de **max 60 min pe Instagram** se verifică **automat**, fără ca utilizatorul să bifeze ceva — azi e la 42 de minute, respectată de 4 zile la rând. Jos vedem trendul pe ultimele 7 zile, în scădere treptată de la 5 ore baseline la 3 ore azi.” |
| **1:05–1:30** | **Goluri** | Apeși tab-ul **Goluri**. Arăți cardurile: **Sală** (`1h pe sesiune · 16 sesiuni`, buton `Bifează azi`), **Citit** (`20 min pe sesiune · 25 zile`, buton `Bifează azi`) și **Max 60 min Instagram** (*„Se verifică automat din screen time.”*). **Nu** apeși încă `Bifează azi` pe Citit. | „Avem două tipuri de goluri: activități din viața reală — Sală și Citit — și limite de ecran, verificate automat. Un principiu cheie la noi: **tot ce poate face AI-ul poate face și utilizatorul manual**. Fiecare activitate are butonul `Bifează azi`, deci aplicația nu te obligă să vorbești cu AI-ul dacă nu vrei.” |
| **1:30–2:10** | **Acasă → Chat** | Revii pe **Acasă** și ții apăsat lung (**long press**) pe mascotă (vibrație ușoară). Aplicația sare automat în **Chat** și trimite **„Check-in acum”**. Mascota întreabă: *„Hai la check-in! Ai făcut «Citit» azi (20 min)? Răspunde da sau nu.”* Scrii **`da`** și trimiți. Mascota răspunde: *„Bravo! Gata pe astăzi. Acum lasă telefonul jos!”* | „Check-in-ul zilnic durează sub un minut. Declanșăm acum check-in-ul direct din mascotă. Ea știe că Sala e deja bifată, așa că întreabă doar de Citit. Răspund «da», iar AI-ul apelează exact același endpoint de check-in ca butonul manual — nu scrie direct în baza de date. Și observați finalul: mascota te trimite afară din aplicație, nu te ține în chat.” |
| **2:10–2:35** | **Acasă** | Revii pe tab-ul **Acasă**. Arăți schimbările imediate: mascota e acum **`excited`** (*„Tot ce ți-ai propus azi e bifat! Ai recâștigat 2h și ai investit 1h 20m în tine.”*), **Timp investit în tine** a crescut la `1h 20m`, iar **Citit** e bifat verde cu **`44%`** (urcat de la `40%`, serie `6 zile`). | „Înapoi pe Acasă, totul s-a actualizat instant: **Citit** a urcat de la 40% la 44%, timpul investit în tine e acum 1h 20m, iar mascota a trecut din `happy` în `excited` și leagă ambele metrici într-o singură frază. Asta e aplicația: 30 de secunde pe zi ca să-ți iei orele înapoi.” |

---

## Plan B: video de backup

Dacă în momentul pitch-ului pică oglindirea telefonului, cablul USB sau bateria, **nu depana live mai mult de 10 secunde**:

1. Păstrează video-ul `demo-backup.mp4` (60–90 s, înregistrat după ghidul din `docs/video-backup.md`) în același folder cu prezentarea și deja încărcat într-o fereastră/tab de player local (fără internet).
2. Tranziție scurtă și calmă: *„Avem un mic hiccup cu oglindirea telefonului, așa că rulez înregistrarea de pe telefonul real făcută înainte de prezentare și vă explic live ce se întâmplă.”*
3. Redai video-ul pe **mute** (sau fără voce preînregistrată) și vorbești tu peste cadre, păstrând exact ideile din tabelul de mai sus.

---

## 3 întrebări probabile de la juriu (răspunsuri scurte)

### 1. De ce măsurați „timpul recâștigat” și nu doar screen time-ul zilnic?
Screen time-ul brut arată doar „cât ai greșit” și generează vinovăție; 3 ore pe zi poate fi mult pentru cineva și un progres uriaș pentru cineva care stătea 5 ore. **Timpul recâștigat** (baseline-ul personal din primele zile minus screen time-ul de azi, minim 0) măsoară progresul real, pozitiv, raportat la propriile obiceiuri — exact ce vrei să reinvestești în viața reală.

### 2. Cum gestionați confidențialitatea datelor de utilizare (screen time)?
Pe Android, accesul la `Usage access` necesită consimțământ explicit al utilizatorului în setările sistemului (aplicația nu poate lua permisiunea pe ascuns și funcționează și fără ea, cu date demo/check-in manual). Citim și trimitem **doar totaluri zilnice pe aplicație** (nume pachet, etichetă, minute/zi) — niciodată conținut din aplicații, mesaje, ecrane sau notificări. Excludem launcherul și System UI, iar aplicația Flutter nu conține chei AI; toate apelurile AI trec prin backend.

### 3. De ce nu adunați „timpul recâștigat” cu „timpul investit în tine”?
Pentru că sunt două surse diferite care se pot suprapune. **Timpul recâștigat** (`2h`) e măsurat obiectiv de telefon; **timpul investit în tine** (`1h 20m`) e declarat de utilizator când bifează activitățile. Cele 80 de minute de sală și citit pot fi chiar în interiorul celor 2 ore în care ai stat departe de telefon — dacă le-am aduna (`3h 20m`), am număra același timp de două ori. Le afișăm separat și le lăsăm mascotei să le lege în text.
