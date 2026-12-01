# Walkthrough 02: Create an agent and give it your team's knowledge

**1. Save the model as an agent and name it `monday-teammate`.**

![Create an agent dialog](images/02-save-as-agent.png)

**2. Upload the four team files into one index.** Wait for **Success** on
every file before you select **Attach**.

![Attach files dialog with all four files uploaded](images/02-upload-files.png)

**3. Save and ask the Anna Berg question.** The version number goes up with
each save. The answer now cites your files and lists what is missing.

![Grounded answer that asks for missing information](images/02-grounded-answer.png)

**What good looks like**
- The agent names both endpoints and both required headers.
- It asks for Anna's email and cost center instead of inventing them.
- It cites `apis.md`, `rules.md`, or `standards.md`.

**Common mistakes**
- Pressing **Attach** before every file shows **Success**.
- Uploading twice: Foundry then refuses to save with *duplicate 'name':
  'team-pack'*. Remove one copy from **Tools** (**...** then **Remove**) and save.

[Challenge](../challenges/02-knowledge.md) | [Next](../challenges/03-tools.md)
