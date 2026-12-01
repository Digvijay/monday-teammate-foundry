# 02: Create an agent and give it your team's knowledge

**Time:** 35 minutes

**What you learn:** the difference between a *model* and an *agent*, how to
ground an agent in your own files with **file search**, and how agent
**versions** work.

> A **model** answers questions. An **agent** is a model plus saved
> instructions, tools, and knowledge, with a name and version history you can
> call from code.

## In your Devcontainer (VS Code)

1. Skim the four files in [workshop/pack](../workshop/pack). They describe your
   team's API, standards, and business rules:
   - `apis.md`: the two API endpoints and their fields
   - `standards.md`: headers, idempotency, retries
   - `rules.md`: shortfall calculation and the 25,000 SEK approval limit
   - `examples.json`: a valid and a broken payload

## In Microsoft Foundry

1. In the playground from Challenge 01, select **Save as agent** on the model
   you preferred. Name it `monday-teammate` (replace the random name) and
   select **Create and open playground**.
2. Paste your instructions from `teammate.starter.txt` into **Instructions**.
3. In **Tools**, remove **Web search** if it is still there.
4. Select **Upload files**. Name the index `team-pack`, add a short description,
   browse to `workshop/pack` and select all four files. Wait until each shows
   **Success**, then select **Attach**.
5. Select **Save** (top right). The version number goes up. Every save is a new
   version you can go back to.
6. Ask:
   > Site manager Anna Berg at STHLM-01 needs 35 pcs of STL-12MM by 2026-12-10.
   > What API calls should we make, and what is still missing?

**Check the answer.** A grounded answer:
- names `GET /v1/stock/{sku}` and `POST /v1/purchase-requests`
- mentions `X-Correlation-Id` and `X-Idempotency-Key`
- asks for the missing **cost center** and Anna's email instead of inventing them
- cites file names such as `rules.md` or `standards.md`

**Done when:** your agent answers from your team files, not generic REST advice.

[Walkthrough](../walkthrough/02-knowledge.md) | [Next challenge](03-tools.md)
