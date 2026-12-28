# 3. Ticket scanning needs a connection

**Status:** accepted

## Context

Passengers can show a ticket offline, so it is natural to ask why drivers cannot scan one offline.

## Decision

Scanning always asks the server. Two phones without a connection could each accept the same ticket, because neither knows what the other has scanned. The server marks the ticket as used in the same call that accepts it.

When a scan cannot reach the server, the driver sees "Ticket not checked", never "Invalid ticket". The passenger may hold a perfectly good one.

## Alternatives

- **Download the passenger list and sync later.** Works for one driver per bus, but a screenshot of a ticket could still board twice when two people scan, and the conflict shows up only after departure.

## Consequences

- No signal means no scanning. The driver's passenger list does not work offline either.
