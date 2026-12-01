"""Live Materials & Procurement API deployed by `azd up` for the Monday Teammate hackathon."""

from __future__ import annotations

from datetime import date
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import json
import os
import re
from typing import Any
from urllib.parse import parse_qs, urlparse
from uuid import UUID

STOCK: dict[tuple[str, str], dict[str, Any]] = {
    ("STL-12MM", "STHLM-01"): {
        "sku": "STL-12MM",
        "siteCode": "STHLM-01",
        "onHand": 40,
        "reserved": 15,
        "unit": "pcs",
        "reorderPoint": 20,
        "unitPriceSek": 450,
    },
    ("CEM-25KG", "STHLM-01"): {
        "sku": "CEM-25KG",
        "siteCode": "STHLM-01",
        "onHand": 120,
        "reserved": 20,
        "unit": "bags",
        "reorderPoint": 30,
        "unitPriceSek": 95,
    },
    ("TIM-45X95", "GBG-02"): {
        "sku": "TIM-45X95",
        "siteCode": "GBG-02",
        "onHand": 10,
        "reserved": 10,
        "unit": "pcs",
        "reorderPoint": 25,
        "unitPriceSek": 180,
    },
}

SEEN_REQUESTS: dict[str, dict[str, Any]] = {}


def is_uuid(value: Any) -> bool:
    if not isinstance(value, str):
        return False
    try:
        return str(UUID(value)) == value.lower()
    except ValueError:
        return False


def validate_purchase_request(payload: Any, headers: dict[str, str]) -> list[str]:
    errors: list[str] = []
    h = {k.lower(): v for k, v in headers.items()}
    if not is_uuid(h.get("x-correlation-id")):
        errors.append("Missing or invalid X-Correlation-Id header (UUID required).")
    if not is_uuid(h.get("x-idempotency-key")):
        errors.append("Missing or invalid X-Idempotency-Key header (UUID required).")
    if not isinstance(payload, dict):
        return [*errors, "Request body must be a JSON object."]
    for field in ("requestId", "siteCode", "requestedBy", "costCenter", "items"):
        if not payload.get(field):
            errors.append(f"Missing required field: {field}.")
    if payload.get("requestId") and not is_uuid(payload["requestId"]):
        errors.append("requestId must be a valid UUID.")
    if h.get("x-idempotency-key") and payload.get("requestId") and h["x-idempotency-key"] != payload["requestId"]:
        errors.append("X-Idempotency-Key must match requestId.")
    if payload.get("costCenter") and not re.fullmatch(r"CC-\d{4}", str(payload["costCenter"])):
        errors.append("costCenter must match pattern CC-0000.")
    items = payload.get("items")
    if isinstance(items, list) and items:
        for idx, item in enumerate(items):
            if not isinstance(item, dict):
                errors.append(f"items[{idx}] must be an object.")
                continue
            if not item.get("sku"):
                errors.append(f"items[{idx}].sku is required.")
            qty = item.get("quantity")
            if not isinstance(qty, int) or isinstance(qty, bool) or qty < 1:
                errors.append(f"items[{idx}].quantity must be a positive integer.")
            try:
                date.fromisoformat(str(item.get("neededBy")))
            except ValueError:
                errors.append(f"items[{idx}].neededBy must be an ISO date (YYYY-MM-DD).")
    else:
        errors.append("items must be a non-empty array.")
    return errors


def openapi_spec(base_url: str) -> dict[str, Any]:
    return {
        "openapi": "3.0.3",
        "info": {"title": "Site Materials & Procurement APIs", "version": "1.0"},
        "servers": [{"url": base_url}],
        "paths": {
            "/v1/stock/{sku}": {
                "get": {
                    "operationId": "getStock",
                    "summary": "Check current stock for a material SKU at a site",
                    "parameters": [
                        {"name": "sku", "in": "path", "required": True, "schema": {"type": "string"}},
                        {"name": "siteCode", "in": "query", "required": True, "schema": {"type": "string"}},
                        {"name": "X-Correlation-Id", "in": "header", "required": True, "description": "Lowercase UUID v4", "schema": {"type": "string", "format": "uuid"}},
                    ],
                    "responses": {"200": {"description": "Current stock levels"}, "404": {"description": "Not found"}},
                }
            },
            "/v1/purchase-requests": {
                "post": {
                    "operationId": "createPurchaseRequest",
                    "summary": "Raise a purchase request for missing materials",
                    "parameters": [
                        {"name": "X-Idempotency-Key", "in": "header", "required": True, "description": "Lowercase UUID v4 matching requestId", "schema": {"type": "string", "format": "uuid"}},
                        {"name": "X-Correlation-Id", "in": "header", "required": True, "description": "Lowercase UUID v4", "schema": {"type": "string", "format": "uuid"}},
                    ],
                    "requestBody": {
                        "required": True,
                        "content": {
                            "application/json": {
                                "schema": {
                                    "type": "object",
                                    "required": ["requestId", "siteCode", "requestedBy", "costCenter", "items"],
                                    "properties": {
                                        "requestId": {"type": "string"},
                                        "siteCode": {"type": "string"},
                                        "requestedBy": {"type": "string"},
                                        "costCenter": {"type": "string"},
                                        "items": {
                                            "type": "array",
                                            "items": {
                                                "type": "object",
                                                "required": ["sku", "quantity", "neededBy"],
                                                "properties": {
                                                    "sku": {"type": "string"},
                                                    "quantity": {"type": "integer"},
                                                    "neededBy": {"type": "string"},
                                                },
                                            },
                                        },
                                    },
                                }
                            }
                        },
                    },
                    "responses": {"201": {"description": "Created"}, "409": {"description": "Duplicate"}, "422": {"description": "Validation error"}},
                }
            },
        },
    }


class Handler(BaseHTTPRequestHandler):
    def _send(self, status: int, body: dict[str, Any]) -> None:
        raw = json.dumps(body, indent=2).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(raw)))
        self.end_headers()
        self.wfile.write(raw)

    def do_GET(self) -> None:
        parsed = urlparse(self.path)
        if parsed.path == "/health":
            self._send(200, {"status": "ok"})
            return
        if parsed.path == "/openapi.json":
            host = self.headers.get("Host", "localhost:8000")
            proto = self.headers.get("X-Forwarded-Proto", "https" if "azurewebsites.net" in host else "http")
            self._send(200, openapi_spec(f"{proto}://{host}"))
            return
        if parsed.path.startswith("/v1/stock/"):
            if not is_uuid(self.headers.get("X-Correlation-Id")):
                self._send(422, {"error": "Missing or invalid X-Correlation-Id header (UUID required)."})
                return
            sku = parsed.path.removeprefix("/v1/stock/").strip("/")
            site = parse_qs(parsed.query).get("siteCode", [""])[0]
            record = STOCK.get((sku, site))
            if not record:
                self._send(404, {"error": f"No stock record for sku={sku!r}, siteCode={site!r}."})
                return
            self._send(200, {k: v for k, v in record.items() if k != "unitPriceSek"})
            return
        self._send(404, {"error": "Unknown route."})

    def do_POST(self) -> None:
        if self.path != "/v1/purchase-requests":
            self._send(404, {"error": "Unknown route."})
            return
        length = int(self.headers.get("Content-Length", "0"))
        try:
            payload = json.loads(self.rfile.read(length).decode("utf-8"))
        except json.JSONDecodeError:
            self._send(422, {"error": "Invalid JSON body."})
            return
        errors = validate_purchase_request(payload, dict(self.headers.items()))
        if errors:
            self._send(422, {"error": "Validation failed", "details": errors})
            return
        idem = self.headers["X-Idempotency-Key"]
        if idem in SEEN_REQUESTS:
            self._send(409, {"error": "Duplicate X-Idempotency-Key", "existing": SEEN_REQUESTS[idem]})
            return
        total = sum(
            item["quantity"] * STOCK.get((item["sku"], payload["siteCode"]), {}).get("unitPriceSek", 500)
            for item in payload["items"]
        )
        status = "PENDING_APPROVAL" if total > 25000 else "APPROVED"
        approver = "finance-control@example.com" if status == "PENDING_APPROVAL" else "auto-policy"
        result = {
            "prNumber": f"PR-2026-{len(SEEN_REQUESTS) + 101:04d}",
            "status": status,
            "approver": approver,
            "estimatedTotalSek": total,
        }
        SEEN_REQUESTS[idem] = result
        self._send(201, result)


def main() -> None:
    port = int(os.environ.get("PORT", "8000"))
    server = ThreadingHTTPServer(("0.0.0.0", port), Handler)
    print(f"Materials API listening on 0.0.0.0:{port}")
    server.serve_forever()


if __name__ == "__main__":
    main()
