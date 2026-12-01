"""Challenge 04: call your live Foundry agent from Python and validate its output.

Run inside the devcontainer after `az login`:

    export FOUNDRY_PROJECT_ENDPOINT="<copy from Continue in code>"
    uv run python workshop/exercises/call_agent.py

Optional: export FOUNDRY_AGENT_NAME=<another agent>  (default: pr-drafter)
"""

from __future__ import annotations

import json
import os
from pathlib import Path
import shutil
import subprocess
from urllib.error import HTTPError
from urllib.request import Request, urlopen

from eval_cases import validate_purchase_request

ROOT = Path(__file__).resolve().parents[2]
TARGET = ROOT / "workshop" / "output" / "target.json"
API_VERSION = "2025-11-15-preview"


def project_endpoint() -> str:
    if os.environ.get("FOUNDRY_PROJECT_ENDPOINT"):
        return os.environ["FOUNDRY_PROJECT_ENDPOINT"].rstrip("/")
    if TARGET.exists():
        return json.loads(TARGET.read_text(encoding="utf-8"))["FOUNDRY_PROJECT_ENDPOINT"].rstrip("/")
    raise SystemExit(
        "No project endpoint found. In Foundry, open your agent, click 'Continue in code',\n"
        "copy the project endpoint and run: export FOUNDRY_PROJECT_ENDPOINT=\"<endpoint>\""
    )


def foundry_token() -> str:
    az = shutil.which("az") or "az"
    try:
        return subprocess.check_output(
            [az, "account", "get-access-token", "--resource", "https://ai.azure.com", "--query", "accessToken", "-o", "tsv"],
            text=True,
        ).strip()
    except (OSError, subprocess.CalledProcessError):
        raise SystemExit("Could not get an Azure token. Run: az login --tenant <your-tenant-id>") from None


def ask_agent(agent_name: str, prompt: str) -> dict:
    url = f"{project_endpoint()}/openai/responses?api-version={API_VERSION}"
    body = json.dumps({
        "agent": {"name": agent_name, "type": "agent_reference"},
        "input": prompt,
    }).encode("utf-8")
    req = Request(url, data=body, method="POST", headers={
        "Authorization": f"Bearer {foundry_token()}",
        "Content-Type": "application/json",
    })
    try:
        with urlopen(req, timeout=90) as resp:
            return json.loads(resp.read().decode("utf-8"))
    except HTTPError as err:
        detail = err.read().decode("utf-8", errors="replace")
        raise SystemExit(f"Foundry returned HTTP {err.code}: {detail}") from None


def extract_text(response: dict) -> str:
    if response.get("output_text"):
        return str(response["output_text"])
    parts: list[str] = []
    for item in response.get("output") or []:
        if item.get("type") == "message":
            for block in item.get("content") or []:
                if block.get("type") == "output_text" and block.get("text"):
                    parts.append(str(block["text"]))
    return "\n".join(parts)


if __name__ == "__main__":
    agent_name = os.environ.get("FOUNDRY_AGENT_NAME", "pr-drafter")
    prompt = (
        "Draft a purchase request. Requester anna.berg@example.com at site STHLM-01 needs 35 pcs of "
        "STL-12MM by 2026-12-10, cost center CC-4100. Current stock: onHand=40, reserved=15."
    )
    print(f"Calling agent '{agent_name}' ...\n")
    response = ask_agent(agent_name, prompt)
    version = (response.get("agent_reference") or response.get("agent") or {}).get("version", "?")
    text = extract_text(response) or json.dumps(response, indent=2)
    print(f"Agent {agent_name} v{version} replied:\n{text}\n")

    try:
        payload = json.loads(text)
    except json.JSONDecodeError:
        raise SystemExit(
            "Not valid JSON yet. In Foundry, set Parameters > Text format > JSON Schema "
            "(paste purchase_request.schema.json), save the agent and run again."
        ) from None

    errors = validate_purchase_request(payload, {
        "X-Correlation-Id": "99999999-1111-4222-8333-444444444444",
        "X-Idempotency-Key": str(payload.get("requestId", "")),
    })
    if errors:
        print("Validation errors:")
        for error in errors:
            print(f"  - {error}")
        raise SystemExit("Fix the agent instructions or schema in Foundry, save, and run again.")
    quantity = payload["items"][0]["quantity"]
    print(f"Payload valid! It orders {quantity} pcs (the shortfall should be 10).")
