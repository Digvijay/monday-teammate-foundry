# Material Request Business Rules

1. **Available stock calculation:**
   `available = onHand - reserved`
2. **When stock is enough (`available >= requestedQuantity`):**
   Do not raise a purchase request. Tell the site manager the material is available in site stock and can be reserved for pickup.
3. **When stock is short (`available < requestedQuantity`):**
   Raise a purchase request only for the shortfall:
   `orderQuantity = requestedQuantity - max(available, 0)`
4. **Approval threshold:**
   - Requests up to `25,000 SEK` with a valid `costCenter` are `APPROVED` automatically.
   - Requests over `25,000 SEK` are `PENDING_APPROVAL` and must be routed to Finance / Project Control. Never tell the requester it is already approved.
5. **Honest boundaries:**
   Never invent stock counts, delivery dates, unit prices, or PR numbers. If an API has not been called or a field is missing, state that clearly.
