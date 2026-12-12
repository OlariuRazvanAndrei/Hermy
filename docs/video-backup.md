# Video de backup (75–90 s)

Ghid pentru înregistrarea clipului de rezervă folosit în secțiunea **Plan B** din [`docs/demo-script.md`](demo-script.md). Se înregistrează **fără voce** (prezentatorul vorbește live peste cadre) și urmează exact același flux ca demo-ul live.

## Pregătire înainte de filmare

1. **Pornește aplicația cu date curate:**
   - **Recomandat (cifre stabile offline):**
     ```bash
     cd app
     flutter run --dart-define=DEMO=true
     ```
     Apasă **`Shift+R`** înainte de fiecare dublă ca să revii la starea inițială (`Citit` nebifat `40%`, Hermi `happy`, `Timp investit în tine: 1h`).
   - **Pentru cadrul 1 (Onboarding cu Hermi):** în `DEMO=true` onboarding-ul e sărit automat. Ai două variante simple:
     - filmezi **toată dubla** pe backend-ul live cu date proaspete (`python scripts/seed_demo.py --reset`, datele aplicației șterse de pe telefon → pornește direct pe Onboarding, iar pe Screen time apeși `Nu acum` la Usage access ca să nu suprascrie seed-ul); **sau**
     - filmezi cadrul 1 separat din **Laborator** (`flutter run -t lib/main_playground.dart` → Onboarding) și cadrele 2–6 în `DEMO=true`, apoi le lipești.
2. Activează **Nu deranja (Do Not Disturb)** pe telefon ca să nu intre mesaje personale în cadru, **dar permite notificările pentru `hermes_app`** în excepțiile DND (altfel banner-ul de nudge de la cadrul 4 nu apare pe ecran!).
3. Setează luminozitatea la maxim, oprește auto-rotate și activează **Show taps / Afișare atingeri** (*Opțiuni dezvoltator → Input*) ca juriul să vadă clar apăsările și long press-urile.
4. Mișcă-te **lent și deliberat**: fă o pauză de 1–2 secunde pe fiecare ecran înainte să schimbi tab-ul.

---

## Lista de cadre (total ~80–85 s)

| # | Durată | Ecran | Acțiune concretă | Ce trebuie să se vadă clar |
|---|---|---|---|---|
| **1** | 0:00–0:15 (15 s) | **Onboarding cu Hermi** | Pagina 1: tap pe Hermi (sare), apoi `Mai departe`. Pagina 2: apasă `5h de scroll` → `o zi normală` → `goluri bifate`, apoi `Mai departe`. Pagina 3: pauză 2 s pe `20:00`, apasă `Hai să începem!`. | Cerul habitatului care își schimbă vremea odată cu starea lui Hermi (`excited` → `sad` cu lacrimă → `neutral` → `excited` cu steluțe → `happy`), ora mare `20:00` și comutatorul `Trimite-mi notificarea zilnică`. |
| **2** | 0:15–0:29 (14 s) | **Acasă** | Deschide tab-ul **Acasă**, pauză 3 s sus, apoi scroll scurt până la lista **Golurile tale azi** și înapoi sus. | Hermi `happy` (*„Bun început! Mai ai de bifat: Citit.”*), cardurile separate `Timp recâștigat: 2h` (*față de media de 5h*) și `Timp investit în tine: 1h` (*din golurile bifate azi*), `Screen time azi: 3h` (*serie: 6 zile la rând*), `Sală` bifat `62%`, `Citit` nebifat `40%`, `Max 60 min Instagram` bifat `42 min din 1h folosite`. |
| **3** | 0:29–0:39 (10 s) | **Goluri** | Apasă tab-ul **Goluri**. Pauză 2–3 s pe cele trei carduri. **Nu** bifa încă `Citit`. | `Sală` (`Activitate`, `1h pe sesiune · 16 sesiuni`) și `Citit` (`Activitate`, `20 min pe sesiune · 25 zile`) cu butonul manual **`Bifează azi`**; `Max 60 min Instagram` (`Limită de ecran`, *„Se verifică automat din screen time.”*). |
| **4** | 0:39–0:49 (10 s) | **Screen time (nudge pe limita Instagram)** | Apasă tab-ul **Screen time** → **long press** pe rândul **`Max 60 min Instagram`** (`42 din 60 min`) din secțiunea **Limite**. Pauză 3 s pe notificare. | Notificarea Android reală sus: **`Aproape de limită pe Instagram`** — *„Mai ai 18 min pe Instagram azi. Hai să le lăsăm pe mâine?”*. |
| **5** | 0:49–1:11 (22 s) | **Acasă → Chat (check-in cu Hermi) → Acasă** | Revino pe **Acasă** și fă **long press pe Hermi** (sare automat în **Chat** cu `Check-in acum`). Așteaptă punctele animate + întrebarea despre `Citit`, apoi apasă chip-ul **`Da`** (sau scrie `da` și trimite). După răspunsul lui Hermi, revino 4 s pe **Acasă**. | În **Chat**: habitatul lui Hermi sus, `Check-in acum`, chip-urile `Da` / `Nu`, răspunsul de final (*„Bravo! Gata pe astăzi. Acum lasă telefonul jos!”* sau răspunsul AI live). Pe **Acasă**: Hermi devenit **`excited`** (*„Tot ce ți-ai propus azi e bifat! Ai recâștigat 2h și ai investit 1h 20m în tine.”*), `Timp investit în tine: 1h 20m`, `Citit` bifat verde `44% · serie 6 zile`. |
| **6** | 1:11–1:25 (14 s) | **Screen time** | Apasă tab-ul **Screen time**, pauză 2 s pe carduri și **Limite**, apoi scroll lent la **Top aplicații azi** și **Ultimele 7 zile**. | `Total azi: 3h`, `Timp recâștigat: 2h`, `Max 60 min Instagram` (`42 din 60 min`), top 5 aplicații (`Instagram 42 min`, `TikTok 41 min`, `YouTube 41 min`, `WhatsApp 28 min`, `Chrome 28 min`), scăderea pe 7 zile de la `4h 30m` la `3h`. |

---

## Cum filmezi ecranul telefonului

### Varianta 1: `scrcpy` de pe laptop (recomandată — calitate curată, fișierul ajunge direct pe laptop)

1. Instalează `scrcpy` (o singură dată, Windows PowerShell):
   ```powershell
   winget install Genymobile.scrcpy
   ```
2. Verifică conexiunea telefonului (USB sau Wireless debugging — vezi [`app/README.md`](../app/README.md)):
   ```powershell
   & "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" devices
   ```
3. Pornește înregistrarea (fără audio, max 1080p, bitrate bun pentru text clar):
   ```powershell
   scrcpy --no-audio --max-size=1080 --video-bit-rate=8M --record=demo-backup.mp4
   ```
4. Execută cadrele 1–6 din tabel, apoi închide fereastra `scrcpy` (sau apasă `Ctrl+C` în terminal) ca să finalizeze corect fișierul `demo-backup.mp4`.
   - **Capcană:** nu forța închiderea terminalului în timp ce filmează — fișierul `.mp4` rămâne corupt dacă `scrcpy` nu scrie trailer-ul de final.

### Varianta 2: Înregistrarea de ecran nativă Samsung (fără laptop)

1. Trage bara de sus în jos (Quick Panel) și apasă pe **Înregistrare ecran** (*Screen recorder*).
   - Dacă nu apare butonul: apasă pe creion (**Editare**) și adaugă-l în Quick Panel.
2. În fereastra de opțiuni alege:
   - **Sunet:** `Fără sunet` (*No sound*)
   - **Afișare atingeri și puncte de atingere** (*Show taps and touches*): **Pornit**
   - Calitate (din *Setări → Funcții avansate → Capturi și înregistrare ecran*): `1080p (High)`.
3. Apasă **Începe înregistrarea** (*Start recording*). După numărătoarea 3-2-1, execută cadrele 1–6.
4. Oprește din bara flotantă (butonul **Stop**). Clipul se salvează în `Galerie → Înregistrări ecran` (`DCIM/Screen recordings`).
5. Decupează începutul/finalul direct din Galerie (dacă apare bara de control), apoi copiază fișierul pe laptop prin cablu USB, Quick Share sau:
   ```powershell
   & "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" pull "/sdcard/DCIM/Screen recordings/" .
   ```

---

## Verificare finală înainte de pitch

- Deschide `demo-backup.mp4` local (VLC / Media Player) și verifică:
  - durează **75–90 s**;
  - textele (`Hermi`, `2h`, `5h`, `1h → 1h 20m`, `3h`, `40% → 44%`, `42 din 60 min`, notificarea `Aproape de limită pe Instagram`, `happy → excited`) sunt lizibile;
  - nu apare nicio notificare personală (doar nudge-ul de la `hermes_app`);
  - fișierul e salvat local lângă slide-uri (nu doar pe Google Drive).
