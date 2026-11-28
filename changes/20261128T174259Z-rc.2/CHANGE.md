---
lab6_change:
  id: CHG-20261128T174259Z
  candidate: "itsmlab.local/lab6-candidate:d52c8da7f3ae"
  stable: "ghcr.io/swasik/svcdesk-v2-seeded:2.0.0"
  strategy: canary
  change_type: normal
  risk: medium
  rollback_plan: "Atomically return routing to the stable service at 100 percent; keep the stable instance serving while investigating."
  started: 2026-11-28T17:42:59Z
  finished: 2026-11-28T17:44:42Z
  outcome: promoted
  reason: "all canary steps met SLO burn limits and minimum evidence"
  actions:
    - {at: 2026-11-28T17:43:00Z, action: "start candidate in canary with zero user traffic", autonomy: closed-loop}
    - {at: 2026-11-28T17:43:00Z, action: "route stable traffic through shadow mirror", autonomy: closed-loop}
    - {at: 2026-11-28T17:43:21Z, action: "read Prometheus step count 678.8666666666667, recent 601.5, errors 0, fast 601.5 at 1795887799", autonomy: read-only}
    - {at: 2026-11-28T17:43:26Z, action: "read Prometheus step count 878.9000000000001, recent 601.5, errors 0, fast 601.5 at 1795887804", autonomy: read-only}
    - {at: 2026-11-28T17:43:26Z, action: "set canary weight to 10 percent", autonomy: closed-loop}
    - {at: 2026-11-28T17:43:46Z, action: "read Prometheus step count 68, recent 60, errors 0, fast 60 at 1795887824", autonomy: read-only}
    - {at: 2026-11-28T17:43:51Z, action: "read Prometheus step count 88, recent 60, errors 0, fast 60 at 1795887829", autonomy: read-only}
    - {at: 2026-11-28T17:43:56Z, action: "read Prometheus step count 108, recent 60, errors 0, fast 60 at 1795887834", autonomy: read-only}
    - {at: 2026-11-28T17:44:01Z, action: "read Prometheus step count 128, recent 60, errors 0, fast 60 at 1795887839", autonomy: read-only}
    - {at: 2026-11-28T17:44:06Z, action: "read Prometheus step count 148, recent 60, errors 0, fast 60 at 1795887844", autonomy: read-only}
    - {at: 2026-11-28T17:44:11Z, action: "read Prometheus step count 168, recent 60, errors 0, fast 60 at 1795887849", autonomy: read-only}
    - {at: 2026-11-28T17:44:16Z, action: "read Prometheus step count 188, recent 60, errors 0, fast 60 at 1795887854", autonomy: read-only}
    - {at: 2026-11-28T17:44:21Z, action: "read Prometheus step count 208, recent 60, errors 0, fast 60 at 1795887859", autonomy: read-only}
    - {at: 2026-11-28T17:44:21Z, action: "set canary weight to 50 percent", autonomy: closed-loop}
    - {at: 2026-11-28T17:44:42Z, action: "read Prometheus step count 340, recent 300, errors 1.5, fast 300 at 1795887879", autonomy: read-only}
    - {at: 2026-11-28T17:44:42Z, action: "promote candidate to 100 percent of traffic", autonomy: closed-loop}
---
# Change record

## Why this change type

This is a normal change: the automated procedure limits exposure and is exercised in practice, but a new candidate and its possible failures still warrant review before the unattended run. A mature, repeatedly proven procedure with prior authorisation could become standard; an urgent incident fix could be emergency, with retrospective review.

## Risk and what bounds it

The mirror first sends users to stable and copies their searches to the candidate, discarding its replies. Bad candidates detected there need not affect users. If a failure appears later at 10% canary weight, a complete hang costs about 4 requests/s until detected. A 15-second activity window, SLO-derived limits, a minimum sample and a deadline bound the exposure; the stable instance remains available for atomic rollback. The estimates do not bound unobserved business errors or a failure of both tracks.
