# Walkthrough 01: Compare models in the playground

![Two models answering the same request side by side](images/01-compare.png)

**What you should notice**
- The smaller `rescue-chat` writes a long, generic plan. It sounds confident
  but invents steps and API names it has never seen.
- The stronger `rescue-review` first lists what it needs (site, materials,
  date, requester) and admits it does not have your API definitions.
- Under each answer you can see the response time and token count. More
  tokens cost more and take longer.

Neither model knows your APIs yet. That is the point of Challenge 02.

**Common mistakes**
- Typing the request into **Instructions** instead of the chat box.
- Leaving **Web search** attached, so the model mixes in internet results.

[Challenge](../challenges/01-compare.md) | [Next](../challenges/02-knowledge.md)
