# Video de backup (60–90 s)

Ghid pentru înregistrarea clipului de rezervă folosit dacă pică oglindirea sau telefonul la pitch (`docs/demo-script.md`, secțiunea Plan B). Se înregistrează **fără voce** (prezentatorul vorbește live peste el).

## Pregătire înainte de filmare

1. Pornește aplicația în mod demo pe telefon:
   ```bash
   cd app
   flutter run --dart-define=DEMO=true
   ```
   Apasă **`Shift+R`** înainte de fiecare dublă, ca să pornești din starea curată (`Citit` nebifat `40%`, mascota `happy`).
2. Activează **Nu deranjați (Do Not Disturb)** pe telefon ca să nu apară notificări în cadru.
3. Activează **Show taps / Afișare atingeri** (Opțiuni dezvoltator → Input) ca juriul să vadă clar apăsările și long press-ul.
4. Mișcă-te **lent și deliberat**: fă o pauză de 1–2 secunde pe fiecare ecran înainte să apeși următorul tab.

---

## Lista de cadre (total ~75–85 s)

| # | Durată | Ecran | Acțiune concretă | Ce trebuie să se vadă clar |
|---|---|---|---|---|
| **1** | 0:00–0:15 (15 s) | **Acasă** | Stai pe ecranul inițial, apoi faci un mic scroll până jos și înapoi sus. | Eticheta `Date demo`, mascota `happy`, `Timp recâștigat: 2h` (*față de media de 5h*), `Timp investit în tine: 1h`, `Screen time azi: 3h`, golurile (`Sală` bifat `62%`, `Citit` nebifat `40%`, `Max 60 min Instagram` bifat `42 min din 1h`). |
| **2** | 0:15–0:32 (17 s) | **Screen time** | Apeși tab-ul **Screen time**. Pauză 3 s pe carduri și **Limite**, apoi scroll lent la **Top aplicații azi** și **Ultimele 7 zile**. | `Total azi: 3h`, `Timp recâștigat: 2h`, `Max 60 min Instagram` (`42 din 60 min`), top 5 aplicații, scăderea zilnică de la `4h 30m` la `3h`. |
| **3** | 0:32–0:44 (12 s) | **Goluri** | Apeși tab-ul **Goluri**. Pauză 2–3 s pe fiecare card. Nu bifezi încă `Citit`. | Butonul manual `Bifează azi` pe `Sală` și `Citit`, iar pe `Max 60 min Instagram` textul *„Se verifică automat din screen time.”* |
| **4** | 0:44–0:52 (8 s) | **Acasă → Chat** | Revii pe **Acasă** și faci **long press** pe mascotă (1–2 s). | Tranziția automată pe tab-ul **Chat**, mesajul trimis `Check-in acum` și răspunsul mascotei: *„Hai la check-in! Ai făcut «Citit» azi (20 min)? Răspunde da sau nu.”* |
| **5** | 0:52–1:05 (13 s) | **Chat** | Tastezi **`da`** și apeși trimitere. Pauză 3 s pe răspuns. | Răspunsul mascotei: *„Bravo! Gata pe astăzi. Acum lasă telefonul jos!”* |
| **6** | 1:05–1:20 (15 s) | **Acasă** | Revii pe tab-ul **Acasă**. Pauză 4–5 s pe mascotă și pe lista de goluri. | Mascota devenită **`excited`** (*„Tot ce ți-ai propus azi e bifat! Ai recâștigat 2h și ai investit 1h 20m în tine.”*), `Timp investit în tine` = `1h 20m`, `Citit` bifat verde cu **`44%`** (serie `6 zile`). |

---

## Cum filmezi ecranul telefonului

### Varianta 1: `scrcpy` de pe laptop (recomandată — calitate curată, fișierul ajunge direct pe laptop)

1. Instalează `scrcpy` (o singură dată, Windows PowerShell):
   ```powershell
   winget install Genymobile.scrcpy
   ```
2. Verifică conexiunea telefonului (USB sau Wireless debugging — vezi `app/README.md`):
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
3. Apasă **Începe înregistrarea** (*Start recording*). După numărătoarea 3-2-1, intră imediat în aplicația Hermes (sau pornește deja din ea) și execută cadrele 1–6.
4. Oprește din bara flotantă (butonul **Stop**). Clipul se salvează în `Galerie → Înregistrări ecran` (`DCIM/Screen recordings`).
5. Decupează începutul/finalul direct din Galerie (dacă apare bara de control), apoi copiază fișierul pe laptop prin cablu USB, Quick Share sau:
   ```powershell
   & "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" pull "/sdcard/DCIM/Screen recordings/" .
   ```

---

## Verificare finală înainte de pitch

- Deschide `demo-backup.mp4` local (VLC / Media Player) și verifică:
  - durează **60–90 s**;
  - textele (`2h`, `5h`, `3h`, `40% → 44%`, `42 din 60 min`, `happy → excited`) sunt lizibile;
  - nu apare nicio notificare personală;
  - fișierul e salvat local lângă slide-uri (nu doar pe Google Drive).
