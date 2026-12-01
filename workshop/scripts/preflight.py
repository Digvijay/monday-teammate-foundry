"""Read-only local checks, with explicitly requested Azure management-plane checks."""

from __future__ import annotations

import argparse
import json
import shutil
import subprocess
import sys


def azure_json(*arguments: str) -> object:
    executable = shutil.which("az")
    if executable is None:
        raise RuntimeError("Azure CLI is missing. Install it before Azure setup.")
    result = subprocess.run(
        [executable, *arguments, "--output", "json", "--only-show-errors"],
        text=True,
        capture_output=True,
        timeout=60,
        check=False,
    )
    if result.returncode:
        raise RuntimeError(f"Azure read failed: {result.stderr.strip()}")
    return json.loads(result.stdout)


def check_azure(subscription: str, resource_group: str, tenant: str | None = None, *, providers: bool = True) -> None:
    account = azure_json("account", "show", "--subscription", subscription)
    if not isinstance(account, dict) or account.get("state") != "Enabled":
        raise RuntimeError("Selected subscription is not enabled.")
    if tenant and account.get("tenantId") != tenant:
        raise RuntimeError("Signed-in tenant differs from the explicitly requested tenant.")
    group = azure_json("group", "show", "--subscription", subscription, "--name", resource_group)
    if not isinstance(group, dict):
        raise RuntimeError("Azure did not return a resource group.")
    print(f"Azure target: {account['name']} ({account['id']})")
    print(f"Tenant: {account['tenantId']}; resource group: {group['name']}")
    if not providers:
        print("Target access checked; subscription provider checks are administrator setup work.")
        return
    for namespace in ("Microsoft.CognitiveServices", "Microsoft.Search", "Microsoft.Storage", "Microsoft.Insights", "Microsoft.OperationalInsights"):
        provider = azure_json("provider", "show", "--subscription", subscription, "--namespace", namespace)
        if not isinstance(provider, dict) or provider.get("registrationState") != "Registered":
            raise RuntimeError(f"{namespace} is not registered. Ask the subscription owner; no change was made.")
    print("Provider registrations found. Role authority, model quota and feature availability are NOT certified.")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--azure", action="store_true", help="Allow read-only Azure management lookups.")
    parser.add_argument("--subscription")
    parser.add_argument("--resource-group")
    parser.add_argument("--tenant")
    args = parser.parse_args()
    if args.azure and not (args.subscription and args.resource_group):
        parser.error("--azure requires --subscription and --resource-group; no implicit cloud target.")
    try:
        if sys.version_info[:2] != (3, 12):
            raise RuntimeError("Use the workshop Python 3.12 environment or reopen in the devcontainer.")
        print(f"Python {sys.version.split()[0]}; local mode makes no Azure calls.")
        for tool in ("git", "az", "azd"):
            print(f"{tool}: {shutil.which(tool) or 'missing (needed for setup, not offline replay)'}")
        if args.azure:
            check_azure(args.subscription, args.resource_group, args.tenant)
        else:
            print("Azure checks NOT RUN. Use --azure with an explicit target when authorized.")
    except (RuntimeError, ValueError, OSError, subprocess.SubprocessError) as exc:
        print(f"Preflight failed: {exc}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
