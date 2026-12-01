# Monday Teammate

**Build an integration teammate in Microsoft Foundry that you will actually use on Monday.**

A hands-on hackathon for 8-10 integration developers, working alone or in pairs.
Start from a real material-request workflow, ground your agent in team API specs
and business rules, connect it to a live API, call it from code, evaluate it, and
leave with a reusable teammate for your own daily work.

## Start here

1. Open this folder in VS Code and select **Reopen in Container** **before the session starts** (first build takes ~4-5 minutes with Docker + internet). No Docker? Use **Code > Codespaces > Create codespace on main** on GitHub instead. Either way, wait until the setup terminal finishes before you run `az` or `azd`.
2. Open your assigned Foundry project in your browser, then start at [00: Get ready](challenges/00-ready.md).
3. Work through one challenge at a time. Open the matching [walkthrough](walkthrough/README.md) whenever you want a hint or comparison.

| Challenge | What you learn in Foundry | Walkthrough |
|---|---|---|
| [00: Get ready](challenges/00-ready.md) | Projects, model deployments, `az` and `azd` | [Walkthrough 00](walkthrough/00-ready.md) |
| [01: Compare models](challenges/01-compare.md) | Playground, instructions, Compare models | [Walkthrough 01](walkthrough/01-compare.md) |
| [02: Agent + team knowledge](challenges/02-knowledge.md) | Agents, file search, versions | [Walkthrough 02](walkthrough/02-knowledge.md) |
| [03: Connect a live API](challenges/03-tools.md) | OpenAPI tools, connections, traces | [Walkthrough 03](walkthrough/03-tools.md) |
| [04: Call an agent from code](challenges/04-build.md) | Structured outputs, calling agents with Entra ID | [Walkthrough 04](walkthrough/04-build.md) |
| [05: Evaluate before you trust it](challenges/05-evaluate.md) | Evaluations, judge models, comparing versions | [Walkthrough 05](walkthrough/05-evaluate.md) |
| [06: Make it yours](challenges/06-yours.md) | Apply it to a task from your own week | [Walkthrough 06](walkthrough/06-yours.md) |

Local exercises live in [workshop/exercises](workshop/exercises/README.md) and the
team starter pack lives in [workshop/pack](workshop/pack).

## Organizers

- **Provisioning & handoff:** Follow [Organizer setup](organizer/README.md) to
  provision isolated labs, generate per-lab `START-HERE.md` access packs, and
  clean up afterward. Participants sign in with their own assigned accounts,
  never administrator credentials.
- **Hackathon deck (`presentation.html`):** Open [presentation.html](presentation.html)
  in Edge or Chrome (works 100% offline). Press **`E`** to add your organizer
  names/event details and download a personalized HTML copy; press **`P`** for
  the synced presenter console with timed speaker notes.

## Presentation

Open [presentation.html](presentation.html) directly from disk in any modern browser.

## License

[MIT](LICENSE). The presentation also preserves Reveal.js's MIT notice.
