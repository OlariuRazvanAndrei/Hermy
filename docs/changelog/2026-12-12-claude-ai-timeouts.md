## 2026-12-12 – `/chat`: mai puține timeout-uri la Gemini (R3, raportat de R5)
- `backend/services/ai.py`: Gemini 3+ primește `thinkingConfig.thinkingLevel: "low"` (implicit `medium`); un apel care expiră (25 s) se reîncearcă o dată; tot răspunsul (toate rundele de tool calling) are max 50 s, ca aplicația (60 s) să primească mereu un răspuns.
- Teste noi în `backend/tests/test_ai.py`: retry, buget total, `thinkingConfig` doar pe Gemini 3+.
- **De știut:** cauza era `AiError: network error: The read operation timed out` în Render → Logs (mascota răspundea cu textul fix). Verificare după deploy: `python scripts/smoke_test.py --base-url https://hermes-api-ijen.onrender.com --check-ai`.
