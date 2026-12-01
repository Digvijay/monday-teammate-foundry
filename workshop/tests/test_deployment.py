"""ARM output compatibility observed during the live portal-path rehearsal."""

from pathlib import Path
import sys

import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "workshop" / "scripts"))
from deployment import deployment_values


def test_arm_cli_output_casing_is_normalized_to_environment_names():
    assert deployment_values({
        "azurE_SUBSCRIPTION_ID": {"type": "String", "value": "approved-subscription"},
        "foundrY_PROJECT_ENDPOINT": {"type": "String", "value": "https://example.invalid"},
        "workshoP_RESOURCE_IDS": {"type": "Array", "value": ["resource-id"]},
    }) == {
        "AZURE_SUBSCRIPTION_ID": "approved-subscription",
        "FOUNDRY_PROJECT_ENDPOINT": "https://example.invalid",
    }


def test_case_colliding_outputs_are_not_silently_overwritten():
    with pytest.raises(RuntimeError, match="Ambiguous"):
        deployment_values({"KEY": {"value": "one"}, "key": {"value": "two"}})
