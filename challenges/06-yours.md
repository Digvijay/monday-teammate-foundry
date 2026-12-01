# 06: Make it yours

**Time:** 60 minutes, including a 3-minute demo

**What you learn:** how to apply everything from today to a task you actually
do, and how to keep your work after the workshop lab is deleted.

## In Microsoft Foundry

1. Pick one task you do every week. Ideas:
   - review an API spec against your team's standards
   - turn a vague ticket into a list of API calls and open questions
   - draft a runbook check or release note from a change description
2. Create a new agent for it (**Agents > New agent > Build an agent**). Reuse
   what you learned:
   - **Instructions** with clear rules (Challenge 01)
   - **Upload files** with sanitized sample documents (Challenge 02)
   - a **tool** if it needs live data (Challenge 03)
   - **structured output** if code will read the answer (Challenge 04)
3. Test it on two realistic examples. Use **made-up or sanitized data only**:
   no customer data, real names, or secrets.

## In your Devcontainer (VS Code)

The lab is deleted after the event, so save your work in the repository:

1. Open the agent's **YAML** tab in Foundry, copy it, and save it as
   `workshop/exercises/my-agent.yaml`.
2. Save your test questions and expected answers in
   `workshop/exercises/my-agent-tests.md`.
3. Optional: point `call_agent.py` at your new agent with
   `export FOUNDRY_AGENT_NAME=<your agent>`.

## Demo (3 minutes)

Show another pair or the room:
1. The task and why it matters to you.
2. One real answer from your agent.
3. What you would still check yourself before trusting it.

**Done when:** your agent definition and tests are saved in the repository and
you have shown your demo.

[Walkthrough](../walkthrough/06-yours.md) | [Back to start](../README.md)
