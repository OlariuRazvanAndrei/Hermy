# Planul pentru hackathon

## MVP: ce trebuie să meargă la demo
1. Login
2. Adaugi un gol (text liber → AI-ul îl transformă în gol structurat)
3. Tab per gol cu progres (bară, serie de zile)
4. Check-in zilnic: notificare → chat cu mascota → progres salvat
5. Mascota își schimbă starea după progres
6. Screen time pe Android (dacă nu merge la jumătatea hackathonului → date simulate)

## Principiu: tot ce face AI-ul poate face și utilizatorul
- Golurile se pot adăuga, edita și șterge manual, nu doar prin chat.
- Check-in-ul se poate face și cu un buton în tab-ul golului, nu doar prin conversația cu mascota.
- AI-ul folosește aceleași endpoint-uri ca aplicația (`/goals`, `/checkin`), prin tool calling. Nu scrie direct în baza de date.

Opțional, dacă rămâne timp: mascota evoluează (crește, primește accesorii), AI-ul folosește datele de screen time.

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
