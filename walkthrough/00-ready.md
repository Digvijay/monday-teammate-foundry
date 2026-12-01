# Walkthrough 00: Get ready

![Models page in Foundry showing the three deployments with status Succeeded](images/00-models.png)

**What good looks like**
- The **Models** page lists `rescue-chat`, `rescue-review`, and `rescue-embedding`,
  each with status **Succeeded**.
- `az account show` in the devcontainer shows your tenant.
- If you ran `azd up`: `azd env get-values` shows `FOUNDRY_PROJECT_ENDPOINT`
  and `MATERIALS_API_URL`.

**If a command is missing**

| You see | What it means | Fix |
|---|---|---|
| `az: command not found` or `azd: command not found` | The container setup has not finished, or it failed. | Wait for the setup terminal to finish. If it still fails, run **Codespaces: Rebuild Container** (or **Dev Containers: Rebuild Container**) from the Command Palette. |

**If `azd up` fails**

| Error message contains | What it means | Fix |
|---|---|---|
| `ResourceGroupNotFound` | The resource group named in `AZURE_RESOURCE_GROUP` does not exist yet. | Run the `az group create` command from the challenge, then `azd up` again. |
| `InsufficientQuota` ... `gpt-5.6-luna` | Not enough model capacity left in the region. | `azd env set FOUNDRY_MODEL_CAPACITY 10`, then `azd up` again. Or ask your coach. |
| `No available instances` (App Service plan) | The region has no free web app capacity right now. | `azd env set MATERIALS_API_SKU P0v3`, then `azd up` again. |
| `SubscriptionIsOverQuotaForSku` | Your subscription cannot use that web app size there. | Try another size or region: `azd env set MATERIALS_API_LOCATION <region>`. |

`azd up` is safe to run again. It only creates what is missing.

[Challenge](../challenges/00-ready.md) | [Next](../challenges/01-compare.md)
