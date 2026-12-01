# 03: Connect a live API as a tool

**Time:** 40 minutes

**What you learn:** how an agent calls a real REST API through an **OpenAPI
tool**, and how to use **traces** to see exactly what the agent sent and
received.

> An **OpenAPI tool** lets the agent read an API description (the OpenAPI spec)
> and decide which operation to call with which parameters. The agent does not
> guess the API. It reads the contract.

## In your Devcontainer (VS Code)

1. Find your API address:
   ```bash
   azd env get-values | grep MATERIALS_API_URL
   ```
   (Or ask your coach.)
2. Check that it is alive and download its spec:
   ```bash
   curl -s $MATERIALS_API_URL/health
   curl -s $MATERIALS_API_URL/openapi.json -o openapi.json
   ```
   Open `openapi.json`. You will paste it into Foundry in a moment.

## In Microsoft Foundry

1. Open your `monday-teammate` agent. In **Tools**, select **Add** then
   **Add tools**.
2. Open the **Custom** tab, select **OpenAPI tool**, then **Create**.
3. Fill in the form:
   - **Name:** `materials_api`
   - **Description:** *Check live site stock and raise purchase requests for missing materials.*
   - **Authentication method:** Anonymous (this workshop API has no secrets)
   - **OpenAPI 3.0+ schema:** paste the contents of `openapi.json`
4. Next to **Connection**, select **Create a new connection**. Name it
   `materials-api`, set **Target URL** to your `MATERIALS_API_URL`, and select
   **Create connection**. Then select **Create tool**.
5. Select **Save**, then **New chat** (+ icon), and ask:
   > Anna Berg (anna.berg@example.com) at STHLM-01 needs 35 pcs of STL-12MM by
   > 2026-12-10, cost center CC-4100. Check live stock with your tool, then raise
   > a purchase request for only the shortfall and tell me the PR number and status.
6. Under the answer, select **Traces**. Open the
   `materials_api___createPurchaseRequest` step and read the **Input**: the
   headers and body the agent actually sent.

**Check:**
- Stock: on hand 40, reserved 15, available 25, so the shortfall is **10**.
- The trace shows `X-Idempotency-Key` equal to `requestId`.
- The answer reports a real PR number (for example `PR-2026-0101`) and status
  `APPROVED` (10 pcs x 450 SEK = 4,500 SEK, under the 25,000 SEK limit).

**Try:** ask the same question again in the same chat. Does the agent reuse the
same request ID? The API answers a repeated `X-Idempotency-Key` with `409
Conflict`. Check the trace to see how the agent handled it.

**Done when:** you can show a trace where your agent called your live API.

[Walkthrough](../walkthrough/03-tools.md) | [Next challenge](04-build.md)
