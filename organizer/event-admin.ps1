<#
.SYNOPSIS
Provision, hand off, and clean up isolated Monday Teammate labs using PowerShell and Azure CLI.

.DESCRIPTION
Runs on the organizer's machine (outside the participant devcontainer).
Deploys one dedicated resource group per participant or pair, deploys the live Materials API
App Service, generates per-lab START-HERE.md + target.json access packs, and cleans up
owned resource groups afterward.

.EXAMPLE
.\organizer\event-admin.ps1 -Action Plan -ConfigPath workshop\output\event.json

.EXAMPLE
.\organizer\event-admin.ps1 -Action Deploy -ConfigPath workshop\output\event.json -Apply -ConfirmEvent foundry-day

.EXAMPLE
.\organizer\event-admin.ps1 -Action Handoff -StatePath workshop\output\admin\foundry-day\state.json

.EXAMPLE
.\organizer\event-admin.ps1 -Action Cleanup -StatePath workshop\output\admin\foundry-day\state.json -Apply -ConfirmEvent foundry-day
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][ValidateSet("Plan", "Deploy", "Handoff", "Cleanup")][string]$Action,
    [string]$ConfigPath,
    [string]$StatePath,
    [switch]$Apply,
    [string]$ConfirmEvent
)

$ErrorActionPreference = "Stop"
$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$TemplateFile = Join-Path $RepoRoot "workshop\infra\azuredeploy.json"
$ApiDir = Join-Path $RepoRoot "workshop\api"

function Get-GroupName {
    param($Config, $Lab)
    return "rg-rescue-$($Config.eventName)-$($Lab.name)"
}

function Assert-AzureContext {
    param($Config)
    $acct = az account show --output json | ConvertFrom-Json
    if (-not $acct -or $acct.tenantId.ToLowerInvariant() -ne $Config.tenantId.ToLowerInvariant()) {
        throw "Sign in to tenant $($Config.tenantId): az login --tenant $($Config.tenantId)"
    }
    az account set --subscription $Config.subscriptionId | Out-Null
}

function Get-PlanSummary {
    param($Config)
    $cap = [int]$Config.parameters.modelCapacity
    return [ordered]@{
        eventName       = $Config.eventName
        subscriptionId  = $Config.subscriptionId
        location        = $Config.location
        expiresOn       = $Config.expiresOn
        labCount        = $Config.labs.Count
        resourceGroups  = @($Config.labs | ForEach-Object { Get-GroupName -Config $Config -Lab $_ })
        requestedUnits  = [ordered]@{
            "$($Config.parameters.modelSku)/$($Config.parameters.modelName)"      = $cap * $Config.labs.Count
            "$($Config.parameters.modelSku)/$($Config.parameters.agentModelName)" = $cap * $Config.labs.Count
            "$($Config.parameters.embeddingSku)/text-embedding-3-small"           = 5 * $Config.labs.Count
        }
    }
}

if ($Action -eq "Plan" -or $Action -eq "Deploy") {
    if (-not $ConfigPath) { throw "-ConfigPath is required for $Action." }
    $config = Get-Content -LiteralPath $ConfigPath -Raw | ConvertFrom-Json
    $summary = Get-PlanSummary -Config $config

    if ($Action -eq "Plan" -or -not $Apply) {
        $summary.mode = "PREVIEW ONLY (pass -Action Deploy -Apply -ConfirmEvent $($config.eventName) to provision)"
        $summary | ConvertTo-Json -Depth 6
        exit 0
    }

    if ($ConfirmEvent -ne $config.eventName) {
        throw "Refusing deployment without -ConfirmEvent $($config.eventName)."
    }
    if ([datetime]::Parse($config.expiresOn) -lt (Get-Date).Date) {
        throw "expiresOn ($($config.expiresOn)) is in the past."
    }

    Assert-AzureContext -Config $config
    $adminDir = Join-Path $RepoRoot "workshop\output\admin\$($config.eventName)"
    New-Item -ItemType Directory -Force -Path $adminDir | Out-Null
    $stateFile = Join-Path $adminDir "state.json"

    if (Test-Path $stateFile) {
        $state = Get-Content -LiteralPath $stateFile -Raw | ConvertFrom-Json
    } else {
        $state = [ordered]@{
            ownerToken = [guid]::NewGuid().ToString()
            config     = $config
            labs       = @{}
        }
    }

    # Prepare zip bundle of workshop/api once
    $zipPath = Join-Path ([System.IO.Path]::GetTempPath()) "monday-teammate-api-$([guid]::NewGuid().ToString('N')).zip"
    Compress-Archive -Path (Join-Path $ApiDir "app.py"), (Join-Path $ApiDir "requirements.txt") -DestinationPath $zipPath -Force

    try {
        foreach ($lab in $config.labs) {
            $rg = Get-GroupName -Config $config -Lab $lab
            $tags = [ordered]@{}
            if ($config.tags) {
                $config.tags.PSObject.Properties | ForEach-Object { $tags[$_.Name] = [string]$_.Value }
            }
            $tags["rescue-event"] = [string]$config.eventName
            $tags["rescue-lab"] = [string]$lab.name
            $tags["rescue-run-id"] = [string]$state.ownerToken
            $tags["expiresOn"] = [string]$config.expiresOn

            $tagArgs = @($tags.GetEnumerator() | ForEach-Object { "$($_.Key)=$($_.Value)" })
            Write-Host "Creating resource group $rg..."
            az group create --subscription $config.subscriptionId --name $rg --location $config.location --tags @tagArgs --output none
            if ($LASTEXITCODE -ne 0) { throw "Failed creating resource group $rg" }

            $paramObj = [ordered]@{
                '$schema'      = "https://schema.management.azure.com/schemas/2019-04-01/deploymentParameters.json#"
                contentVersion = "1.0.0.0"
                parameters     = [ordered]@{
                    environmentName   = @{ value = $lab.name }
                    location          = @{ value = $config.location }
                    principalId       = @{ value = $lab.principalId }
                    principalType     = @{ value = $lab.principalType }
                    modelName         = @{ value = $config.parameters.modelName }
                    modelVersion      = @{ value = $config.parameters.modelVersion }
                    agentModelName    = @{ value = $config.parameters.agentModelName }
                    agentModelVersion = @{ value = $config.parameters.agentModelVersion }
                    modelSku          = @{ value = $config.parameters.modelSku }
                    modelCapacity     = @{ value = [int]$config.parameters.modelCapacity }
                    embeddingSku      = @{ value = $config.parameters.embeddingSku }
                    extraTags         = @{ value = $tags }
                }
            }
            if ($config.parameters.apiSku) { $paramObj.parameters.apiSku = @{ value = $config.parameters.apiSku } }
            if ($config.parameters.apiLocation) { $paramObj.parameters.apiLocation = @{ value = $config.parameters.apiLocation } }
            $paramFile = Join-Path $adminDir "$($lab.name).parameters.json"
            $paramObj | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $paramFile -Encoding utf8

            Write-Host "Deploying Foundry + App Service into $rg..."
            $dep = az deployment group create --subscription $config.subscriptionId --resource-group $rg `
                --name "rescue-infra" --mode Incremental --template-file $TemplateFile --parameters "@$paramFile" --output json | ConvertFrom-Json
            if ($LASTEXITCODE -ne 0 -or $dep.properties.provisioningState -ne "Succeeded") {
                throw "Deployment failed for $rg"
            }

            $apiUrl = $dep.properties.outputs.materials_api_url.value
            if (-not $apiUrl) { $apiUrl = $dep.properties.outputs.MATERIALS_API_URL.value }
            if ($apiUrl) {
                $appName = ([uri]$apiUrl).Host.Split('.')[0]
                Write-Host "Deploying workshop/api to $appName..."
                az webapp deploy --subscription $config.subscriptionId --resource-group $rg --name $appName --src-path $zipPath --type zip --output none
                if ($LASTEXITCODE -ne 0) { throw "Failed deploying workshop/api to $appName" }
            }

            $state.labs | Add-Member -NotePropertyName $lab.name -NotePropertyValue @{ phase = "ready"; resourceGroup = $rg } -Force
            $state | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $stateFile -Encoding utf8
            Write-Host "READY: $rg"
        }
    } finally {
        Remove-Item -LiteralPath $zipPath -ErrorAction SilentlyContinue
    }
    Write-Host "State saved: $stateFile"
    exit 0
}

if (-not $StatePath) { throw "-StatePath is required for $Action." }
$state = Get-Content -LiteralPath $StatePath -Raw | ConvertFrom-Json
$config = $state.config
Assert-AzureContext -Config $config

if ($Action -eq "Handoff") {
    $handoffRoot = Join-Path (Split-Path -Parent $StatePath) "handoffs"
    foreach ($lab in $config.labs) {
        $rg = Get-GroupName -Config $config -Lab $lab
        $dep = az deployment group show --subscription $config.subscriptionId --resource-group $rg --name "rescue-infra" --output json | ConvertFrom-Json
        if ($LASTEXITCODE -ne 0 -or $dep.properties.provisioningState -ne "Succeeded") {
            throw "$rg is not in Succeeded state."
        }
        $target = [ordered]@{ AZURE_TENANT_ID = $config.tenantId }
        foreach ($prop in $dep.properties.outputs.PSObject.Properties) {
            if ($prop.Value.value -is [string]) {
                $target[$prop.Name.ToUpperInvariant()] = $prop.Value.value
            }
        }
        $labDir = Join-Path $handoffRoot $lab.name
        New-Item -ItemType Directory -Force -Path $labDir | Out-Null
        $target | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $labDir "target.json") -Encoding utf8

        $projectName = $target["FOUNDRY_PROJECT_RESOURCE_ID"].Split('/')[-1]
        $apiUrl = $target["MATERIALS_API_URL"]
        $startHere = @"
# Your Monday Teammate lab: $($lab.name)

$($lab.signInHint)

Use your own assigned Entra account. This pack contains no password or API key.

## Start here

1. Open https://ai.azure.com and sign in with your assigned account.
   Select project **$projectName**.
2. Open the hackathon folder in VS Code and select **Reopen in Container**.
3. Sign in inside the devcontainer terminal (`az login --tenant $($config.tenantId)`).
4. Start at `challenges\00-ready.md` and follow one challenge at a time.

Your live Materials API URL: $apiUrl
(OpenAPI spec: $apiUrl/openapi.json)

Lab expiry: $($config.expiresOn). Export your agent instructions and eval cases before cleanup.
"@
        $startHere | Set-Content -LiteralPath (Join-Path $labDir "START-HERE.md") -Encoding utf8
        Write-Host "SHARE ONLY THIS FOLDER: $labDir"
    }
    exit 0
}

# Cleanup
$inventory = @()
foreach ($lab in $config.labs) {
    $rg = Get-GroupName -Config $config -Lab $lab
    $exists = (az group exists --subscription $config.subscriptionId --name $rg) -eq "true"
    if (-not $exists) {
        $inventory += [ordered]@{ name = $rg; exists = $false }
        continue
    }
    $group = az group show --subscription $config.subscriptionId --name $rg --output json | ConvertFrom-Json
    if ($group.tags.'rescue-run-id' -ne $state.ownerToken) {
        throw "Refusing cleanup of ${rg}: rescue-run-id tag does not match journal."
    }
    $accounts = @(az cognitiveservices account list --subscription $config.subscriptionId --resource-group $rg --query "[].name" --output json | ConvertFrom-Json)
    $inventory += [ordered]@{ name = $rg; exists = $true; foundryAccounts = $accounts }
}

$inventory | ConvertTo-Json -Depth 4
if (-not $Apply) {
    Write-Host "PREVIEW ONLY. Pass -Apply -ConfirmEvent $($config.eventName) to delete these resource groups."
    exit 0
}
if ($ConfirmEvent -ne $config.eventName) {
    throw "Refusing deletion without -ConfirmEvent $($config.eventName)."
}

foreach ($item in $inventory | Where-Object { $_.exists }) {
    Write-Host "Deleting $($item.name)..."
    az group delete --subscription $config.subscriptionId --name $item.name --yes | Out-Null
    $still = az group exists --subscription $config.subscriptionId --name $item.name
    if ($still -eq "true") { throw "$($item.name) still exists after deletion." }
    Write-Host "Deleted $($item.name) (verified absent)."
    # Deleted Foundry accounts are soft-deleted and keep holding model quota until purged.
    foreach ($account in $item.foundryAccounts) {
        Write-Host "Purging soft-deleted Foundry account $account to release model quota..."
        az cognitiveservices account purge --subscription $config.subscriptionId --location $config.location `
            --resource-group $item.name --name $account | Out-Null
        if ($LASTEXITCODE -ne 0) { Write-Warning "Purge failed for $account; purge it manually to free quota." }
    }
}
