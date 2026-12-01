# Walkthrough 05: Evaluate before you trust it

**1. Start from the agent's Evaluation tab.** Select **Create**.

![Agent Evaluation tab with the Create button](images/05-evaluation-tab.png)

**2. Data: let Foundry write test questions.** Choose **Synthetic generation**
and describe your tricky cases in **Prompt**. 15 rows is the minimum.

![Data step with synthetic generation and a prompt describing tricky cases](images/05-eval-data.png)

**3. Criteria: keep the recommended evaluators.** The **judge model**
(`rescue-review`) reads every question and answer and scores them.

![Criteria step with the judge model and recommended evaluators](images/05-eval-criteria.png)

**4. Read the results.** In our test run the agent scored **83% overall** but
**0% on Output quality**. The run took about 12 minutes, so start it and work
on `eval_cases.py` while you wait.

![Evaluation run results with overall score and Output quality](images/05-eval-results.png)

**5. Open a row and read why.** Select **View details** on a failed row.

![Judge reasoning for Groundedness and Task completion](images/05-eval-reasoning.png)

**What this teaches you**

In our run the judge failed two things:

| Evaluator | Judge said | Is the agent really wrong? |
|---|---|---|
| **Groundedness** | Mentions `rules.md` and API fields that do not appear in the conversation. | **No.** They came from file search, which the judge did not see. The judge lacked context. |
| **Task completion** | Asked for more information instead of finishing the task. | **No, by design.** The synthetic questions miss the site code and cost center, and our instructions say to ask instead of guessing. |

A low score is a question, not a verdict. For each failure decide:
1. **Is the agent wrong?** Fix the instructions, save a new version, **Add run**,
   then **Compare runs**.
2. **Is the test or judge wrong?** Change the synthetic prompt, or choose
   evaluators that fit your task, for example a **custom rubric evaluator**
   describing what a good answer must contain.

**Exact rules still belong in code.** The judge cannot reliably check that
`X-Idempotency-Key` equals `requestId`. `eval_cases.py` can, every time.

[Challenge](../challenges/05-evaluate.md) | [Next](../challenges/06-yours.md)
