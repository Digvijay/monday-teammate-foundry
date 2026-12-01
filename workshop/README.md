# Workshop internals & single-lab `azd` setup

This folder contains the participant starter pack ([pack/](pack/)), exercises
([exercises/](exercises/README.md)), live API ([api/](api/app.py)), and Bicep
infrastructure ([infra/](infra/main.bicep)). Batch organizer scripts live in
`organizer/`.

## Single-lab deployment with azd

For a single solo lab, use [azure.yaml](../azure.yaml) and
[azd-deploy.ps1](scripts/azd-deploy.ps1):

```powershell
.\workshop\scripts\azd-deploy.ps1 -EnvironmentName rescue-01 -TenantId <tenant-id> -SubscriptionId <sub-id> -ResourceGroup <existing-rg> -PrincipalId <user-or-group-oid>
```

`azd up` provisions Foundry + the live `materials-api` App Service and runs
`workshop/scripts/deployment.py finish` to save `workshop/output/target.json`
(including `FOUNDRY_PROJECT_ENDPOINT` and `MATERIALS_API_URL`).

## Local checks

Run `python -m pytest -q workshop\tests` and `python workshop\scripts\check_infra.py`
to validate Bicep/ARM parity and helper contracts without deploying to Azure.
