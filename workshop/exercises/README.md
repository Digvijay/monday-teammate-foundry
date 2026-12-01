# Your exercise files

| File | Used in | Purpose |
|---|---|---|
| [teammate.starter.txt](teammate.starter.txt) | Challenges 01 and 02 | Starting instructions for `monday-teammate`. |
| [pr-drafter.instructions.txt](pr-drafter.instructions.txt) | Challenge 04 | Instructions for the `pr-drafter` agent. |
| [purchase_request.schema.json](purchase_request.schema.json) | Challenge 04 | JSON schema to paste into **Parameters > Text format > JSON Schema**. |
| [call_agent.py](call_agent.py) | Challenge 04 | Calls your saved agent from Python and validates the JSON. |
| [eval_cases.py](eval_cases.py) | Challenge 05 | Exact rule checks you can extend with your own tests. |

The team files your agent learns from live in [workshop/pack](../pack).

Run the Python files from the repository root inside the devcontainer:

```bash
uv run python workshop/exercises/call_agent.py
uv run python workshop/exercises/eval_cases.py
```
