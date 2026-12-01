# Site Materials & Procurement API (OpenAPI 3.0)

Two endpoints: `GET /v1/stock/{sku}` checks stock at a site, and
`POST /v1/purchase-requests` raises a purchase request for missing materials.
Both require an `X-Correlation-Id` UUID header. Purchase requests also require
an `X-Idempotency-Key` UUID header that matches `requestId`.

The live, machine-readable spec is served by your deployed API at
`<MATERIALS_API_URL>/openapi.json`. This copy is for reading and for your
agent's knowledge.

```yaml
openapi: 3.0.3
info:
  title: Site Materials & Procurement APIs
  version: "1.0"
  description: Internal APIs for checking site inventory and raising purchase requests.
servers:
  - url: https://api.example.invalid/materials
    description: Materials and Procurement API (example base URL)
paths:
  /v1/stock/{sku}:
    get:
      operationId: getStock
      summary: Check current stock for a material SKU at a site
      parameters:
        - name: sku
          in: path
          required: true
          schema:
            type: string
            example: STL-12MM
        - name: siteCode
          in: query
          required: true
          schema:
            type: string
            example: STHLM-01
        - name: X-Correlation-Id
          in: header
          required: true
          schema:
            type: string
            format: uuid
      responses:
        "200":
          description: Current stock levels
          content:
            application/json:
              schema:
                type: object
                required: [sku, siteCode, onHand, reserved, unit, reorderPoint]
                properties:
                  sku: { type: string }
                  siteCode: { type: string }
                  onHand: { type: integer, minimum: 0 }
                  reserved: { type: integer, minimum: 0 }
                  unit: { type: string, example: pcs }
                  reorderPoint: { type: integer, minimum: 0 }
        "404":
          description: SKU or site not found
  /v1/purchase-requests:
    post:
      operationId: createPurchaseRequest
      summary: Raise a purchase request for missing materials
      parameters:
        - name: X-Idempotency-Key
          in: header
          required: true
          schema:
            type: string
            format: uuid
        - name: X-Correlation-Id
          in: header
          required: true
          schema:
            type: string
            format: uuid
      requestBody:
        required: true
        content:
          application/json:
            schema:
              type: object
              required: [requestId, siteCode, requestedBy, costCenter, items]
              properties:
                requestId: { type: string, format: uuid }
                siteCode: { type: string, example: STHLM-01 }
                requestedBy: { type: string, example: site.manager@example.com }
                costCenter: { type: string, example: CC-4100 }
                items:
                  type: array
                  minItems: 1
                  items:
                    type: object
                    required: [sku, quantity, neededBy]
                    properties:
                      sku: { type: string }
                      quantity: { type: integer, minimum: 1 }
                      neededBy: { type: string, format: date }
      responses:
        "201":
          description: Purchase request created
          content:
            application/json:
              schema:
                type: object
                required: [prNumber, status, approver, estimatedTotalSek]
                properties:
                  prNumber: { type: string, example: PR-2026-0104 }
                  status: { type: string, enum: [APPROVED, PENDING_APPROVAL] }
                  approver: { type: string }
                  estimatedTotalSek: { type: number }
        "409":
          description: Duplicate X-Idempotency-Key or requestId
        "422":
          description: Validation or business-rule error
        "503":
          description: Downstream procurement service temporarily unavailable
```
