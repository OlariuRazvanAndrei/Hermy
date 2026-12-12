# Scenariu demo live (maxim 3 minute)

Scenariul complet pentru pitch-ul Hermes, aliniat cu aplicația actuală (mascota originală **Hermi**, onboarding interactiv, metrici separate, nudge pe limită de aplicație, check-in în chat și screen time).

---

## Deschidere (0:00–0:25, fără telefon / pe slide-ul de problemă)

**Textul de deschidere (păstrează-l cuvânt cu cuvânt):**

> „Câte ore ați stat azi pe telefon? … potrivit OMS, România e pe primul loc în Europa la adolescenți dependenți de social media … Noi am construit o aplicație care face exact invers: în loc să-ți ia timpul, ți-l dă înapoi.”

**Cifre de suport (la îndemână pe slide sau pentru tranziție):**
- **ANCOM:** **4h19m/zi** online; **62%** dintre adolescenți nu folosesc niciun instrument de monitorizare.
- **OMS 2022:** România pe primul loc în Europa la adolescenți cu utilizare problematică / dependență de social media.
- **Eurobarometru:** **44%** în România față de **41%** media UE.

---

## Demo live pas cu pas (0:25–2:55, total ~2 min 55 s)

Datele de mai jos sunt cele exacte din `app/lib/services/demo_data.dart` și din `scripts/seed_demo.py`: 14 zile de istoric, baseline **5h** (media primelor 6 zile), screen time azi **3h**, **Sală** bifat azi, **Citit** nebifat azi (gata pentru check-in live), limită **Max 60 min Instagram** la **42 min**.

### 1. Onboarding cu Hermi (0:25–0:50)
- **Ce apeși:**
  - Pe **pagina 1**, apeși o dată direct pe **Hermi** (sare și chicotește), apoi **`Mai departe`**.
  - Pe **pagina 2**, apeși pe rând chip-urile **`5h de scroll`** → **`o zi normală`** → **`goluri bifate`**, apoi **`Mai departe`**.
  - Pe **pagina 3**, arăți ora mare **`20:00`** (se poate schimba la tap) și comutatorul **`Trimite-mi notificarea zilnică`**, apoi apeși **`Hai să începem!`** (userul nou aterizează pe **Goluri**, apoi treci pe **Acasă**).
- **Ce spui:**
  > „Când intri prima dată, faci cunoștință cu Hermi — mascota noastră originală, care reacționează direct la cât timp stai pe ecran. Îi alegi o singură oră pe zi pentru un check-in scurt, sub un minut, și gata.”
- **Ce trebuie să se vadă:**
  - Habitatul cu două straturi (`HabitatScaffold`): cerul de sus își schimbă vremea în timp real după starea lui Hermi (`excited` cu soare pe pagina 1 → `sad` înnorat cu lacrimă la `5h de scroll` → `neutral` pal la `o zi normală` → `excited` cu steluțe la `goluri bifate` → `happy` senin pe pagina 3).
  - Textele exacte: *„Salut! Eu sunt Hermi.”*, *„Simt cât stai pe telefon”*, *„Vin pe la tine o dată pe zi”*.
  - *Notă din cod (`config.dart`, `main.dart`):* în modul `--dart-define=DEMO=true`, aplicația sare automat peste login și onboarding și pornește direct pe **Acasă**. Ca să arăți onboarding-ul live, folosești fie prima pornire cu `--dart-define=API_URL=...` (date curățate pe telefon), fie **Laboratorul** (`flutter run -t lib/main_playground.dart` → Onboarding). *(Dacă e configurat și Supabase fără `DEMO=true`, apare mai întâi `LoginScreen`, unde Hermi își acoperă ochii — „Nu mă uit, promit.” — când scrii parola.)*

### 2. Acasă — timp recâștigat vs timp investit (0:50–1:20)
- **Ce apeși:**
  - Deschizi tab-ul **Acasă** (faci un mic scroll ca să fie vizibilă și lista **Golurile tale azi**).
- **Ce spui:**
  > „Metrica noastră principală e **timpul recâștigat**: față de media lui de 5 ore pe zi, utilizatorul are azi 3 ore pe telefon, deci **2 ore recâștigate** măsurate de sistem. Separat, vedem **1 oră investită în tine** din activitățile bifate — nu le adunăm niciodată, pentru că sunt surse diferite și nu vrem să numărăm aceleași minute de două ori.”
- **Ce trebuie să se vadă:**
  - Eticheta discretă **`Date demo`** (doar în mod demo/mock; dispare pe backend-ul real).
  - **Hermi** în starea **`happy`** cu mesajul: *„Bun început! Mai ai de bifat: Citit.”*
  - Rândul de două carduri separate: **`Timp recâștigat: 2h`** (*față de media de 5h*) și **`Timp investit în tine: 1h`** (*din golurile bifate azi*).
  - Sub ele: **`Screen time azi: 3h`** (*serie: 6 zile la rând*).
  - Secțiunea **`Golurile tale azi`**:
    - **Sală** — bifat verde, `62% din țintă · serie 3 zile`;
    - **Citit** — nebifat, `40% din țintă · serie 5 zile`;
    - **Max 60 min Instagram** — bifat verde, `42 min din 1h folosite`.
  - Jos: *„Celelalte aplicații vor timpul tău. A noastră vrea să ți-l dea înapoi.”*

### 3. Goluri (1:20–1:40)
- **Ce apeși:**
  - Apeși tab-ul **Goluri**. Arăți cardurile fără să bifezi încă `Citit` (îl lăsăm pentru check-in-ul din Chat).
- **Ce spui:**
  > „Avem două tipuri de goluri: activități reale, precum Sală și Citit, și limite de aplicații care se verifică automat din screen time. O regulă de arhitectură la noi e că **tot ce face AI-ul poate face și utilizatorul manual** — fiecare activitate are propriul buton `Bifează azi`.”
- **Ce trebuie să se vadă:**
  - **Sală** (chip `Activitate`, `1h pe sesiune · 16 sesiuni`, buton **`Bifează azi`**).
  - **Citit** (chip `Activitate`, `20 min pe sesiune · 25 zile`, buton **`Bifează azi`**).
  - **Max 60 min Instagram** (chip `Limită de ecran`, `Limită 1h pe zi · com.instagram.android`, text *„Se verifică automat din screen time.”*, fără buton de bifat).
  - Jos-dreapta: butonul **`Gol nou`**.

### 4. Long press pe limita Instagram = nudge (1:40–1:55)
- **Ce apeși:**
  - Apeși tab-ul **Screen time** și faci **long press** pe rândul **`Max 60 min Instagram`** (`42 din 60 min`) din secțiunea **Limite** *(în cod, trigger-ul ascuns de nudge este pe `_limitRow` din `screen_time_screen.dart`, activ când `DEMO=true` sau în build debug)*.
- **Ce spui:**
  > „Când te apropii de 80% din limita unei aplicații, Hermi îți trimite un nudge local — fără apel AI și fără să te certe, iar dacă depășești limita îți propune direct una dintre activitățile tale nebifate azi.”
- **Ce trebuie să se vadă:**
  - Vibrație ușoară și notificare Android reală în partea de sus a ecranului (canal `nudges`):
    - Titlu: **`Aproape de limită pe Instagram`**
    - Mesaj: **`Mai ai 18 min pe Instagram azi. Hai să le lăsăm pe mâine?`**
  - *(Nudge-ul de demo forțează pragul „aproape” pe datele 42/60 min și ignoră orele de liniște `23:00–08:00`.)*

### 5. Chat: check-in cu Hermi (1:55–2:30)
- **Ce apeși:**
  - Revii pe tab-ul **Acasă** și faci **long press pe Hermi** (vibrație medie; activ în `DEMO=true` sau build debug). Aplicația sare singură în tab-ul **Chat** și trimite **`Check-in acum`** *(alternativ, pe un build release live fără scurtătură, apeși tab-ul **Chat** și chip-ul rapid **`Check-in`**)*.
  - După ce Hermi întreabă de **Citit**, apeși chip-ul rapid **`Da`** (sau scrii `da` în câmpul `Scrie-i lui Hermi` și apeși săgeata `↑`).
  - Revii scurt (3–4 secunde) pe **Acasă** ca juriul să vadă efectul imediat.
- **Ce spui:**
  > „Check-in-ul zilnic durează sub un minut. Hermi știe din context că Sala e bifată și întreabă doar de Citit; când răspund `Da`, AI-ul apelează exact aceeași funcție de check-in ca butonul manual — nu scrie direct în baza de date — și mă trimite afară din aplicație.”
- **Ce trebuie să se vadă:**
  - În **Chat**: habitatul lui Hermi sus (expresia `thinking` + punctele animate cât așteaptă răspunsul, `listening` când tastezi), mesajele lui Hermi fără bulă în fontul lui (Bricolage Grotesque), mesajele tale ca pastile verzi pe dreapta.
  - Chip-ul **`Check-in`** se schimbă automat în **`Da`** / **`Nu`** când mesajul lui Hermi se termină cu `?`.
  - **În mod `DEMO=true` (offline):** Hermi întreabă *„Hai la check-in! Ai făcut «Citit» azi (20 min)? Răspunde da sau nu.”*, apoi răspunde *„Bravo! Gata pe astăzi. Acum lasă telefonul jos!”*
  - **Cu AI live (`API_URL`, `POST /chat`):** AI-ul din backend citește situația zilei, întreabă de `Citit`, apelează tool-ul `save_checkin` (`checkin_created: true` în `ChatReply`), răspunde în 2–3 propoziții scurte cu noua `mascot_state` și te trimite afară din aplicație. *(Dacă AI-ul e indisponibil, `POST /chat` întoarce tot `200` cu textul de la `/stats`, fără eroare.)*
  - La revenirea pe **Acasă**: **Hermi** trece din `happy` în **`excited`** (*„Tot ce ți-ai propus azi e bifat! Ai recâștigat 2h și ai investit 1h 20m în tine.”*), **`Timp investit în tine`** crește la **`1h 20m`**, iar **`Citit`** e bifat verde la **`44% din țintă · serie 6 zile`**.

### 6. Screen time & închidere (2:30–2:55)
- **Ce apeși:**
  - Apeși tab-ul **Screen time** și faci scroll lent în jos prin **Top aplicații azi** și **Ultimele 7 zile**.
- **Ce spui:**
  > „Pe Android citim direct evenimentele de utilizare prin `Usage access` — doar totaluri zilnice pe aplicație, fără conținut din mesaje și fără System UI sau launcher. Vedem exact unde se duce timpul azi și cum scade treptat în ultimele 7 zile, de la 5 ore media inițială la 3 ore azi.”
- **Ce trebuie să se vadă:**
  - Sus: **`Total azi: 3h`** și **`Timp recâștigat: 2h`**.
  - **Limite:** `Max 60 min Instagram` · **`42 din 60 min`** (bară de progres la 70%).
  - **Top aplicații azi:** `Instagram` (`42 min`), `TikTok` (`41 min`), `YouTube` (`41 min`), `WhatsApp` (`28 min`), `Chrome` (`28 min`).
  - **Ultimele 7 zile:** scădere vizibilă zi de zi: `4h 30m` → `4h 15m` → `3h 55m` → `3h 40m` → `3h 25m` → `3h 10m` → `Azi, până acum: 3h`.

---

## Pregătire cu 30 min înainte

1. **Alege varianta de rulare (recomandat: build demo stabil; opțional: backend live pentru AI):**
   - **Varianta principală (cifre 100% stabile, zero dependență de Wi-Fi):**
     ```bash
     cd app
     flutter run --dart-define=DEMO=true
     ```
     Sau instalează din timp APK-ul release de demo (`hermes-demo.apk`):
     ```bash
     cd app
     flutter build apk --release --dart-define=DEMO=true
     ```
     *(Atenție: `DEMO=true` are prioritate chiar dacă dai și `API_URL`, sare automat peste login și onboarding, nu citește screen time-ul real și păstrează active scurtăturile long press.)*
   - **Dacă arătăm chat AI live pe Render (și onboarding la prima pornire):**
     1. **Trezește backend-ul Render** (planul free adoarme după ~15 min; prima cerere durează 30–60 s):
        ```powershell
        Invoke-RestMethod https://hermes-api-ijen.onrender.com/health
        ```
     2. **Verifică AI-ul, resetează și încarcă datele demo** pe user-ul `hermes-demo` (detalii: `scripts/README.md`):
        ```powershell
        python scripts/smoke_test.py --base-url https://hermes-api-ijen.onrender.com --check-ai
        # Supabase → SQL Editor: SQL-ul de reset din scripts/README.md (screen time + chat vechi)
        python scripts/seed_demo.py --reset
        python scripts/smoke_test.py --base-url https://hermes-api-ijen.onrender.com --demo
        ```
        Verifică în rezumatul afișat: `Mascotă: happy`, `Timp recâștigat: 2h`, `Timp investit azi: 1h`, `Sală: 62%`, `Citit: 40% (nebifat azi)`, `Max 60 min Instagram: 70% (42/60 min)`.
     3. **Rulează aplicația în mod debug** spre backend (în debug rămân active și cele două scurtături long press, `kHiddenToolsEnabled == true`):
        ```bash
        cd app
        flutter run --dart-define=API_URL=https://hermes-api-ijen.onrender.com
        ```
        *Capcană:* pe tab-ul **Screen time**, apasă **`Nu acum`** (nu acorda Usage access pe telefonul de demo), altfel telefonul urcă screen time-ul real peste cifrele încărcate de `seed_demo.py`.
     4. Pentru a revedea onboarding-ul pe același telefon înainte de pitch: *Setări → Aplicații → hermes_app → Stocare → Șterge datele* (sau deschide-l din `flutter run -t lib/main_playground.dart` → Onboarding).

2. **Pregătește telefonul de scenă:**
   - Activează **Nu deranja (Do Not Disturb)** ca să nu apară mesaje personale pe proiector, **dar permite notificările de la `hermes_app`** în excepțiile DND (altfel banner-ul de nudge nu sare pe ecran la pasul 4!).
   - Setează **luminozitatea la maxim (100%)** și oprește **auto-rotate**.
   - Pornește oglindirea ecranului (`scrcpy` pe cablu USB sau HDMI) și verifică în terminal `flutter devices`.

3. **Reset final cu 2 minute înainte să urci pe scenă:**
   - În mod `DEMO=true` cu laptop atașat: apasă **`Shift+R`** (Hot restart) în terminalul `flutter run`.
   - Cu backend live: SQL-ul de reset, `python scripts/seed_demo.py --reset`, apoi `python scripts/smoke_test.py --base-url https://hermes-api-ijen.onrender.com --demo` (trebuie să scrie `All good.`; ține și Render treaz).
   - Verifică pe **Acasă**: Hermi e `happy`, `Timp recâștigat: 2h`, `Timp investit în tine: 1h`, `Screen time azi: 3h`, `Citit` e nebifat (`40%`).

---

## Plan B (dacă pică Wi-Fi, Render sau oglindirea telefonului)

**Regulă:** nu depana live mai mult de **10 secunde**. Treci calm pe una din cele două rezerve pregătite din timp:

1. **Dacă pică Wi-Fi-ul sau Render (când ești pe backend live):**
   - Treci direct pe **APK-ul demo (`hermes-demo.apk`)** instalat dinainte pe telefon (sau pe telefonul de rezervă al unui coleg — reține că `hermes-demo.apk` și `hermes-live.apk` au același `applicationId`, deci pe un singur telefon poate fi instalat doar unul odată).
   - `hermes-demo.apk` merge 100% offline, are exact aceleași date pe 14 zile și ambele scurtături ascunse (long press pe limita Instagram = nudge, long press pe Hermi = `Check-in acum`).
   - *Scurtă explicație:* „Să nu depindem de Wi-Fi-ul din sală, continuăm pe build-ul offline cu exact același set de date de 14 zile.”

2. **Dacă pică oglindirea ecranului, cablul USB sau telefonul:**
   - Deschide **video-ul de backup** (`demo-backup.mp4`, înregistrat după ghidul din [`docs/video-backup.md`](video-backup.md)), ținut **local** în același folder cu slide-urile și deja încărcat într-o fereastră de player pe **mute**.
   - Vorbești live peste video, urmând exact pașii 1–6 de mai sus.
   - *Tranziție scurtă:* „Avem o mică problemă cu oglindirea telefonului, așa că rulez înregistrarea făcută direct de pe telefon și vă explic live ce se întâmplă.”

---

## 3 întrebări probabile de la juriu (răspunsuri scurte)

### 1. De ce măsurați „timpul recâștigat” și nu doar screen time-ul zilnic?
Screen time-ul brut arată doar „cât ai greșit” și creează vinovăție; 3 ore pe zi poate fi mult pentru cineva și un progres mare pentru cineva care stătea 5 ore. **Timpul recâștigat** (`max(0, baseline − azi)`, unde baseline-ul e media primelor 6 zile) măsoară progresul pozitiv față de propriul tău obicei — exact orele pe care le recuperezi pentru viața reală.

### 2. Cum gestionați confidențialitatea datelor de screen time?
Pe Android, `Usage access` necesită consimțământ explicit în setările sistemului (aplicația explică clar ce citește și ce nu citește înainte să deschidă setările și funcționează și fără permisiune). Citim **doar totaluri zilnice per aplicație** (`app`, `app_label`, `minutes`) — niciodată mesaje, conținut sau ecrane — și excludem `com.android.systemui` și launcher-ele (`screen_time_service.dart`). Aplicația Flutter nu conține chei AI; toate apelurile către Gemini/Claude trec doar prin backend.

### 3. De ce nu adunați „timpul recâștigat” cu „timpul investit în tine”?
Pentru că sunt două surse diferite care se pot suprapune: **timpul recâștigat** (`2h`) e măsurat obiectiv de telefon, iar **timpul investit în tine** (`1h 20m`) e declarat de utilizator când bifează activitățile. Ora de sală și cele 20 de minute de citit pot fi chiar în interiorul celor 2 ore în care nu ai stat pe telefon — dacă le-am aduna (`3h 20m`), am număra același timp de două ori. Le afișăm separat și îl lăsăm pe Hermi să le lege într-o singură propoziție.
