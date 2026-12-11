# Cum lucrăm

## Branch-uri
- `main`: versiunea stabilă, cea pentru demo. Nu dai push direct.
- `dev`: aici integrăm.
- `feature/<ce-faci>`, de ex. `feature/login`: câte unul pe task, pornit din `dev`.

## Flux
1. `git checkout dev && git pull`
2. `git checkout -b feature/ceva`
3. Commit-uri mici și dese.
4. `git push -u origin feature/ceva`, apoi deschizi PR spre `dev`.
5. Un coleg se uită peste PR și dă merge.
6. Înainte de demo: PR din `dev` în `main`.

## Mesaje de commit
`tip: ce ai făcut`, unde tipul e `feat`, `fix`, `docs`, `style`, `refactor` sau `chore`.
Exemplu: `feat: adaugă pagina de login`

## Reguli
- Fără parole sau chei API în cod. Le pui în `.env`, care nu se urcă pe GitHub, și treci numele variabilei în `.env.example`.
- Dacă te blochezi peste 20 de minute, spune pe chat.
