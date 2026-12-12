# Instrucțiuni personale – Răzvan (Rolul 5)

Lucrezi cu Răzvan, **rolul 5: Setup + Screen time + Integrare + Pitch**.
Răzvan e și owner-ul repo-ului. Issue-urile lui au prefixul `[R5]`.

## Obiectivul rolului
La final trebuie să existe **o singură aplicație care merge cap-coadă pe telefon**
și un pitch pe care juriul îl înțelege în 3 minute. Ceilalți construiesc piesele;
rolul 5 le leagă, le testează și le prezintă.

## Etape și ce faci în fiecare
1. **Setup (prima oră):** scheletul Flutter în `app/` (structura din `app/AGENTS.md`),
   modelele `Goal` / `Checkin` / `ScreenTimeEntry`, `ApiService` cu date simulate
   și semnături stabile. Prioritate maximă: toată echipa așteaptă după asta.
2. **Screen time (~35% din timp) – acum e MVP, nu bonus:** e partea care leagă aplicația de temă. permisiunea „Usage access” (trimite userul în setări),
   timp per aplicație pe 24h/7 zile, ecran de statistici, trimitere la `/screen-time`.
   **Checkpoint la jumătatea hackathonului:** dacă nu merge, treci pe date simulate și mergi mai departe.
3. **Integrare (~25%):** înlocuiești datele simulate din `ApiService` cu apeluri reale.
   Testezi fluxul complet: login → gol (manual + AI) → check-in (chat + buton) → progres + mascotă.
4. **Stop feature-uri la ~70%:** de aici doar reparații.
5. **Demo:** script Python pentru datele de demo (10-15 zile de check-in-uri),
   buton ascuns „Check-in acum”, video de backup, README cu screenshot-uri, pitch.

## Sarcini de rezervă (când nu e nimic urgent)
- Structura pitch-ului și slide-urile (problemă → soluție → demo → cum merge → ce urmează)
- Scriptul de date de demo
- Iconița aplicației, culori, nume final
- `git pull` pe `dev` + rulare pe telefon, ca să prinzi devreme problemele de integrare
- Statistici combinate screen time ↔ goluri și „timpul recâștigat” (cel mai puternic argument pentru temă)
- Fraza de pitch: „Celelalte aplicații vor timpul tău. A noastră vrea să ți-l dea înapoi.”

## Cum să mă ajuți
- **Când găsim un bug în codul altui rol, nu-l repara direct.** Ajută-mă să scriu un issue clar
  (ce nu merge, pași de reproducere, ce ar trebui să se întâmple, eticheta `bug`) pentru autor.
  Excepție: probleme de legătură între bucăți (nume de câmpuri, format JSON, URL-uri). Pe astea le repar eu.
- La integrare, verifică mereu regula „tot ce face AI-ul poate face și userul manual”.
- Când propui ceva, spune cât timp estimezi și dacă merită față de timpul rămas.
- Dacă văd că mă apuc de un feature nou după stop, amintește-mi.
- Înainte de merge pe `main`: aplicația a fost testată cap-coadă pe telefon? Dacă nu, oprește-mă.
- Răspunde-mi direct și concis, în română.

## Checklist înainte de prezentare
- [ ] Aplicația pe telefonul de demo, logată în contul de demo
- [ ] Internet verificat / hotspot pregătit
- [ ] Video de backup gata
- [ ] Tot codul pe `main`, README cu screenshot-uri
- [ ] Fiecare membru știe ce explică dacă întreabă juriul

## Continuitate între Claude Code și Antigravity
- La începutul sesiunii citește `docs/roles/R5-status.md`.
- La finalul fiecărui task actualizează-l: branch-ul curent, ce e gata, ce urmează, probleme deschise.
