## 2026-12-12 – Fragmente de changelog per PR (branch docs/changelog-fragments)
- Creat `docs/changelog/README.md` cu regula de naming (`docs/changelog/AAAA-LL-ZZ-<nume-branch>.md`, `/` înlocuit cu `-`) și formatul intrărilor, ca PR-urile făcute în paralel să nu mai intre în conflict pe `docs/CHANGELOG.md`.
- Adăugată nota de tranziție în `docs/CHANGELOG.md` fără a muta sau modifica intrările existente.
- Actualizată regula de documentație obligatorie din `AGENTS.md` să trimită la `docs/changelog/AAAA-LL-ZZ-<branch>.md` în loc de editarea directă a `docs/CHANGELOG.md`.
- **De știut:** de acum înainte, fiecare PR adaugă un fișier nou în `docs/changelog/` și nu mai modifică `docs/CHANGELOG.md` direct.
