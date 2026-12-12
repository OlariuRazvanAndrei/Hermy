# Planul pentru hackathon

## Ideea (după alinierea cu tema)
Tema: Digital Wellbeing, „să nu îți irosești viața într-un ecran”.
**„Celelalte aplicații vor timpul tău. A noastră vrea să ți-l dea înapoi.”**
Aplicația schimbă timpul de pe ecran pe viața reală: mascota reacționează la screen time,
golurile sunt alternative la ecran, metrica principală e **timpul recâștigat**.

## MVP: ce trebuie să meargă la demo
1. Login
2. **Screen time pe Android** (azi + ultimele 7 zile, top aplicații). Dacă nu merge la jumătatea hackathonului → date simulate
3. **Ecran principal:** screen time-ul de azi + timpul recâștigat + mascota
4. Goluri din viața reală, ca alternative la ecran (text liber cu AI sau formular manual), tab per gol cu progres
5. Check-in zilnic scurt (sub un minut): notificare → chat cu mascota (sau buton manual) → progres salvat
6. Mascota reacționează la screen time și la progres (obosită/tristă după mult ecran, fericită când ții golurile)

**Două tipuri de goluri:**
- `activity` (ex: „sală 2 ore zilnic”, „citit 20 de minute”): bifat la check-in
- `screen_limit` (ex: „max 1h Instagram pe zi”): verificat **automat** din screen time, doar limite în minute pe zi („fără TikTok după 22” e scos din MVP)

**Două metrici, care nu se adună:**
- **Timp recâștigat** = baseline screen time (media primelor zile) − screen time-ul de azi, minim 0. Măsurat de telefon.
- **Timp investit în tine** = suma minutelor din golurile `activity` bifate. Declarat de user.

Mascota le leagă în text: „Săptămâna asta ai luat înapoi 6 ore de la telefon și ai investit 8 ore în tine.”

**Modelul de date** (sursa de adevăr: `AGENTS.md`):
- `goals`: id, user_id, title, type (activity | screen_limit), minutes, app, target, unit, start_date, end_date
- `checkins`: id, goal_id, date, done, note, ai_reply
- `screen_time`: user_id, date, app, app_label (poate fi null), minutes

Opțional: nudge-uri când treci de o limită pe aplicațiile alese (cer verificări în fundal pe Android, riscant).

## Principiu: tot ce face AI-ul poate face și utilizatorul
- Golurile se pot adăuga, edita și șterge manual, nu doar prin chat.
- Check-in-ul se poate face și cu un buton în tab-ul golului, nu doar prin conversația cu mascota.
- AI-ul folosește aceleași endpoint-uri ca aplicația (`/goals`, `/checkin`), prin tool calling. Nu scrie direct în baza de date.

Opțional, dacă rămâne timp: mascota evoluează (crește, primește accesorii), nudge-uri la limită.

## Roluri

### 1. Frontend: Goluri
- Ecran listă goluri + ecran „adaugă gol”
- Tab per gol: bară de progres, serie de zile, calendar
- Formular manual pentru gol (fără AI), editare și ștergere
- Check-in manual din tab-ul golului (fără chat)
- Afișează datele de la `/stats` (logica e în backend)

### 2. Frontend: Chat + Mascotă + Notificări
- Ecran de chat cu mascota (check-in zilnic)
- Mascota pe ecran cu 4-5 stări (imagini generate cu AI sau animații LottieFiles/Rive)
- Notificare zilnică „de la mascotă” (`flutter_local_notifications`)
- Login + onboarding (mascota se prezintă)

### 3. Backend (Python)
- Supabase: tabelele + login
- FastAPI: `/goals` (cu editare și ștergere), `/checkin`, `/stats`, `/screen-time`
- Deploy pe Render/Railway
- Backup pentru AI

### 4. AI + Personalitatea mascotei
- System prompt cu personalitatea mascotei (nume, ton, expresii)
- Text liber → JSON cu gol structurat
- Prompt pentru check-in, cu memorie
- Endpoint `/chat` + alegerea stării mascotei la fiecare răspuns
- AI-ul apelează aceleași endpoint-uri ca aplicația (tool calling)
- Rezumat săptămânal

### 5. Setup + Screen time + Integrare
- Prima oră: scheletul Flutter pe `dev`
- Screen time pe Android: „Usage access”, timp per aplicație, ecran cu statistici
- A doua jumătate: integrare, teste pe telefon, date de demo, buton „Check-in acum”
- Pitch + slide-uri + video de backup

## Etape
| Etapă | Timp | Ce facem |
|-------|------|----------|
| 1. Setup | prima oră | schelete pe `dev`, Supabase, chei în DM, fiecare își ia issue-ul |
| 2. Construim în paralel | ~35% | frontend pe date simulate, AI-ul testează prompt-urile separat |
| 3. Integrare | ~25% | aplicația pe backend-ul real, primul flux complet |
| 4. Extra | ~10% | design, statistici, AI + screen time |
| 5. **STOP feature-uri noi** | la ~70% | doar bug-uri și finisare |
| 6. Demo | ultimele ore | date de demo, pitch, video de backup, README cu screenshots |

## Înainte de hackathon
- Flutter instalat, `flutter doctor` fără erori, aplicația de exemplu pornită pe telefon
- Invitația pe GitHub acceptată, repo-ul clonat
- Idei de animăluț + nume pentru mascotă
