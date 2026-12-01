"""Rule checks for your Monday Teammate payloads and calculations."""

from __future__ import annotations

from datetime import date
import re
from typing import Any
import unittest
from uuid import UUID

VALID_HEADERS = {
    "X-Correlation-Id": "99999999-1111-4222-8333-444444444444",
    "X-Idempotency-Key": "11111111-2222-4333-8444-555555555555",
}


def is_uuid(value: Any) -> bool:
    if not isinstance(value, str):
        return False
    try:
        return str(UUID(value)) == value.lower()
    except ValueError:
        return False


def compute_shortfall(on_hand: int, reserved: int, requested_quantity: int) -> int:
    available = max(on_hand - reserved, 0)
    return max(requested_quantity - available, 0)


def validate_purchase_request(payload: Any, headers: dict[str, str] | None = None) -> list[str]:
    errors: list[str] = []
    headers_lower = {k.lower(): v for k, v in (headers or {}).items()}
    if not is_uuid(headers_lower.get("x-correlation-id")):
        errors.append("Missing or invalid X-Correlation-Id header (UUID required).")
    if not is_uuid(headers_lower.get("x-idempotency-key")):
        errors.append("Missing or invalid X-Idempotency-Key header (UUID required).")
    if not isinstance(payload, dict):
        return [*errors, "Request body must be a JSON object."]
    for field in ("requestId", "siteCode", "requestedBy", "costCenter", "items"):
        if not payload.get(field):
            errors.append(f"Missing required field: {field}.")
    if payload.get("requestId") and not is_uuid(payload["requestId"]):
        errors.append("requestId must be a valid UUID.")
    if payload.get("costCenter") and not re.fullmatch(r"CC-\d{4}", str(payload["costCenter"])):
        errors.append("costCenter must match pattern CC-0000.")
    for idx, item in enumerate(payload.get("items") or []):
        qty = item.get("quantity")
        if not isinstance(qty, int) or isinstance(qty, bool) or qty < 1:
            errors.append(f"items[{idx}].quantity must be a positive integer.")
        try:
            date.fromisoformat(str(item.get("neededBy")))
        except ValueError:
            errors.append(f"items[{idx}].neededBy must be an ISO date (YYYY-MM-DD).")
    return errors


class TeammateRuleChecks(unittest.TestCase):
    def test_sufficient_stock_needs_no_purchase_request(self) -> None:
        self.assertEqual(compute_shortfall(on_hand=40, reserved=15, requested_quantity=20), 0)

    def test_shortfall_orders_only_missing_units(self) -> None:
        self.assertEqual(compute_shortfall(on_hand=40, reserved=15, requested_quantity=60), 35)

    def test_valid_purchase_request_passes(self) -> None:
        payload = {
            "requestId": "11111111-2222-4333-8444-555555555555",
            "siteCode": "STHLM-01",
            "requestedBy": "anna.berg@example.com",
            "costCenter": "CC-4100",
            "items": [{"sku": "STL-12MM", "quantity": 10, "neededBy": "2026-12-10"}],
        }
        self.assertEqual(validate_purchase_request(payload, VALID_HEADERS), [])

    def test_missing_cost_center_and_bad_date_are_rejected(self) -> None:
        payload = {
            "requestId": "11111111-2222-4333-8444-555555555555",
            "siteCode": "STHLM-01",
            "requestedBy": "anna.berg@example.com",
            "items": [{"sku": "STL-12MM", "quantity": 10, "neededBy": "next Friday"}],
        }
        errors = validate_purchase_request(payload, VALID_HEADERS)
        self.assertTrue(any("costCenter" in err for err in errors))
        self.assertTrue(any("neededBy" in err for err in errors))

    # Challenge 05: add at least two of your own edge cases below!


if __name__ == "__main__":
    unittest.main(verbosity=2)
