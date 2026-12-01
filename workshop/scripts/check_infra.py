"""Compile Bicep and optionally enforce parity with the published ARM artifact."""

from __future__ import annotations

import argparse
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write", action="store_true", help="Regenerate infra/azuredeploy.json.")
    args = parser.parse_args()
    root = Path(__file__).resolve().parents[2]
    az = shutil.which("az")
    if az is None:
        parser.error("Azure CLI with Bicep is required; this check does not install tools.")
    with tempfile.TemporaryDirectory(prefix="rescue-bicep-") as directory:
        output = Path(directory) / "compiled.json"
        result = subprocess.run(
            [az, "bicep", "build", "--file", str(root / "workshop" / "infra" / "main.bicep"), "--outfile", str(output)],
            text=True, capture_output=True, check=False,
        )
        if result.returncode:
            print(result.stderr, file=sys.stderr)
            return result.returncode
        if result.stderr.strip():
            print(result.stderr, file=sys.stderr)
        artifact = root / "workshop" / "infra" / "azuredeploy.json"
        compiled = json.loads(output.read_text(encoding="utf-8"))
        if args.write:
            artifact.write_text(json.dumps(compiled, indent=2) + "\n", encoding="utf-8")
            print("Regenerated infra/azuredeploy.json. No Azure operations performed.")
        elif not artifact.exists() or json.loads(artifact.read_text(encoding="utf-8")) != compiled:
            print("ARM artifact differs. Run python workshop/scripts/check_infra.py --write with the release Bicep version.", file=sys.stderr)
            return 1
        else:
            print("Bicep compiles and ARM artifact matches. Azure deployment NOT tested.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
