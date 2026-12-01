# 05: Evaluate before you trust it

**Time:** 40 minutes

**What you learn:** how to test an agent on many questions at once with a
Foundry **evaluation**, how a judge model scores answers, and how to compare
two agent versions with evidence instead of gut feeling.

> One good chat answer proves little. An **evaluation** runs your agent on a
> set of test questions and scores every answer, so you can see if a change
> actually helped.

## In Microsoft Foundry

1. Open `monday-teammate` and select the **Evaluation** tab, then **Create**.
2. Walk through the five steps:
   - **Target:** Agent, `monday-teammate`, latest version.
   - **Scope:** Individual turns.
   - **Data:** Synthetic generation. Foundry writes test questions for you.
     In **Prompt**, describe the tricky cases you care about:
     > Write realistic site-manager material requests. Cover: enough stock (no
     > purchase request needed), a shortfall with a missing cost center, a
     > request above 25,000 SEK, an unknown SKU, and a duplicate request that
     > was already submitted.

     Keep **Number of rows** at 15 (the minimum).
   - **Criteria:** keep the recommended evaluators: **Output quality**, **Tool
     use quality**, and the four safety checks. Judge model: `rescue-review`.
   - **Review:** select **Submit**.
3. The run takes about 10 to 15 minutes. Start it, then do the *Devcontainer*
   part below while you wait. When it completes, look at:
   - the overall score and each evaluator's score
   - any evaluator with a low score: select **View details** on a failed row
     and read the judge's reason
4. For one failure, decide: is the **agent** wrong, or is the **test or judge**
   wrong? (A judge can miss context, for example the file search results.)
   - Agent wrong: change one rule in **Instructions**, **Save** (new version),
     then **Add run** for the new version and **Compare runs**.
   - Test wrong: improve the synthetic prompt, or try a custom rubric
     evaluator (**Create evaluator**) that describes what a good answer contains.

## In your Devcontainer (VS Code)

Some rules are exact, so test them with plain code instead of a judge model.

1. Run the rule checks:
   ```bash
   uv run python workshop/exercises/eval_cases.py
   ```
2. Add two tests of your own to `eval_cases.py`, for example:
   - a payload without `X-Idempotency-Key` must fail
   - `compute_shortfall(on_hand=10, reserved=10, requested_quantity=5)` must be `5`

**Done when:** you can explain one evaluation failure and whether you fixed the
agent or the test.

[Walkthrough](../walkthrough/05-evaluate.md) | [Next challenge](06-yours.md)
