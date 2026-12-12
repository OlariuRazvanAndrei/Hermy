## 2026-12-12 – Verificare înainte de demo: reset + cifre + AI (R3)
- `scripts/smoke_test.py`: `--demo` compară `GET /stats` cu cifrele din `docs/demo-script.md` și listează diferențele; `--check-ai` trimite un mesaj în chat și pică dacă mascota răspunde cu textul fix (AI picat), care altfel trece neobservat (200 OK).
- `scripts/README.md`: SQL de reset complet pentru `hermes-demo` (goluri, screen time, chat). `seed_demo.py --reset` șterge doar golurile: zilele vechi de screen time mută baseline-ul (5h 2m după o zi), iar chat-ul vechi rămâne memoria AI-ului.
- `docs/demo-script.md`: pașii live folosesc `--check-ai` → SQL reset → seed → `--demo`.
- **De știut:** SQL-ul șterge datele lui `hermes-demo` din Supabase: anunțați echipa înainte. `--check-ai` scrie în istoricul chat-ului, deci rulați-l înainte de reset.
