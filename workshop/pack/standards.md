# Team Integration Standards

1. **Identity first:** Use Microsoft Entra ID / Managed Identity for service calls. Never embed API keys, passwords, or static tokens in code or sample payloads.
2. **Idempotency on writes:** Every `POST /v1/purchase-requests` call must send a UUID in both `X-Idempotency-Key` and `requestId`. Treat `409 Conflict` as "already submitted", not a reason to generate a new ID automatically.
3. **Traceability:** Send `X-Correlation-Id` (UUID) on every request and log it with any error.
4. **Transient failures:** Retry `503 Service Unavailable` with exponential backoff (max 3 attempts). Never retry `422 Unprocessable Entity`.
5. **No silent guessing:** If required fields (`siteCode`, `costCenter`, `neededBy`, `sku`, `quantity`) are missing or ambiguous, stop and list the exact questions for the requester.
