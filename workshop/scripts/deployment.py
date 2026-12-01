"""Converge azd and portal outputs on one explicit local setup workflow."""

from __future__ import annotations

import argparse
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys

from preflight import azure_json, check_azure


ROOT = Path(__file__).resolve().parents[2]
TARGET = ROOT / "workshop" / "output" / "target.json"
REQUIRED = (
    "AZURE_SUBSCRIPTION_ID",
    "AZURE_RESOURCE_GROUP",
    "RESCUE_ENVIRONMENT",
    "FOUNDRY_PROJECT_ENDPOINT",
    "FOUNDRY_MODEL_DEPLOYMENT_NAME",
    "FOUNDRY_MODEL_NAME",
    "FOUNDRY_MODEL_ENDPOINT",
    "FOUNDRY_PROJECT_RESOURCE_ID",
    "SEARCH_ENDPOINT",
    "STORAGE_ACCOUNT_RESOURCE_ID",
    "STORAGE_BLOB_ENDPOINT",
    "STORAGE_CONTAINER_NAME",
    "EMBEDDING_DEPLOYMENT_NAME",
)
HANDOFF_KEYS = (*REQUIRED, "FOUNDRY_AGENT_MODEL_DEPLOYMENT_NAME", "AZURE_TENANT_ID", "MATERIALS_API_URL")


def import_file(path: Path, subscription: str, group: str) -> None:
    if os.environ.get("AZURE_ENV_NAME"):
        raise RuntimeError("An azd environment is active. Clear AZURE_ENV_NAME before importing a participant pack.")
    values = json.loads(path.read_text(encoding="utf-8"))
    if not isinstance(values, dict) or set(values) - set(HANDOFF_KEYS) or any(not isinstance(v, str) for v in values.values()):
        raise ValueError("Access pack must contain only the documented non-secret target fields.")
    if (
        values.get("AZURE_SUBSCRIPTION_ID", "").casefold() != subscription.casefold()
        or values.get("AZURE_RESOURCE_GROUP", "").casefold() != group.casefold()
        or not values.get("AZURE_TENANT_ID")
        or not values.get("FOUNDRY_AGENT_MODEL_DEPLOYMENT_NAME")
    ):
        raise ValueError("Access pack does not match the explicit subscription/RG or lacks tenant/agent deployment.")
    save_target(values)


def azd_values() -> dict[str, str]:
    executable = shutil.which("azd")
    if executable is None:
        raise RuntimeError("No saved target and azd is missing. Import portal outputs first.")
    result = subprocess.run(
        [executable, "env", "get-values", "--output", "json"],
        cwd=ROOT, capture_output=True, text=True, timeout=30, check=False,
    )
    if result.returncode:
        raise RuntimeError("Cannot read selected azd environment. Select it or import portal outputs.")
    values = json.loads(result.stdout)
    if not isinstance(values, dict) or not all(isinstance(v, str) for v in values.values()):
        raise RuntimeError("Unexpected azd environment output.")
    return values


def validate_values(values: dict[str, str]) -> None:
    missing = [key for key in REQUIRED if not values.get(key)]
    if missing:
        raise RuntimeError("Missing deployment outputs: " + ", ".join(missing))


def deployment_values(outputs: dict[str, object]) -> dict[str, str]:
    values: dict[str, str] = {}
    for key, item in outputs.items():
        if not isinstance(item, dict) or not isinstance(item.get("value"), str):
            continue
        normalized = key.upper()
        if normalized in values:
            raise RuntimeError(f"Ambiguous deployment output: {normalized}")
        values[normalized] = item["value"]
    return values


def save_target(values: dict[str, str]) -> None:
    validate_values(values)
    TARGET.parent.mkdir(parents=True, exist_ok=True)
    temporary = TARGET.with_suffix(".tmp")
    temporary.write_text(json.dumps(values, indent=2) + "\n", encoding="utf-8")
    temporary.chmod(0o600)
    temporary.replace(TARGET)


def load_target() -> dict[str, str]:
    # An active azd hook must use its current target, never a stale portal import.
    if os.environ.get("AZURE_ENV_NAME"):
        values = azd_values()
    elif TARGET.exists():
        values = json.loads(TARGET.read_text(encoding="utf-8"))
    else:
        values = azd_values()
    validate_values(values)
    return values


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=("preflight", "import-portal", "import-file", "finish"))
    parser.add_argument("--file", type=Path, help="Administrator-provided non-secret target.json.")
    parser.add_argument("--subscription")
    parser.add_argument("--resource-group")
    parser.add_argument("--deployment", help="Existing ARM deployment name; used only for a read.")
    args = parser.parse_args()
    try:
        if args.action == "import-file":
            if not all((args.file, args.subscription, args.resource_group)):
                parser.error("import-file requires --file, --subscription and --resource-group")
            import_file(args.file, args.subscription, args.resource_group)
            print("Imported participant access pack. Sign in with your own assigned Entra identity.")
            return 0
        if args.action == "import-portal":
            if not all((args.subscription, args.resource_group, args.deployment)):
                parser.error("import-portal requires --subscription, --resource-group and --deployment")
            deployment = azure_json(
                "deployment", "group", "show", "--subscription", args.subscription,
                "--resource-group", args.resource_group, "--name", args.deployment,
            )
            if not isinstance(deployment, dict):
                raise RuntimeError("No deployment record returned.")
            properties = deployment["properties"]
            if properties["provisioningState"] != "Succeeded":
                raise RuntimeError("Infrastructure deployment has not succeeded.")
            outputs = properties["outputs"]
            values = deployment_values(outputs)
            if (
                values.get("AZURE_SUBSCRIPTION_ID", "").casefold() != args.subscription.casefold()
                or values.get("AZURE_RESOURCE_GROUP", "").casefold() != args.resource_group.casefold()
            ):
                raise RuntimeError("Deployment outputs do not match the explicitly requested target.")
            save_target(values)
            print("Imported target configuration. Agent/grounding setup has NOT run.")
            return 0

        if args.action == "preflight":
            values = azd_values()
            subscription = values.get("AZURE_SUBSCRIPTION_ID")
            group = values.get("AZURE_RESOURCE_GROUP")
            if not subscription or not group:
                raise RuntimeError("Set AZURE_SUBSCRIPTION_ID and AZURE_RESOURCE_GROUP in azd first.")
            check_azure(subscription, group)
            print("azd up creates infrastructure only. Participants build knowledge sources, graphs, toolboxes and agents.")
            return 0

        values = load_target()
        print(f"Target: {values['AZURE_SUBSCRIPTION_ID']} / {values['AZURE_RESOURCE_GROUP']}", flush=True)
        save_target(values)
        print("Saved infrastructure target. Continue with challenges/00-ready.md.")
        return 0
    except (RuntimeError, ValueError, KeyError, TypeError, OSError, subprocess.SubprocessError) as exc:
        print(f"Deployment workflow failed: {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
