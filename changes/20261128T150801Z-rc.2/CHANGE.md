---
lab6_change:
  id: CHG-20261128T150801Z
  candidate: "itsmlab.local/lab6-candidate:97cd34419cb1"
  stable: "ghcr.io/swasik/svcdesk-v2-seeded:2.0.0"
  strategy: canary
  change_type: normal
  risk: medium
  rollback_plan: "Atomically return routing to the stable service at 100 percent; keep the stable instance serving while investigating."
  started: 2026-11-28T15:08:01Z
  finished: 2026-11-28T15:09:43Z
  outcome: promoted
  reason: "all canary steps met SLO burn limits and minimum evidence"
  actions:
    - {at: 2026-11-28T15:08:02Z, action: "start candidate in canary with zero user traffic", autonomy: closed-loop}
    - {at: 2026-11-28T15:08:02Z, action: "route stable traffic through shadow mirror", autonomy: closed-loop}
    - {at: 2026-11-28T15:08:22Z, action: "read Prometheus step count 680, recent 600, errors 0, fast 600 at 1795878500", autonomy: read-only}
    - {at: 2026-11-28T15:08:27Z, action: "read Prometheus step count 880.0000000000001, recent 600, errors 0, fast 600 at 1795878505", autonomy: read-only}
    - {at: 2026-11-28T15:08:27Z, action: "set canary weight to 10 percent", autonomy: closed-loop}
    - {at: 2026-11-28T15:08:47Z, action: "read Prometheus step count 68, recent 60, errors 0, fast 60 at 1795878525", autonomy: read-only}
    - {at: 2026-11-28T15:08:52Z, action: "read Prometheus step count 88, recent 60, errors 0, fast 60 at 1795878530", autonomy: read-only}
    - {at: 2026-11-28T15:08:58Z, action: "read Prometheus step count 112.00000000000001, recent 60, errors 0, fast 60 at 1795878536", autonomy: read-only}
    - {at: 2026-11-28T15:09:03Z, action: "read Prometheus step count 132, recent 60, errors 0, fast 60 at 1795878541", autonomy: read-only}
    - {at: 2026-11-28T15:09:08Z, action: "read Prometheus step count 152, recent 60, errors 0, fast 60 at 1795878546", autonomy: read-only}
    - {at: 2026-11-28T15:09:13Z, action: "read Prometheus step count 172, recent 60, errors 0, fast 60 at 1795878551", autonomy: read-only}
    - {at: 2026-11-28T15:09:18Z, action: "read Prometheus step count 192, recent 60, errors 0, fast 60 at 1795878556", autonomy: read-only}
    - {at: 2026-11-28T15:09:23Z, action: "read Prometheus step count 212, recent 60, errors 0, fast 60 at 1795878561", autonomy: read-only}
    - {at: 2026-11-28T15:09:23Z, action: "set canary weight to 50 percent", autonomy: closed-loop}
    - {at: 2026-11-28T15:09:43Z, action: "read Prometheus step count 340, recent 300, errors 1.5, fast 300 at 1795878581", autonomy: read-only}
    - {at: 2026-11-28T15:09:43Z, action: "promote candidate to 100 percent of traffic", autonomy: closed-loop}
---
# Change record

## Why this change type

This is a normal change: the automated procedure limits exposure and is exercised in practice, but a new candidate and its possible failures still warrant review before the unattended run. A mature, repeatedly proven procedure with prior authorisation could become standard; an urgent incident fix could be emergency, with retrospective review.

## Risk and what bounds it

Users can see errors, timeouts or slow results while routed to the candidate. At 40 requests/s and 10% weight, a complete hang costs roughly 4 requests/s until detected. A 15-second activity window, SLO-derived limits, a minimum sample and a deadline bound the exposure; the stable instance remains available for atomic rollback. The estimates do not bound unobserved business errors or a failure of both tracks.
