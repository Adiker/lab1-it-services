---
lab6_change:
  id: CHG-20261128T174650Z
  candidate: "itsmlab.local/lab6-candidate:b4cb2f9c1386"
  stable: "ghcr.io/swasik/svcdesk-v2-seeded:2.0.0"
  strategy: canary
  change_type: normal
  risk: medium
  rollback_plan: "Atomically return routing to the stable service at 100 percent; keep the stable instance serving while investigating."
  started: 2026-11-28T17:46:50Z
  finished: 2026-11-28T17:47:11Z
  outcome: rolled-back
  reason: "availability burn exceeded: 262.5 errors among 597 searches"
  actions:
    - {at: 2026-11-28T17:46:51Z, action: "start candidate in canary with zero user traffic", autonomy: closed-loop}
    - {at: 2026-11-28T17:46:51Z, action: "route stable traffic through shadow mirror", autonomy: closed-loop}
    - {at: 2026-11-28T17:47:11Z, action: "read Prometheus step count 676.5999999999999, recent 597, errors 262.5, fast 597 at 1795888029", autonomy: read-only}
    - {at: 2026-11-28T17:47:11Z, action: "restore 100 percent stable routing: availability burn exceeded: 262.5 errors among 597 searches", autonomy: closed-loop}
---
# Change record

## Why this change type

This is a normal change: the automated procedure limits exposure and is exercised in practice, but a new candidate and its possible failures still warrant review before the unattended run. A mature, repeatedly proven procedure with prior authorisation could become standard; an urgent incident fix could be emergency, with retrospective review.

## Risk and what bounds it

The mirror first sends users to stable and copies their searches to the candidate, discarding its replies. Bad candidates detected there need not affect users. If a failure appears later at 10% canary weight, a complete hang costs about 4 requests/s until detected. A 15-second activity window, SLO-derived limits, a minimum sample and a deadline bound the exposure; the stable instance remains available for atomic rollback. The estimates do not bound unobserved business errors or a failure of both tracks.
