---
lab6_change:
  id: CHG-20261128T151152Z
  candidate: "itsmlab.local/lab6-candidate:a589f123bf94"
  stable: "ghcr.io/swasik/svcdesk-v2-seeded:2.0.0"
  strategy: canary
  change_type: normal
  risk: medium
  rollback_plan: "Atomically return routing to the stable service at 100 percent; keep the stable instance serving while investigating."
  started: 2026-11-28T15:11:52Z
  finished: 2026-11-28T15:12:13Z
  outcome: rolled-back
  reason: "availability burn exceeded: 249 errors among 601.5 searches"
  actions:
    - {at: 2026-11-28T15:11:53Z, action: "start candidate in canary with zero user traffic", autonomy: closed-loop}
    - {at: 2026-11-28T15:11:53Z, action: "route stable traffic through shadow mirror", autonomy: closed-loop}
    - {at: 2026-11-28T15:12:13Z, action: "read Prometheus step count 680.1702, recent 601.5, errors 249, fast 601.5 at 1795878731", autonomy: read-only}
    - {at: 2026-11-28T15:12:13Z, action: "restore 100 percent stable routing: availability burn exceeded: 249 errors among 601.5 searches", autonomy: closed-loop}
---
# Change record

## Why this change type

This is a normal change: the automated procedure limits exposure and is exercised in practice, but a new candidate and its possible failures still warrant review before the unattended run. A mature, repeatedly proven procedure with prior authorisation could become standard; an urgent incident fix could be emergency, with retrospective review.

## Risk and what bounds it

Users can see errors, timeouts or slow results while routed to the candidate. At 40 requests/s and 10% weight, a complete hang costs roughly 4 requests/s until detected. A 15-second activity window, SLO-derived limits, a minimum sample and a deadline bound the exposure; the stable instance remains available for atomic rollback. The estimates do not bound unobserved business errors or a failure of both tracks.
