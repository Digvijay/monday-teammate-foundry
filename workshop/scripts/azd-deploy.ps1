<#
.SYNOPSIS
Provision one isolated Monday Teammate Foundry lab using Azure Developer CLI (azd).
#>
param(
    [Parameter(Mandatory = $true)][string]$EnvironmentName,
    [Parameter(Mandatory = $true)][string]$TenantId,
    [Parameter(Mandatory = $true)][string]$SubscriptionId,
    [Parameter(Mandatory = $true)][string]$ResourceGroup,
    [Parameter(Mandatory = $true)][string]$PrincipalId,
    [string]$Location = "swedencentral",
    [string]$ModelName = "gpt-5.4-mini",
    [string]$ModelVersion = "2026-03-17",
    [string]$AgentModelName = "gpt-5.6-luna",
    [string]$AgentModelVersion = "2026-07-09",
    [string]$ModelSku = "DataZoneStandard"
)

$ErrorActionPreference = "Stop"

az login --tenant $TenantId
azd auth login --tenant-id $TenantId
azd env new $EnvironmentName
azd env set AZURE_SUBSCRIPTION_ID $SubscriptionId
azd env set AZURE_RESOURCE_GROUP $ResourceGroup
azd env set AZURE_LOCATION $Location
azd env set AZURE_PRINCIPAL_ID $PrincipalId
azd env set FOUNDRY_MODEL_NAME $ModelName
azd env set FOUNDRY_MODEL_VERSION $ModelVersion
azd env set FOUNDRY_MODEL_SKU $ModelSku
azd env set FOUNDRY_AGENT_MODEL_NAME $AgentModelName
azd env set FOUNDRY_AGENT_MODEL_VERSION $AgentModelVersion

azd up --no-prompt
