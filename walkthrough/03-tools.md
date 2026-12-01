# Walkthrough 03: Connect a live API as a tool

**1. Create the OpenAPI tool.** Paste `openapi.json` into the schema box, then
select **Create a new connection**.

![Create an OpenAPI tool form](images/03-openapi-tool.png)

**2. Create the connection.** The **Target URL** is your `MATERIALS_API_URL`.

![Create OpenAPI connection dialog](images/03-connection.png)

**3. Ask the agent to check stock and raise a purchase request.** The
`materials_api` tool now appears under **Tools**, and the answer contains a real
PR number returned by your API.

![Agent answer with live stock and a real PR number](images/03-tool-answer.png)

**4. Open the trace.** Select **Traces** under the answer, then the
`createPurchaseRequest` step. This is exactly what the agent sent to your API.

![Trace showing the request headers and body](images/03-trace.png)

**What good looks like**
- The trace shows three tool steps: `team-pack` (file search), `getStock`, and
  `createPurchaseRequest`.
- `X-Idempotency-Key` equals `requestId`.
- Quantity is **10**, status is **APPROVED**, estimated total **4,500 SEK**.

**Common mistakes**
- Using the Foundry URL instead of `MATERIALS_API_URL` as the Target URL.
- Forgetting to **Save** after adding the tool. The chat then says *Please save
  your agent before interacting*.

[Challenge](../challenges/03-tools.md) | [Next](../challenges/04-build.md)
