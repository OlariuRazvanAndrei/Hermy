# Scenariu pitch + demo live (10 minute)

Scenariul complet pentru prezentarea echipei **Hermes**: **10 minute de pitch** (din care **~4 minute demo live** pe telefon cu `--dart-define=DEMO=true`) + **5 minute Q&A** (vezi [`docs/pitch-qa.md`](pitch-qa.md)).
Vorbesc pe rând toți 5 membrii echipei: **Vlad (R1)**, **Darius (R2)**, **Alex (R3)**, **Bogdan (R4)** și **Răzvan (R5)**. Completează numele în fiecare `[Prezentator: ___]` înainte de repetiție.

## Hartă rapidă a celor 10 minute

| Interval | Durată | Segment | Suport | Prezentator |
|---|---|---|---|---|
| 0:00–1:00 | 1 min | Întrebarea + problema | Slide (fără telefon) | `[Prezentator: ___]` |
| 1:00–2:00 | 1 min | Soluția + cele două metrici | Slide (inclusiv onboarding) | `[Prezentator: ___]` |
| 2:00–6:00 | 4 min | Demo live pe telefon (`DEMO=true`) | Telefon oglindit | `[Prezentator: ___]` |
| 6:00–7:30 | 1 min 30 s | Cum funcționează (arhitectură & AI) | Slide de arhitectură | `[Prezentator: ___]` |
| 7:30–8:30 | 1 min | Impact + ce urmează | Slide | `[Prezentator: ___]` |
| 8:30–9:30 | 1 min | Echipa + cod QR spre APK | Slide final + QR | `[Prezentator: ___]` |
| 9:30–10:00 | 30 s | Rezervă (tranziții, predare microfon/telefon) | — | Toată echipa |

---

## 0:00–1:00 — Întrebarea + problema

- **Prezentator:** `[Prezentator: ___]`
- **Durată:** 1 min (fără telefon, pe slide)

**Note de vorbitor:**
- Începe direct cu o întrebare către sală (pauză 2–3 secunde ca juriul să se gândească):
  > „Câte ore ați stat azi pe telefon? … Pentru adolescenții din România, răspunsul e deja o problemă serioasă: România e pe **locul 1 din 44 de țări** la consum problematic de social media la 11–15 ani, potrivit **OMS (HBSC 2021/22)**.”
- Punctează scurt cifrele de pe slide (folosește **doar** aceste cifre verificate, cu sursa):
  - **Locul 1 din 44 de țări** la consum problematic de social media la **11–15 ani** *(OMS, HBSC 2021/22)*.
  - **5h 33m/zi** online la adolescenții de **14–17 ani**, față de **4h 19m** media pe toate vârstele *(ANCOM 2026)*.
  - **62%** dintre adolescenți nu folosesc niciun instrument de monitorizare a timpului online *(ANCOM 2026)*.
  - **44%** dintre adolescenții români spun că stau prea mult pe ecrane, față de **41%** media UE *(Eurobarometru, iunie 2026)*.
- Închide cu problema reală și tranziția:
  > „Instrumentele actuale îți arată doar grafice reci care îți dau vinovăție și blochează aplicații fără să-ți dea ceva mai bun în loc. Noi am construit **Hermes** pe o idee simplă: **celelalte aplicații vor timpul tău — a noastră vrea să ți-l dea înapoi.**”

---

## 1:00–2:00 — Soluția + cele două metrici

- **Prezentator:** `[Prezentator: ___]`
- **Durată:** 1 min (pe slide)

**Note de vorbitor:**
- Prezintă soluția pe slide (inclusiv capturile de **onboarding** cu mascota originală **Hermi** — *nu* arătăm onboarding-ul live, deoarece în modul `--dart-define=DEMO=true` aplicația sare peste login și onboarding direct pe **Acasă**):
  > „Hermes e o aplicație Android de digital wellbeing cu o mascotă originală, **Hermi** — un hamster cu lăstar care reacționează la cât timp stai pe telefon. Pe slide vedeți onboarding-ul interactiv: la prima pornire testezi cum se schimbă starea lui Hermi între *5h de scroll* și *goluri bifate*, apoi alegi o singură oră pe zi pentru check-in.”
- Explică **cele două tipuri de goluri** și **cele două metrici** (foarte clar, fără să le amesteci):
  - **Goluri `activity`** (ex. *Sală*, *Citit*): activități reale, bifate de utilizator la check-in (din buton sau în chat).
  - **Goluri `screen_limit`** (ex. *Max 60 min Instagram*): limite per aplicație verificate **automat** din screen time, fără bifat.
  - **Timp recâștigat** = `baseline − screen time azi`, minim `0`, unde **baseline-ul** este **media primelor 6 zile cu date (fără ziua de azi, pe ora României)**. Este **măsurat obiectiv de telefon**.
  - **Timp investit în tine** = suma minutelor din golurile **`activity`** bifate azi. Este **declarat de utilizator**.
- Spune explicit regula echipei:
  > „Cele două metrici **nu se adună niciodată**: ora de sală poate fi chiar în interiorul celor două ore în care nu ai stat pe telefon, deci adunarea lor ar număra același timp de două ori. Le afișăm separat, iar aplicația în sine e gândită să o folosești sub un minut pe zi — fără feed-uri, fără scroll infinit.”

---

## 2:00–6:00 — Demo live pe telefon (`--dart-define=DEMO=true`)

- **Prezentator:** `[Prezentator: ___]` *(sau doi prezentatori care își pasează telefonul)*
- **Durată:** 4 min

**Date exacte active în `app/lib/services/demo_data.dart`:** 14 zile de istoric relativ la ziua de azi (ora României). Primele 6 zile au media exact **5h** (baseline = `300 min`), screen time azi = **3h** (`180 min`) ⇒ **Timp recâștigat: 2h**. Goluri: **Sală** (`1h`, bifat azi, `62% · serie 3 zile`), **Citit** (`20 min`, nebifat azi, `40% · serie 5 zile`), **Max 60 min Instagram** (`42 min` din `1h` folosite, `70%`).

> **Notă de sincronizare pentru pașii 2 și 4:** la pasul 2 bifezi **`Citit`** în **Goluri** ca să arăți animația Salvie + ploaia de frunze. Odată bifat `Citit`, ambele activități din datele demo (`Sală` și `Citit`) sunt deja bifate azi. Ca să arăți și **chip-urile `Da` / `Nu`** la check-in-ul din Chat de la pasul 4, salvează un gol scurt de tip `Activitate` când arăți formularul **`Gol nou`** la pasul 2 (ex. *„Plimbare”*, `15` min, `10` zile). Fără acel gol nou, la pasul 4 Hermi va răspunde direct *„Ai bifat tot pentru azi. Bravo! Acum lasă telefonul jos.”* (fără `?`, deci fără `Da`/`Nu`).

### Pasul 1: Acasă (2:00–2:45 · ~45 s)

- **Prezentator:** `[Prezentator: ___]`
- **Ce apeși:**
  - Deschizi aplicația (în `DEMO=true` intră direct pe tab-ul **Acasă**).
  - Faci un scroll scurt în jos ca să fie vizibilă toată lista **Golurile tale azi** și motto-ul de jos, apoi revii sus.
- **Ce spui:**
  > „Aici suntem direct pe **Acasă** — în modul demo sărim peste onboarding și avem 14 zile de istoric realist. Sus e Hermi în habitatul lui, mulțumit de cum merge ziua. Metrica mare, hero, e **Timp recâștigat: 2h**, cu badge-ul **Măsurat**, calculat față de media ta de 5h. Separat dedesubt avem **Timp investit în tine: 1h** din activitățile bifate și **Screen time azi: 3h**, cu o serie de 6 zile la rând. Jos vedem cele 3 goluri ale zilei: **Sală** e bifat, **Max 60 min Instagram** e verde la 42 min din 1h, iar **Citit** ne mai așteaptă.”
- **Ce trebuie să se vadă:**
  - Eticheta discretă **`Date demo`** în colțul stânga-sus și **Hermi** în starea **`happy`**, cu mesajul: *„Bun început! Mai ai de bifat: Citit.”*
  - Cardul hero: **`Timp recâștigat` — `2h`** (badge **`Măsurat`**, subtitlu *`față de media de 5h`*).
  - Rândul de două carduri separate sub el: **`Timp investit în tine` — `1h`** (*`din golurile bifate azi`*) și **`Screen time azi` — `3h`** (*`serie: 6 zile la rând`*).
  - Secțiunea **`Golurile tale azi`** cu pastila **`2/3 bifate`**:
    - **Sală** — bifat verde Salvie, `62% din țintă · serie 3 zile`;
    - **Citit** — cerc nebifat, `40% din țintă · serie 5 zile`;
    - **Max 60 min Instagram** — bifat verde Salvie, `42 min din 1h folosite`.
  - Jos: *„Celelalte aplicații vor timpul tău. A noastră vrea să ți-l dea înapoi.”*

### Pasul 2: Goluri — bifare cu frunze + formular manual (2:45–3:45 · ~1 min)

- **Prezentator:** `[Prezentator: ___]`
- **Ce apeși:**
  1. Apeși tab-ul **Goluri**.
  2. Pe cardul **Citit**, apeși pastila **`Bifează azi`** (așteaptă 1–2 secunde să se vadă clar animația).
  3. Apeși scurt **iconița creion** (`Editează golul`) de pe un card (ex. `Sală`) ca să arăți că editarea și ștergerea (coșul de gunoi din dreapta-sus) sunt manuale, apoi apeși **Înapoi**.
  4. Apeși butonul **`Gol nou`** din dreapta-jos ca să arăți formularul manual (selector `Activitate` / `Limită de ecran`, câmpuri manuale + opțiunea opțională `Completează cu AI`).
  5. *(Recomandat pentru pasul 4)* Completezi rapid un gol nou de tip `Activitate` — de ex. `Titlu`: **`Plimbare`**, `Minute pe sesiune`: **`15`**, `Țintă`: **`10`** (`zile`) — și apeși **`Adaugă golul`** *(sau doar arăți formularul și dai Înapoi dacă preferi răspunsul scurt „Ai bifat tot” la pasul 4)*.
- **Ce spui:**
  > „În tab-ul **Goluri** vedem separat activitățile și limitele de ecran — limita pe Instagram nu are buton de bifat, pentru că se verifică automat din screen time. O regulă strictă la noi este că **tot ce face AI-ul poate face și utilizatorul manual**. Bifez acum **Citit**: cercul se umple în verde Salvie și pornește o ploaie scurtă de frunze ca recompensă vizuală calmă. De pe creion pot edita sau șterge orice gol, iar din **Gol nou** am formularul manual complet — unde poți alege Activitate sau Limită de ecran, sau chiar să-i scrii lui Hermi ca să-ți pre-completeze câmpurile, dar decizia și salvarea rămân mereu la tine. Adaug rapid și o **Plimbare** de 15 minute ca să vedeți imediat cum o preia Hermi la check-in.”
- **Ce trebuie să se vadă:**
  - Antetul **`Goluri`** (*„Pași mici din viața reală, în ritmul tău”*) și cele 3 carduri inițiale: **Sală** (`1h pe sesiune · 16 sesiuni`, `Bifat azi`), **Citit** (`20 min pe sesiune · 25 zile`, `Bifează azi`), **Max 60 min Instagram** (`Limită 1h pe zi · com.instagram.android`, *„Se verifică automat din screen time.”*).
  - La tap pe **`Bifează azi`** la **Citit**: vibrație ușoară, cercul se umple **Salvie** cu bifă, încolțește o frunzuliță pe margine și pornește **ploaia de 10 frunze botanice** (~800 ms); pastila trece la **`Bifat azi`** și apare SnackBar-ul *„Bravo! 20 de minute pentru tine azi. Tine-o tot asa!”*.
  - În **`Editează golul`**: câmpurile pre-completate și iconița roșie de ștergere (`Șterge golul`) în bara de sus.
  - În **`Gol nou`**: secțiunea *„Spune-i lui Hermi ce vrei”* + **`Completează cu AI`**, selectorul **`Activitate`** / **`Limită de ecran`** (cu chip-uri `Instagram`, `TikTok`, `YouTube`, `Facebook` când alegi Limită), câmpurile manuale și butonul **`Adaugă golul`**.

### Pasul 3: Long press pe limita Instagram = nudge (3:45–4:20 · ~35 s)

- **Prezentator:** `[Prezentator: ___]`
- **Ce apeși:**
  - Apeși tab-ul **Screen time**.
  - În secțiunea **Limite**, faci **long press** pe rândul **`Max 60 min Instagram`** (`42 din 60 min`).
  - *(Nu mai face scroll jos încă — lăsăm analiza graficului cu borcane pentru pasul 5.)*
- **Ce spui:**
  > „Când te apropii de 80% din limita zilnică a unei aplicații, Hermi îți trimite un **nudge** blând, calculat 100% local pe telefon — fără apel AI și fără să te certe. Dacă depășești limita, îți propune direct una dintre activitățile tale nebifate azi. Simulăm acum notificarea pe limita de Instagram.”
- **Ce trebuie să se vadă:**
  - Rândul **`Max 60 min Instagram`** · **`42 din 60 min`** (bară la 70%).
  - Vibrație ușoară și **notificare Android reală** în partea de sus a ecranului (canal `nudges`):
    - Titlu: **`Aproape de limită pe Instagram`**
    - Mesaj: **`Mai ai 18 min pe Instagram azi. Hai să le lăsăm pe mâine?`**
  - *(Notă din cod: trigger-ul ascuns pe `_limitRow` este activ în `DEMO=true` și în build debug; pe datele demo `42/60 min` forțează pragul `near` și ignoră orele de liniște `23:00–08:00`.)*

### Pasul 4: Check-in cu Hermi (4:20–5:10 · ~50 s)

- **Prezentator:** `[Prezentator: ___]`
- **Ce apeși:**
  1. Revii pe tab-ul **Acasă** (arătând 2–3 secunde că `Citit` e bifat la `44% · serie 6 zile`, iar `Timp investit în tine` a urcat la **`1h 20m`**).
  2. Faci **long press direct pe Hermi** în habitatul de sus (vibrație medie; aplicația sare automat în tab-ul **Chat** și trimite **`Check-in acum`**).
  3. Când Hermi întreabă despre activitatea rămasă nebifată (`Plimbare`, 15 min), apeși chip-ul rapid **`Da`**.
  4. Revii 3 secunde pe **Acasă** ca să arăți starea **`excited`** a lui Hermi și totalul actualizat (`Timp investit în tine: 1h 35m`, toate golurile bifate).
- **Ce spui:**
  > „O dată pe zi, la ora aleasă de tine, vine check-in-ul scurt cu Hermi — durează sub un minut. Îl pornim acum direct prin long press pe Hermi. Vedeți cum stă pe gânduri cât pregătește mesajul, știe exact ce ai bifat deja și te întreabă doar de activitatea rămasă, cu răspuns rapid dintr-un tap: **Da** sau **Nu**. Când apăs **Da**, salvează check-in-ul prin exact aceeași funcție ca butonul manual și face cel mai important lucru: **mă trimite afară din aplicație**.”
- **Ce trebuie să se vadă:**
  - În **Chat**: habitatul lui Hermi sus (expresia `thinking` + punctele animate cât răspunde), mesajele lui Hermi fără bulă în fontul lui (Bricolage Grotesque), mesajele utilizatorului în pastile pe dreapta.
  - Mesajul trimis automat: **`Check-in acum`**.
  - Răspunsul lui Hermi (cu golul *Plimbare* adăugat la pasul 2): *„Hai la check-in! Ai făcut «Plimbare» azi (15 min)? Răspunde da sau nu.”* → chip-ul **`Check-in`** se transformă automat în chip-urile **`Da`** și **`Nu`** (pentru că mesajul lui Hermi se termină cu `?`).
  - După tap pe **`Da`**: *„Bravo! Gata pe astăzi. Acum lasă telefonul jos!”*.
  - Pe **Acasă** (revenire scurtă): Hermi e **`excited`** (*„Tot ce ți-ai propus azi e bifat! Ai recâștigat 2h și ai investit 1h 35m în tine.”*), pastila verde de bifare e plină (`4/4 bifate`).
  - *(Dacă la pasul 2 NU ai salvat un gol nou, Hermi răspunde la `Check-in acum` direct „Ai bifat tot pentru azi. Bravo! Acum lasă telefonul jos.” — fără chip-urile `Da`/`Nu` — iar pe Acasă e deja `excited` cu `1h 20m` și `3/3 bifate`.)*

### Pasul 5: Screen time — antet tipografic & borcanele de sticlă (5:10–6:00 · ~50 s)

- **Prezentator:** `[Prezentator: ___]`
- **Ce apeși:**
  1. Apeși tab-ul **Screen time**.
  2. Arăți antetul mare de sus, apoi faci scroll până la secțiunea **`Timp recâștigat, ultimele 7 zile`** (borcanele de sticlă).
  3. Dai un **tap pe borcanul `Azi`** ca să apară tooltip-ul de detaliu.
  4. Faci un mic scroll până la **`Top aplicații azi`**.
- **Ce spui:**
  > „Încheiem demo-ul pe **Screen time**, unde vedem de unde vin cifrele. Sus avem doar ce contează, fără aglomerație: **3h pe ecran azi** și **Față de media ta de 5h, ai recâștigat 2h**. Dedesubt am transformat evoluția pe ultimele 7 zile într-o grădină cu **borcane de sticlă**: fiecare borcan plin reprezintă media ta inițială de 5 ore, iar planta care crește înăuntru e timpul pe care l-ai recâștigat în ziua respectivă — de la 30 de minute acum șase zile până la 2 ore azi. Când atingi un borcan vezi exact cifrele zilei, iar jos ai **Top aplicații azi**, citit pe Android din `Usage access` — doar totaluri pe aplicație, niciodată conținutul mesajelor.”
- **Ce trebuie să se vadă:**
  - Antetul tipografic direct pe fundal (fără card/chenar): **`3h pe ecran azi`** și **`Față de media ta de 5h, ai recâștigat 2h`** (cu **`2h`** evidențiat în Caramel).
  - Secțiunea **`Timp recâștigat, ultimele 7 zile`**: 7 **borcane cilindrice de sticlă** pe raft, cu plante crescând progresiv (`30m` → `45m` → `1h 5m` → `1h 20m` → `1h 35m` → `1h 50m` → **`2h`** pe borcanul **`Azi`** cu bază Caramel). Sub borcane: **`Borcanul plin = media ta de 5h`**.
  - La tap pe **`Azi`**, apare banner-ul tooltip: **`Azi, până acum`** · **`Screen time: 3h · Recâștigat: 2h`**.
  - Secțiunea **`Top aplicații azi`**: `Instagram` (`42 min`), `TikTok` (`41 min`), `YouTube` (`41 min`), `WhatsApp` (`28 min`), `Chrome` (`28 min`).

---

## 6:00–7:30 — Cum funcționează (arhitectură & AI)

- **Prezentator:** `[Prezentator: ___]`
- **Durată:** 1 min 30 s (pe slide de arhitectură)

**Note de vorbitor:**
- Prezintă lanțul cap-coadă: **`Flutter (Android)` → `FastAPI pe Render (UE)` → `Supabase (PostgreSQL + Auth)`**.
- Punctează cele 4 decizii tehnice pe care juriul le apreciază:
  1. **AI-ul (Gemini) stă exclusiv în backend:** aplicația Flutter nu conține nicio cheie de AI; backend-ul trimite contextul real al zilei (goluri, progres, screen time) și ultimele mesaje către Gemini.
  2. **Tool calling sigur, fără scrieri directe în bază:** când Hermi creează, editează, șterge un gol sau salvează un check-in, AI-ul apelează prin **tool calling** exact aceleași funcții de serviciu ca endpoint-urile manuale (`/goals`, `/checkin`).
  3. **Tot ce face AI-ul se poate face și manual:** dacă pică API-ul AI sau expiră cota, aplicația rămâne 100% funcțională (formulare manuale + fallback determinist pe `/stats` pentru chat).
  4. **Logică centralizată + măsurare curată pe Android:** toate calculele (baseline pe 6 zile, timp recâștigat, timp investit, serii, starea mascotei) stau în backend (`/stats`), deci aplicația și AI-ul văd mereu aceleași cifre. Pe Android citim `UsageStats.queryEvents` (doar totaluri pe aplicație pe zi, excluzând System UI și launcher-ul), iar nudge-urile rulează 100% local (fără costuri AI).

---

## 7:30–8:30 — Impact + ce urmează

- **Prezentator:** `[Prezentator: ___]`
- **Durată:** 1 min (pe slide)

**Note de vorbitor:**
- **De ce contează (impact):**
  > „Într-o țară unde adolescenții de 14–17 ani stau **5h 33m/zi** online, **62%** nu folosesc niciun instrument de monitorizare și **44%** simt deja că stau prea mult pe ecrane, nu lipsa de informație e problema — ci faptul că uneltele existente te fac să te simți vinovat. Hermes mută focusul pe progres pozitiv (**timpul recâștigat**) și pe alternative reale (**timpul investit în tine**).”
- **Ce urmează după hackathon** *(clar marcat ca plan, nu cod existent)*:
  - **Widget Android pe ecranul principal:** vezi starea lui Hermi și timpul recâștigat azi fără măcar să deschizi aplicația.
  - **Pilot de 2 săptămâni** cu liceeni și studenți, plus strat obligatoriu de **siguranță pentru minori** (verificare vârstă, consimțământ parental, GDPR) înainte de lansarea publică.
  - **Distribuție Google Play** (elimină pasul *Allow restricted settings* din Android pentru `Usage access`) și explorare **iOS** (`FamilyControls` / `DeviceActivity`), păstrând același Flutter + FastAPI.
  - **Model freemium etic** (zero reclame, zero vânzare de date) și parteneriate cu școli, universități și programe de wellbeing.

---

## 8:30–9:30 — Echipa + cod QR spre APK

- **Prezentator:** `[Prezentator: ___]`
- **Durată:** 1 min (pe slide final cu cod QR)

**Note de vorbitor:**
- Prezintă rapid echipa (5 roluri decuplate, integrate prin contract API comun și CI automat):
  - **Vlad (R1):** frontend goluri, formular manual și detaliu gol
  - **Darius (R2):** chat, mascota originală Hermi, onboarding, login și notificarea zilnică
  - **Alex (R3):** backend FastAPI și baza de date Supabase
  - **Bogdan (R4):** integrare AI (Gemini), personalitatea lui Hermi, tool calling și rezumat săptămânal
  - **Răzvan (R5):** setup, screen time Android, nudge-uri locale, integrare, deploy pe Render și pitch
- Invită juriul să scaneze **codul QR** de pe ecran:
  > „Dacă vreți să încercați aplicația chiar acum pe Android, codul QR de pe ecran vă duce direct la **APK** — aveți atât versiunea demo offline cu cele 14 zile de date, cât și versiunea live conectată la backend-ul nostru.”
- Propoziția finală (calm și clar):
  > „Celelalte aplicații vor timpul tău. Hermes vrea să ți-l dea înapoi. Vă mulțumim și așteptăm întrebările voastre!”

---

## 9:30–10:00 — Rezervă (30 s)

- **Prezentator:** `[Prezentator: ___]` *(toată echipa)*
- **Durată:** 30 s

**Note de vorbitor:**
- Buffer dedicat predării microfonului și a telefonului între cei 5 vorbitori, eventualelor pauze scurte de tranziție și pornirii sesiunii de **5 minute de Q&A** (răspunsuri pregătite în [`docs/pitch-qa.md`](pitch-qa.md)).

---

## Pregătire cu 30 min înainte

1. **Trezește backend-ul Render** (planul free adoarme după ~15 min; important pentru oricine scanează QR-ul spre APK-ul live sau pentru verificarea API-ului):
   ```powershell
   Invoke-RestMethod https://hermes-api-ijen.onrender.com/health
   ```
2. **Pornește / verifică build-ul demo pe telefonul de scenă** (varianta recomandată — cifre 100% stabile, zero dependență de Wi-Fi):
   ```bash
   cd app
   flutter run --dart-define=DEMO=true
   ```
   Sau instalează din timp APK-ul release de demo (`hermes-demo.apk`):
   ```bash
   cd app
   flutter build apk --release --dart-define=DEMO=true
   ```
   *(Atenție: `DEMO=true` are prioritate chiar dacă dai și `API_URL`, sare automat peste login și onboarding direct pe Acasă, nu citește screen time-ul real și păstrează active ambele scurtături long press.)*
3. **Verifică ANIMAȚIILE PORNITE pe telefon** *(critic: dacă animațiile de sistem sunt oprite, `MediaQuery.disableAnimations` devine `true` și NU apar ploaia de frunze la bifarea „Citit” și creșterea animată a plantelor în borcane!)*:
   - `Setări → Accesibilitate → Îmbunătățiri vizibilitate → „Elimină animațiile”` → **OPRIT**
   - `Opțiuni dezvoltator → Scară durată animator` → **1x**
4. **Configurează „Nu deranja” (Do Not Disturb) pe telefon:**
   - Activează **Nu deranja** ca să nu apară mesaje personale pe proiector.
   - Adaugă **excepție pentru `hermes_app`** în setările DND (altfel notificarea de nudge de la pasul 3 nu sare vizibil în partea de sus a ecranului!).
   - Verifică și că `hermes_app` are permisiunea de notificări acordată (poți testa o dată long press-ul pe limita Instagram cu 30 min înainte).
5. **Pregătește afișajul și oglindirea:**
   - **Luminozitate la 100%**, **auto-rotate OPRIT**, screen timeout setat pe 5–10 min.
   - Oglindire ecran pe cablu USB (`scrcpy`) sau HDMI; verifică `flutter devices` și claritatea textului pe proiector.
   - Scanează cu un alt telefon **codul QR** de pe slide-ul final ca să confirmi că link-ul către APK se deschide corect.
6. **Doar dacă rulați și varianta live (`API_URL`, backend pe Render)** — verificările din `scripts/README.md` (#76):
   ```powershell
   python scripts/smoke_test.py --base-url https://hermes-api-ijen.onrender.com --check-ai
   # Supabase → SQL Editor: SQL-ul de reset din scripts/README.md (goluri, screen time, chat pentru hermes-demo)
   python scripts/seed_demo.py --reset
   python scripts/smoke_test.py --base-url https://hermes-api-ijen.onrender.com --demo
   ```
   `--check-ai` scrie în istoricul chat-ului, deci rulați-l înainte de SQL-ul de reset. SQL-ul șterge datele lui `hermes-demo`: anunțați echipa. `--demo` trebuie să scrie `All good.`
7. **Reset final cu 2 minute înainte să urcați pe scenă:**
   - Dacă rulezi cu laptop atașat (`flutter run --dart-define=DEMO=true`): apasă **`Shift+R`** (Hot restart) în terminal.
   - Dacă rulezi din `hermes-demo.apk`: închide complet aplicația din Recents (Force stop / swipe away) și redeschide-o.
   - Cu backend live: SQL-ul de reset, `python scripts/seed_demo.py --reset`, apoi `python scripts/smoke_test.py --base-url https://hermes-api-ijen.onrender.com --demo` (ține și Render treaz).
   - Verifică pe **Acasă**: Hermi e `happy`, `Timp recâștigat: 2h`, `Timp investit în tine: 1h`, `Screen time azi: 3h`, `Citit` e nebifat (`40%`), `2/3 bifate`.

---

## Plan B (dacă pică oglindirea, cablul, Wi-Fi-ul sau telefonul)

**Regulă:** nu depana live mai mult de **10 secunde**. Treci calm pe una dintre rezervele pregătite din timp:

1. **Dacă pică aplicația sau telefonul principal (baterie, cablu USB slab, restart neașteptat):**
   - Treci direct pe **telefonul de rezervă** al unui coleg, care are deja instalat **`hermes-demo.apk`** (cu animațiile pornite și DND configurat cu excepție pentru `hermes_app`).
   - *Scurtă tranziție:* „Trecem pe telefonul de rezervă cu exact același build demo ca să nu pierdem secunde cu cablul.”
2. **Dacă pică oglindirea ecranului (`scrcpy` / HDMI) pe ambele telefoane:**
   - Deschide **video-ul de backup** (`demo-backup.mp4`, înregistrat după ghidul din [`docs/video-backup.md`](video-backup.md)), ținut **local** în același folder cu slide-urile și deja deschis într-o fereastră de player pe **mute**.
   - Prezentatorul de demo vorbește live peste video, urmând exact pașii 1–5 (Acasă → Goluri → Nudge → Check-in cu Hermi → Screen time).
   - *Scurtă tranziție:* „Avem o problemă cu oglindirea pe proiector, așa că rulăm înregistrarea făcută direct de pe telefon și vă explicăm live fiecare pas.”
3. **Dacă pică Wi-Fi-ul din sală:**
   - Demo-ul cu `--dart-define=DEMO=true` (`hermes-demo.apk`) este **100% offline** — nu te afectează deloc. Slide-urile trebuie ținute și **local** (PDF / PowerPoint descărcat), ca să nu depindă de internet.
