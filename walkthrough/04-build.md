# Walkthrough 04: Call an agent from your own code

**1. Set the response format.** In **Parameters**, set **Text format** to
**JSON Schema** and paste `purchase_request.schema.json` into the definition.

![Add response format dialog with the purchase request schema](images/04-response-format.png)

**2. Check the YAML and copy the endpoint.** The **YAML** tab shows the whole
agent definition. **Continue in code** shows the project endpoint.

![Agent YAML view and Continue in code button](images/04-yaml.png)

**3. Run the script.**

```bash
export FOUNDRY_PROJECT_ENDPOINT="https://<your-resource>.services.ai.azure.com/api/projects/<project>"
uv run python workshop/exercises/call_agent.py
```

```text
Calling agent 'pr-drafter' ...

Agent pr-drafter v2 replied:
{"requestId":"7f3c9a2e-6b14-4d87-a5c1-9e2f4b8d6a30","siteCode":"STHLM-01",
 "requestedBy":"anna.berg@example.com","costCenter":"CC-4100",
 "items":[{"sku":"STL-12MM","quantity":10,"neededBy":"2026-12-10"}]}

Payload valid! It orders 10 pcs (the shortfall should be 10).
```

**Why a separate agent?** The schema forces *every* reply into the purchase
request shape. That is perfect for code, but your chatty `monday-teammate` could
no longer ask questions or explain. One job per agent keeps both useful.

**If it fails**

| Message | Fix |
|---|---|
| `Could not get an Azure token` | Run `az login --tenant <your-tenant-id>`. |
| `HTTP 404` ... agent not found | Check the agent name, or `export FOUNDRY_AGENT_NAME=<name>`. |
| `Not valid JSON yet` | Text format is still **Text**. Set **JSON Schema** and **Save**. |
| `quantity must be a positive integer` | The instructions lost the shortfall rule. Compare with `pr-drafter.instructions.txt`. |

[Challenge](../challenges/04-build.md) | [Next](../challenges/05-evaluate.md)
