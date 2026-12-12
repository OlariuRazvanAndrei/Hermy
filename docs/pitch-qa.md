# Pregătire Q&A pentru juriu (Pitch Hermes)

Document de referință pentru sesiunea de întrebări și răspunsuri după demo. Toate detaliile tehnice și cifrele provin din codul și documentația actuală a proiectului (`README.md`, `docs/api-contract.md`, `docs/demo-script.md`, `backend/services/`, `app/lib/services/screen_time_service.dart`); tot ce nu este încă implementat este marcat explicit ca **plan**.

---

## 1. Întrebări probabile de la juriu

### Produs și impact

#### 1. De ce măsurați „timpul recâștigat” și nu doar screen time-ul zilnic?
Screen time-ul brut arată doar cât ai greșit și creează vinovăție, iar 3 ore pe zi pot însemna mult pentru o persoană și un progres real pentru cineva care stătea 5 ore. Noi calculăm **timpul recâștigat** ca `max(0, baseline − screen time azi)`, unde baseline-ul este media primelor 6 zile cu date (fără ziua în curs), astfel încât fiecare utilizator își măsoară progresul față de propriul obicei. În contextul în care datele ANCOM 2026 arată 5h 33m/zi online la adolescenții de 14–17 ani (față de 4h 19m media pe toate vârstele) și 62% dintre adolescenți nu folosesc niciun instrument de monitorizare, o metrică pozitivă încurajează continuitatea în locul abandonului.

#### 2. De ce nu adunați „timpul recâștigat” cu „timpul investit în tine”?
Cele două metrici provin din surse diferite și se pot suprapune: **timpul recâștigat** este măsurat obiectiv de telefon, iar **timpul investit în tine** este suma minutelor din golurile `activity` bifate de utilizator. O oră la sală și 20 de minute de citit pot avea loc chiar în interiorul celor 2 ore în care nu ai stat pe telefon, deci adunarea lor ar număra același timp de două ori. Le afișăm în carduri separate pe ecranul Acasă și îl lăsăm pe Hermi să le lege natural într-o singură propoziție, fără să le însumeze vreodată.

#### 3. Cu ce diferă Hermes de Digital Wellbeing integrat în Android și cum evitați să creați o altă dependență?
Instrumentele native de sistem pun bariere rigide și arată grafice reci, pe când Hermes leagă reducerea ecranului de alternative concrete din viața reală (goluri `activity` alături de limite `screen_limit` verificate automat) și folosește o mascotă originală (hamsterul Hermi) cu ton cald, niciodată moralizator. Aplicația în sine este proiectată să fie folosită sub un minut pe zi: nu are feed-uri, nu are scroll infinit, are butoane rapide (`Check-in`, `Da`, `Nu`), trimite o singură notificare zilnică (omisă dacă totul e deja bifat) și încheie conversația trimițând utilizatorul afară din aplicație.

---

### Tehnic (arhitectură, AI, date)

#### 4. Cum funcționează arhitectura și cum vă asigurați că AI-ul nu corupe datele utilizatorului?
Aplicația Flutter (Android) comunică printr-un contract REST strict (`docs/api-contract.md`) cu un backend FastAPI (Python) găzduit pe Render și legat la Supabase (PostgreSQL + Auth), iar apelurile către Gemini sau Claude se fac exclusiv din backend prin `httpx`. Conform regulilor noastre obligatorii de arhitectură, AI-ul nu scrie niciodată direct în baza de date, ci apelează prin tool calling (`create_goal`, `update_goal`, `delete_goal`, `save_checkin`, cu limită de 5 runde) exact aceleași funcții de validare din `backend/services/` ca endpoint-urile manuale. În plus, orice acțiune a mascotei are echivalent manual în interfață, iar ștergerea unui gol necesită confirmarea clară a utilizatorului.

#### 5. Ce se întâmplă dacă pică API-ul de AI, expiră cota sau utilizatorul nu are internet?
Dacă lipsește `AI_API_KEY` sau furnizorul AI returnează eroare de rețea ori cotă depășită (`AiError`), `POST /chat` răspunde tot cu HTTP 200 folosind textul și starea calculate determinist în `/stats` (sau textul fix `weekly_message()` pentru „Rezumat săptămânal”). Toate operațiile esențiale — creare, editare, ștergere goluri și check-in — rămân 100% funcționale manual din ecranul Goluri, fără AI. Nudge-urile locale la limita de aplicație folosesc golurile salvate în cache pe telefon (`shared_preferences`), așa că avertizările la 80% și 100% funcționează și când serverul nu poate fi contactat.

#### 6. Cum măsurați exact screen time-ul pe Android și cum funcționează nudge-urile fără costuri AI?
În `screen_time_service.dart` citim evenimentele brute prin `UsageStats.queryEvents` pe ultimele 8 zile (ora României), reconstruim sesiunile pe prim-plan (închizând sesiunea la pauză, ecran oprit sau shutdown și tăind-o la miezul nopții), excludem `com.android.systemui` și launcher-ele și trimitem doar totaluri zilnice prin upsert (`POST /screen-time`). Nudge-urile (`nudge_rules.dart`) sunt evaluate 100% local, la fiecare sincronizare și printr-un task periodic `workmanager` la 15 minute, fără niciun apel AI. Ele se declanșează la pragurile de 80% și 100% din limita zilnică, cel mult o dată pe gol și prag pe zi, respectă orele de liniște `23:00–08:00` și propun o activitate nebifată din golurile utilizatorului (sau „o plimbare”).

#### 7. Cum își amintește mascota progresul utilizatorului și de ce nu faceți calculele direct pe telefon?
Toată logica de business — serii de zile, procente, baseline pe 6 zile, timp recâștigat/investit, starea mascotei și rezumatul săptămânal — trăiește în backend (`services/stats.py` și `services/weekly.py`, pe fusul orar `Europe/Bucharest`), astfel încât aplicația doar afișează și rămâne subțire și consecventă cu AI-ul. La fiecare mesaj în `/chat`, backend-ul injectează în system prompt situația reală a zilei (goluri cu ID-uri, progres, top 5 aplicații, rezumatul pe 7 zile) împreună cu ultimele 20 de mesaje din tabelul `chat_messages`. Astfel mascota nu inventează minute și nu trebuie să ghicească ce a bifat utilizatorul ieri.

---

### Confidențialitate și siguranță

#### 8. Ce date trimite exact telefonul pe server și unde sunt stocate?
Telefonul trimite la `POST /screen-time` exclusiv totaluri agregate pe zi și aplicație: data, numele pachetului (ex. `com.instagram.android`), eticheta afișată (`Instagram`) și numărul de minute — niciodată mesaje, conținut de pe ecran, poze sau istoric de navigare. Alături de acestea, pe server ajung doar golurile, check-in-urile și mesajele din chat introduse voluntar de utilizator, iar aplicația Flutter nu conține nicio cheie AI. Backend-ul rulează pe Render în regiunea Frankfurt (UE), iar tabelele din Supabase au Row Level Security activat și sunt accesate doar prin backend, cu filtrare după `user_id`.

#### 9. Permisiunea `Usage access` pare intruzivă — cum câștigați încrederea utilizatorului și ce face aplicația dacă refuză?
Pe Android, `PACKAGE_USAGE_STATS` nu poate fi acordată prin popup silențios; înainte de a trimite utilizatorul în setări, afișăm un ecran dedicat (`UsageAccessView`) care explică transparent în trei puncte „Ce citim”, „Ce NU citim” și „Unde ajung datele”. Dacă utilizatorul apasă „Nu acum”, aplicația funcționează fără blocaje pentru golurile de tip `activity`, check-in și chat, iar în lipsa datelor de screen time pe ziua curentă nu presupune 0 minute, ci afișează timpul recâștigat ca 0 (necunoscut).

#### 10. Aplicația se adresează și adolescenților (conform datelor OMS/ANCOM citate) — cum gestionați siguranța minorilor?
În MVP-ul actual, suprafața de risc este redusă prin design: nu există funcții sociale, feed-uri publice sau chat între utilizatori, iar system prompt-ul impune mascotei un ton prietenos, non-moralizator și răspunsuri scurte (2–3 propoziții) care închid rapid conversația; dacă filtrele furnizorului AI blochează un răspuns, backend-ul cade automat pe textul determinist din `/stats`. Totuși, recunoaștem deschis că **nu avem încă** implementate verificarea vârstei, consimțământul parental conform GDPR sau un strat dedicat de moderare a mesajelor — acestea sunt **planificate** obligatoriu înainte de orice lansare publică pentru minori, alături de ștergerea completă a contului și a datelor la cerere.

---

### Business și viitor

#### 11. Cum ar putea crește produsul după hackathon? *(plan)*
*(Notă: funcționalitățile de creștere de mai jos sunt **plan**, nu cod implementat în hackathon.)* Creșterea inițială ar veni din parteneriate cu licee, universități, asociații de studenți și programe de consiliere școlară sau ONG-uri preocupate de digital wellbeing, pornind de la problema documentată de ANCOM, OMS și Eurobarometru în România. Pe produs, am adăuga o opțiune voluntară de partajare a unui card simplu cu orele recâștigate săptămânal (fără clasamente competitive care ar încuraja trișatul) și un widget Android pe ecranul principal care reamintește discret de Hermi fără a deschide aplicația.

#### 12. Cum ați monetiza Hermes fără să contraziceți misiunea de a da timpul înapoi? *(plan)*
*(Notă: monetizarea este **plan** post-hackathon; în cod nu există plăți sau reclame.)* Excludem din principiu reclamele și vânzarea datelor de utilizare, pentru că ambele ne-ar crea interesul să ținem utilizatorul cât mai mult în aplicație — exact opusul misiunii noastre. Modelul planificat este **freemium etic** (funcțiile de bază — screen time, goluri, check-in manual, nudge-uri locale — rămân gratuite, iar un abonament opțional acoperă costurile de AI conversațional extins, rapoarte pe termen lung și personalizări cosmetice pentru Hermi/habitat), completat de licențiere B2B/instituțională pentru școli, universități și programe de wellbeing ale companiilor.

---

### Echipă

#### 13. Cum v-ați împărțit rolurile în echipă și cum ați integrat totul în timpul hackathonului?
Suntem 5 membri cu responsabilități decuplate: Vlad (R1: frontend goluri), Darius (R2: chat, mascota Hermi, notificări zilnice, login și onboarding), Alexandru-Augustin (R3: backend FastAPI + Supabase), Bogdan (R4: AI, personalitatea mascotei, tool calling și rezumat săptămânal) și Răzvan (R5: setup, screen time pe Android, nudge-uri, integrare, deploy pe Render și pitch). Am înghețat din prima oră contractul JSON (`docs/api-contract.md`) și interfața `ApiService`, folosind mod mock/demo în Flutter și `MemoryDb` în backend ca să lucrăm în paralel fără să ne blocăm unii pe alții, apoi am integrat totul prin PR-uri pe `dev` documentate în `docs/CHANGELOG.md`.

#### 14. Ce dovadă aveți că aplicația e stabilă și nu doar un demo fragil de scenă?
Avem două pipeline-uri de CI în GitHub Actions (`flutter-ci.yml` și `backend-ci.yml`) care rulează automat analiza statică și suitele de teste (`flutter analyze` + `flutter test` cu teste unitare, widget și golden, respectiv `pytest` pe backend), plus scriptul `scripts/smoke_test.py` pentru verificarea conexiunii reale la Supabase. Am publicat și APK-uri instalabile (`hermes-demo.apk` offline și `hermes-live.apk` pe backend-ul live de pe Render), iar în aplicație sunt tratate explicit cazurile de cold start, erori de rețea (cu mesaj în română și „Reîncearcă”) și absența AI-ului.

---

## 2. Slăbiciuni pe care le recunoaștem (și cum răspundem onest)

| Slăbiciune reală (verificată în cod) | Cum răspundem onest juriului |
|---|---|
| **Doar Android (fără iOS acum).** Citirea screen time-ului depinde de API-ul Android `UsageStatsManager` (`PACKAGE_USAGE_STATS`). | „Am ales să livrăm un MVP real pe Android cu screen time măsurat pe telefon, nu doar date simulate. Pe iOS, accesul la screen time cere framework-ul `FamilyControls`/`DeviceActivity` și aprobare specială de la Apple — e în planul post-hackathon, iar interfața fiind în Flutter, restul aplicației se portează direct.” |
| **AI-ul poate greși și nu a fost încă testat la scală cu cheie live.** În `backend/README.md` notăm transparent că testele automate de chat folosesc AI simulat, iar un LLM poate interpreta greșit un gol sau poate rămâne fără cotă. | „Nu ne bazăm orbește pe AI: modelul nu scrie niciodată direct în bază, ci apelează serviciile validate ale backend-ului, cu limită de 5 runde și confirmare explicită la ștergere. Utilizatorul poate face totul manual, iar dacă AI-ul cade, `/chat` revine automat pe mesajele deterministe din `/stats`.” |
| **Backend pe Render plan free (cold start 30–60 s; `MemoryDb` dacă lipsesc cheile Supabase).** Planul gratuit adoarme după ~15 min de inactivitate, iar fără variabilele Supabase datele stau doar în memorie. | „Pentru hackathon folosim Render free în Frankfurt și am atenuat cold start-ul cu timeout de 60 s, mesajul «Se trezește serverul…» în aplicație și un cron GitHub Actions (`keep-alive.yml`) la 10 minute. Persistența în Supabase e deja implementată și verificată cu `smoke_test.py`; în producție am trece pe o instanță dedicată fără sleep.” |
| **Login-ul este opțional în build-ul de hackathon.** `AuthService` și validarea tokenului în `backend/services/auth.py` există, dar fără cheile Supabase la build aplicația rulează pe `DEMO_USER_ID` (`hermes-demo` pe Render). | „Am lăsat login-ul decuplabil prin `--dart-define` ca juriul și testerii să poată încerca aplicația imediat, fără fricțiune de înregistrare. Autentificarea Supabase și verificarea `Authorization: Bearer` sunt deja în cod și se activează prin configurarea variabilelor de mediu.” |
| **Golurile `activity` sunt auto-declarate, iar baseline-ul cere zile trecute.** Timpul investit depinde de onestitatea utilizatorului, iar timpul recâștigat e 0 în prima zi (fără istoric anterior). | „Tocmai de aceea separăm strict timpul măsurat de telefon de cel declarat și nu avem clasamente publice care să motiveze trișatul — aplicația e un instrument personal, nu o competiție. Zilele fără date nu sunt numărate ca 0 minute și nici nu rup seriile la limite.” |
| **Fricțiune la sideloading pe Android 13+/15+ și optimizarea bateriei.** APK-urile de hackathon sunt semnate cu cheia `debug`, cer *Allow restricted settings* pentru `Usage access`, iar unii producători (Samsung, Xiaomi) pot întârzia `workmanager` sau notificările. | „Pasul *Allow restricted settings* apare doar la instalarea manuală prin APK; publicarea prin Google Play (cu declarația pentru `PACKAGE_USAGE_STATS`) îl elimină. Pentru fiabilitatea nudge-urilor și a notificării zilnice am adăugat `RECEIVE_BOOT_COMPLETED` și evaluare la fiecare deschidere sau revenire în aplicație.” |
| **Câteva piese de legătură rămase neconectate cap-coadă în MVP.** Endpoint-ul `POST /chat/goal-draft` există în backend, dar nu e legat încă în `ApiService` în Flutter; `ai_reply` la check-in-ul manual este un text fix; personalitatea din `backend/services/mascot.py` încă nu poartă numele „Hermi” (setat în `config.dart`). | „Am oprit funcționalitățile noi din timp ca fluxul principal să fie stabil, testat și demonstrabil fără surprize. Aceste integrări mici sunt primele pe lista noastră imediat după hackathon.” |

---

## 3. Ce am face cu încă o lună *(plan)*

Tot ce urmează reprezintă **planul de dezvoltare post-hackathon**, construit direct pe arhitectura existentă în repo:

### Săptămâna 1 — Producție, conturi și AI live
- Activarea completă a autentificării Supabase în build-ul principal, împreună cu fluxul de ștergere a contului și export/ștergere a datelor (GDPR).
- Testare end-to-end cu chei reale Gemini/Claude pe trafic variat, adăugare rate limiting pe `/chat`, alinierea personalității din `backend/services/mascot.py` cu personajul final (hamsterul Hermi) și conectarea endpoint-ului existent `POST /chat/goal-draft` în formularul „Gol nou” din Flutter.
- Mutarea backend-ului de pe planul free Render pe un plan fără cold start și monitorizare de erori.

### Săptămâna 2 — Experiență Android nativă și finisare de produs
- **Widget Android pe ecranul principal** (cu `home_widget`, deja planificat în `docs/roles/R5-status.md`): afișează starea lui Hermi și timpul recâștigat azi direct pe home screen, astfel încât utilizatorul nici să nu fie nevoit să deschidă aplicația.
- Ecran de detaliu cu calendar per gol (inclusiv pentru limitele de aplicații: „X din Y min azi · respectat de N zile”) și buton dedicat „Rezumat săptămânal” în Chat (backend-ul `services/weekly.py` suportă deja comanda).
- Optimizarea fiabilității notificărilor pe telefoane cu restricții agresive de baterie (ghid scurt în aplicație când notificările sunt blocate).

### Săptămâna 3 — Siguranță pentru minori și pilot cu utilizatori reali
- Introducerea fluxului de vârstă și consimțământ parental, plus un strat dedicat de moderare și reguli stricte de siguranță pe chat-ul cu AI.
- Pilot real de 2 săptămâni cu un grup mic de studenți și liceeni (începând cu colegi și voluntari), măsurând retenția după 7 zile, acuratețea agregării `queryEvents` pe mai mulți producători Android și percepția asupra frecvenței nudge-urilor.

### Săptămâna 4 — Distribuție Google Play și explorare iOS
- Semnare de producție, politici de confidențialitate și pregătirea pachetului pentru publicare pe Google Play (inclusiv justificarea permisiunii `PACKAGE_USAGE_STATS`, care elimină blocajul *Allow restricted settings*).
- Prototip tehnic pentru suport iOS prin `FamilyControls` / `DeviceActivity`, reutilizând interfața Flutter și același backend FastAPI.
