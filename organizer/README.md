# Organizer setup

Organizer scripts live here in `organizer/` (hidden inside the participant
`.devcontainer/`). Run them from PowerShell on your admin machine. Provision one
isolated lab per individual or pair (4-5 pair labs or 8-10 solo labs for 8-10
participants).

## 0. Personalize the organizer presentation

Open [presentation.html](../presentation.html) in Edge or Chrome. It is a
**single self-contained offline HTML file** (no server or install needed):

- Press **`E`** (or click **Edit event**) to enter your organizer names, role,
  organization, event name, and date, then click **Download personalized HTML**
  to save your own copy.
- Press **`P`** (or click **Presenter**) to open the synced presenter console
  with timed, first-person speaker notes.
- Use **Download audience HTML** in the editor if you want to share a copy
  without speaker notes.

## 1. Prepare the roster (and optional Entra users)

If participants already have Entra accounts or pair groups, copy
[workshop.example.json](../workshop/infra/workshop.example.json) to
`workshop\output\event.json` and fill `tenantId`, `subscriptionId`, `location`,
`expiresOn`, model versions, and `labs`.

**Dedicated tenant where you are Global Admin?** Optionally create temporary
prefixed Entra users and a password-free `event.json` with
[entra-users.ps1](entra-users.ps1):

```powershell
.\organizer\entra-users.ps1 -Action Create -TenantId <tenant-id> -Domain <verified-domain> -Prefix teammate -Count 5 -OutRoster workshop\output\event.json
.\organizer\entra-users.ps1 -Action Create -TenantId <tenant-id> -Domain <verified-domain> -Prefix teammate -Count 5 -OutRoster workshop\output\event.json -Apply
```

One-time temporary passwords are printed once to stdout and never saved to
`event.json`. If your subscription network policy requires a tag so Storage and
Foundry remain accessible, add `"tags": {"SecurityControl": "Ignore"}` in
`workshop\output\event.json`.

## 2. Plan, deploy, and hand out labs

Use [event-admin.ps1](event-admin.ps1):

```powershell
# Offline preview (checks group names and aggregate model capacity)
.\organizer\event-admin.ps1 -Action Plan -ConfigPath workshop\output\event.json

# Provision isolated RGs, Foundry, models, and deploy workshop/api
az login --tenant <tenant-id>
.\organizer\event-admin.ps1 -Action Deploy -ConfigPath workshop\output\event.json -Apply -ConfirmEvent foundry-day

# Generate per-lab START-HERE.md and target.json packs
.\organizer\event-admin.ps1 -Action Handoff -StatePath workshop\output\admin\foundry-day\state.json
```

Share **only each individual or pair's own** `handoffs\<labName>` folder via a
private channel (never the roster or `state.json`).

**Before the session starts:** ask participants to clone/open the repo in VS Code
and run **Reopen in Container** ahead of time (first build takes ~4-5 minutes
over internet to pull the image and install `az`, `azd`, and `uv` dependencies).

**Rehearse one lab end to end first.** Our own test run hit three capacity
issues that are easy to fix before the day but painful in the room:

| Issue | Fix |
|---|---|
| Model quota too low for all labs | Each lab uses `modelCapacity` units (default 30) for **each** chat model. Plan shows the total. Lower it in `event.json` or request more quota. |
| Quota still "in use" after cleanup | Deleted Foundry accounts are soft-deleted and keep their quota until purged. `Cleanup -Apply` now purges them for you. |
| App Service: *No available instances* for `B1` | Set `apiSku` to `P0v3` (or another size) in `event.json` parameters, or set `apiLocation` to another region. |

Coaches should also know these UI behaviors (all covered in the walkthroughs):
Foundry pre-attaches **Web search** to new agents, uploading the same files twice
blocks saving with a *duplicate name* error, and a synthetic evaluation needs at
least 15 rows and takes 10 to 15 minutes.

## 3. Clean up after the event

```powershell
# Inventory owned groups first (preview)
.\organizer\event-admin.ps1 -Action Cleanup -StatePath workshop\output\admin\foundry-day\state.json

# Delete only recorded owned resource groups
.\organizer\event-admin.ps1 -Action Cleanup -StatePath workshop\output\admin\foundry-day\state.json -Apply -ConfirmEvent foundry-day

# If you created temporary Entra users, clean up only that prefix
.\organizer\entra-users.ps1 -Action Cleanup -TenantId <tenant-id> -Prefix teammate -Apply -ConfirmPrefix teammate
```
