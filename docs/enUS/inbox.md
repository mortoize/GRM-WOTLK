# Approving requests

REQUEST INBOX

Select Requests or use /grm requests. Select a row and review the request, current values and intended action before choosing Approve. A confirmation dialog protects against an accidental click.

The receiving officer is initially the owner. Mirrored pending requests use a deterministic owner tie-break. Other officers see the request, but only its current owner decides it. If that owner is offline, an authorized officer can take ownership and review the current values again.

A five-second propagation grace period reduces conflicting decisions. Equivalent requests within a five-minute window are coalesced. Requests are bounded to 300 records; old terminal records can be evicted to keep space for new work.

Changed source data causes an optimistic-concurrency failure. Review the new current values and use Review current baseline before approving again. A pending replica cannot overwrite a terminal decision.

Verification is separate from approval. Verify target, Verify mouseover or Verify /who proves the external sender exists; it does not itself add that player to the roster.

A native note is queued with the exact previous note as its precondition. If that note changes before the write, the write is cancelled. A request is only reported as native-note confirmed after readback. A timeout or interrupted reload is visibly marked for review, not silently replayed.

Internal rejection text is not automatically whispered back. Only a neutral outcome is sent to the requester. A network partition can still create competing human decisions; this is not a server-side transaction or a consensus service.
