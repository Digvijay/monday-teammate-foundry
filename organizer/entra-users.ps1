<#
.SYNOPSIS
Create or clean up temporary Entra ID accounts for hackathon participants.

.DESCRIPTION
Runs on the organizer's machine (outside the participant devcontainer) using Azure CLI.
Defaults to dry-run preview; pass -Apply to create or delete Entra accounts.
One-time temporary passwords are printed once to stdout and never written to roster files.

.EXAMPLE
.\organizer\entra-users.ps1 -Action Create -TenantId <tenant-id> -Domain contoso.onmicrosoft.com -Count 5 -OutRoster workshop\output\event.json

.EXAMPLE
.\organizer\entra-users.ps1 -Action Create -TenantId <tenant-id> -Domain contoso.onmicrosoft.com -Count 5 -OutRoster workshop\output\event.json -Apply

.EXAMPLE
.\organizer\entra-users.ps1 -Action Cleanup -TenantId <tenant-id> -Prefix teammate -Apply -ConfirmPrefix teammate
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][ValidateSet("Create", "Cleanup")][string]$Action,
    [Parameter(Mandatory = $true)][string]$TenantId,
    [string]$Domain,
    [string]$Prefix = "teammate",
    [ValidateRange(1, 50)][int]$Count = 5,
    [string]$OutRoster,
    [string]$TemplatePath = (Join-Path $PSScriptRoot "..\workshop\infra\workshop.example.json"),
    [switch]$Apply,
    [string]$ConfirmPrefix
)

$ErrorActionPreference = "Stop"
if ($Prefix -notmatch '^[a-z][a-z0-9-]{1,15}$') {
    throw "Prefix must be 2-16 lowercase letters, digits, or hyphens."
}

function Assert-EntraTenant {
    param([string]$ExpectedTenant)
    $acct = az account show --output json | ConvertFrom-Json
    if (-not $acct -or $acct.tenantId.ToLowerInvariant() -ne $ExpectedTenant.ToLowerInvariant()) {
        throw "Sign in first: az login --tenant $ExpectedTenant"
    }
}

function New-TempPassword {
    $bytes = New-Object byte[] 12
    [System.Security.Cryptography.RandomNumberGenerator]::Fill($bytes)
    $raw = [Convert]::ToBase64String($bytes).TrimEnd('=').Replace('+', 'A').Replace('/', 'b')
    return "$raw!9Aa"
}

if ($Action -eq "Create") {
    if (-not $Domain -or $Domain -match '[@/]' -or $Domain -notmatch '\.') {
        throw "Provide a verified Entra domain with -Domain (for example contoso.onmicrosoft.com)."
    }

    $plan = 1..$Count | ForEach-Object {
        $num = "{0:D2}" -f $_
        [ordered]@{
            labName           = "lab$num"
            mailNickname      = "$Prefix-lab$num"
            displayName       = "$Prefix Lab $num"
            userPrincipalName = "$Prefix-lab$num@$Domain"
        }
    }

    if (-not $Apply) {
        [ordered]@{
            tenantId = $TenantId
            users    = $plan
            note     = "PREVIEW ONLY. Pass -Apply to create Entra users."
        } | ConvertTo-Json -Depth 5
        exit 0
    }

    Assert-EntraTenant -ExpectedTenant $TenantId
    $created = @()
    $credentials = @()

    foreach ($item in $plan) {
        $pw = New-TempPassword
        $user = az ad user create `
            --display-name $item.displayName `
            --user-principal-name $item.userPrincipalName `
            --mail-nickname $item.mailNickname `
            --password $pw `
            --force-change-password-next-sign-in true `
            --output json | ConvertFrom-Json
        if ($LASTEXITCODE -ne 0) { throw "Failed creating $($item.userPrincipalName)" }

        $created += [ordered]@{
            name          = $item.labName
            principalId   = $user.id
            principalType = "User"
            signInHint    = "Sign in as $($item.userPrincipalName) (change password on first sign-in)."
        }
        $credentials += [ordered]@{
            userPrincipalName = $item.userPrincipalName
            temporaryPassword = $pw
        }
    }

    if ($OutRoster) {
        $roster = Get-Content -LiteralPath $TemplatePath -Raw | ConvertFrom-Json
        $roster.tenantId = $TenantId
        $roster.labs = $created
        $outDir = Split-Path -Parent $OutRoster
        if ($outDir) { New-Item -ItemType Directory -Force -Path $outDir | Out-Null }
        $roster | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $OutRoster -Encoding utf8
        Write-Host "Wrote password-free roster to $OutRoster. Set subscriptionId, location, and any required tags before deploying."
    }

    Write-Host "ONE-TIME TEMPORARY PASSWORDS (share privately; not saved to roster):"
    $credentials | ConvertTo-Json -Depth 4
    exit 0
}

# Cleanup
Assert-EntraTenant -ExpectedTenant $TenantId
$matches = az ad user list --filter "startswith(mailNickname,'$Prefix-lab')" --output json | ConvertFrom-Json
$targets = @($matches | Where-Object { $_.mailNickname -like "$Prefix-lab*" } | ForEach-Object {
    [ordered]@{ id = $_.id; userPrincipalName = $_.userPrincipalName; mailNickname = $_.mailNickname }
})

if (-not $Apply) {
    [ordered]@{
        tenantId      = $TenantId
        usersToDelete = $targets
        note          = "PREVIEW ONLY. Pass -Apply -ConfirmPrefix $Prefix to delete."
    } | ConvertTo-Json -Depth 5
    exit 0
}

if ($ConfirmPrefix -ne $Prefix) {
    throw "Refusing deletion without -ConfirmPrefix $Prefix"
}

foreach ($u in $targets) {
    az ad user delete --id $u.id | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Failed deleting $($u.userPrincipalName)" }
    Write-Host "Deleted $($u.userPrincipalName) ($($u.id))"
}
