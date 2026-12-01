# 00: Get ready

**Time:** 15 minutes (before the session if you can)

**What you learn:** what a Foundry *project* is, how `az` and `azd` connect your
laptop to Azure, and where everything lives.

## Key ideas in one minute

| Term | Plain meaning |
|---|---|
| **Foundry project** | Your workspace in Microsoft Foundry. It holds models, agents, files, and evaluations. |
| **Model deployment** | A model (for example `gpt-5.6-luna`) that is switched on in your project with a name you can call. |
| **`az`** | Azure CLI. Signs you in and gives your code short-lived tokens, so you never copy API keys. |
| **`azd`** | Azure Developer CLI. Reads `azure.yaml` and the Bicep files and creates your whole lab with one `azd up`. |

## In your Devcontainer (VS Code)

1. Open this folder in VS Code and select **Reopen in Container**. The first
   build takes about 5 minutes, so do it before the session if you can.
2. Sign in from the devcontainer terminal:
   ```bash
   az login --tenant <your-tenant-id>
   ```
3. **Coach gave you a lab?** Skip to *In Microsoft Foundry*.
4. **Building your own lab?** Also sign in to `azd` and run:
   ```bash
   azd auth login --tenant-id <your-tenant-id>
   azd env new my-lab --subscription <your-subscription-id> --location swedencentral
   azd env set AZURE_RESOURCE_GROUP rg-my-lab
   az group create --subscription <your-subscription-id> --name rg-my-lab --location swedencentral
   azd up
   ```
   The resource group is the folder in Azure that holds your whole lab, so
   deleting it later removes everything. `azd up` creates a Foundry project with three model deployments and a small
   **Materials API** web app you will connect to in Challenge 03. It takes about
   10 minutes. When it finishes, run `azd env get-values` and note
   `FOUNDRY_PROJECT_ENDPOINT` and `MATERIALS_API_URL`.

## In Microsoft Foundry

1. Open [https://ai.azure.com](https://ai.azure.com) and sign in.
2. Make sure the **New Foundry** toggle (top right) is on, then pick your
   project from the project picker (top left).
3. In the left menu, select **Models**. You should see three deployments:
   `rescue-chat` (fast, small), `rescue-review` (stronger), and
   `rescue-embedding` (used for file search).

**Done when:** you can see your three deployments in Foundry and
`az account show` works in the devcontainer terminal.

[Walkthrough](../walkthrough/00-ready.md) | [Next challenge](01-compare.md)
