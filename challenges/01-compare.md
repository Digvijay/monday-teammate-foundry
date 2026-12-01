# 01: Compare models in the playground

**Time:** 25 minutes

**What you learn:** how to try a model in the **playground**, how system
**instructions** change its behaviour, and how to compare two models side by
side before you commit to one.

**The request you will work on all day:**

> Site managers need to request materials. Check stock, raise a purchase request
> when necessary, and tell the requester what happens next. Use our existing APIs.

## In Microsoft Foundry

1. Go to **Models** and select `rescue-chat`. The **Playground** tab opens.
2. In the **Tools** panel you may see **Web search** already attached. Remove it
   (**...** next to it, then **Remove**). Today the model should only use your
   team's information.
3. Paste the request into the chat box at the bottom (**Chat with the
   model...**) and press Enter. Read the answer.
4. Select **Compare models** (top right) and choose `rescue-review`. A second
   chat opens beside the first.
5. Send the same request in **both** chat boxes and compare:
   - Which model asks for the information it needs?
   - Which one invents API names or numbers?
   - How long did each take, and how many tokens did each use? (Shown under each answer.)

> **Watch out:** the **Instructions** box (left panel) and the chat box look
> alike. Instructions tell the model how to behave on every turn. The chat box is
> one message.

## In your Devcontainer (VS Code)

1. Open [teammate.starter.txt](../workshop/exercises/teammate.starter.txt). These
   are the instructions you will give your agent in Challenge 02.
2. Add one rule of your own at the end, based on what you saw. For example:
   *"Show the HTTP method, path, and required headers before any explanation."*

**Done when:** you can explain in one sentence which model you prefer and why.

[Walkthrough](../walkthrough/01-compare.md) | [Next challenge](02-knowledge.md)
