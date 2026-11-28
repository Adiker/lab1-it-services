---
lab6_change:
  id: CHG-20261128T151037Z
  candidate: "itsmlab.local/lab6-candidate:059273a3d7f3"
  stable: "ghcr.io/swasik/svcdesk-v2-seeded:2.0.0"
  strategy: canary
  change_type: normal
  risk: medium
  rollback_plan: "Atomically return routing to the stable service at 100 percent; keep the stable instance serving while investigating."
  started: 2026-11-28T15:10:37Z
  finished: 2026-11-28T15:10:58Z
  outcome: rolled-back
  reason: "latency burn exceeded: 306 slow among 598.5 searches"
  actions:
    - {at: 2026-11-28T15:10:38Z, action: "start candidate in canary with zero user traffic", autonomy: closed-loop}
    - {at: 2026-11-28T15:10:38Z, action: "route stable traffic through shadow mirror", autonomy: closed-loop}
    - {at: 2026-11-28T15:10:58Z, action: "read Prometheus step count 657.4003, recent 598.5, errors 0, fast 292.5 at 1795878656", autonomy: read-only}
    - {at: 2026-11-28T15:10:58Z, action: "restore 100 percent stable routing: latency burn exceeded: 306 slow among 598.5 searches", autonomy: closed-loop}
---
# Change record

## Why this change type

This is a normal change: the automated procedure limits exposure and is exercised in practice, but a new candidate and its possible failures still warrant review before the unattended run. A mature, repeatedly proven procedure with prior authorisation could become standard; an urgent incident fix could be emergency, with retrospective review.

## Risk and what bounds it

Users can see errors, timeouts or slow results while routed to the candidate. At 40 requests/s and 10% weight, a complete hang costs roughly 4 requests/s until detected. A 15-second activity window, SLO-derived limits, a minimum sample and a deadline bound the exposure; the stable instance remains available for atomic rollback. The estimates do not bound unobserved business errors or a failure of both tracks.
