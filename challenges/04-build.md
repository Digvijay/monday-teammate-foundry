# 04: Call an agent from your own code

**Time:** 40 minutes

**What you learn:** how to make an agent return **structured output** (JSON
that follows a schema), and how to call a saved agent from Python with Entra ID
sign-in instead of keys.

> A chat answer is great for people. Code needs predictable JSON. **Structured
> outputs** force the agent's reply to match a JSON schema you provide.

You will build a second, small agent called `pr-drafter` that only drafts
purchase request payloads. One job per agent keeps each one easy to test.

## In Microsoft Foundry

1. Go to **Agents**, select **New agent**, then **Build an agent**. Name it
   `pr-drafter` and select **Create agent and open playground**.
2. Set **Model** to `rescue-review`. Remove **Web search** from **Tools**.
3. Paste the contents of
   [pr-drafter.instructions.txt](../workshop/exercises/pr-drafter.instructions.txt)
   into **Instructions**.
4. Select the **Parameters** icon (sliders, next to the model name). Set
   **Text format** to **JSON Schema**. In the **Add response format** box,
   replace the sample with the contents of
   [purchase_request.schema.json](../workshop/exercises/purchase_request.schema.json)
   and select **Save**.
5. Select **Save** for the agent. Open the **YAML** tab to see the full agent
   definition, including your schema under `text.format`.
6. Select **Continue in code** and copy the **project endpoint**.

## In your Devcontainer (VS Code)

1. Set the endpoint you copied and run the script:
   ```bash
   export FOUNDRY_PROJECT_ENDPOINT="<paste here>"
   uv run python workshop/exercises/call_agent.py
   ```
2. Read [call_agent.py](../workshop/exercises/call_agent.py). It:
   - gets a token from `az` (no API keys)
   - calls your saved agent by **name**, so the latest saved version runs
   - parses the JSON and checks it with `validate_purchase_request`

**Expected output:**

```text
Agent pr-drafter v2 replied:
{"requestId":"7f3c...","siteCode":"STHLM-01","requestedBy":"anna.berg@example.com",
 "costCenter":"CC-4100","items":[{"sku":"STL-12MM","quantity":10,"neededBy":"2026-12-10"}]}

Payload valid! It orders 10 pcs (the shortfall should be 10).
```

**Try:** in Foundry, change **Text format** back to **Text**, save, and run the
script again. What breaks, and why does structured output matter for code?
Switch it back afterwards.

**Done when:** `call_agent.py` prints **Payload valid!**

[Walkthrough](../walkthrough/04-build.md) | [Next challenge](05-evaluate.md)
