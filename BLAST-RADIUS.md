---
lab6_blast_radius:
  postmortem_action: {bug: LAB4-A02, commit: d68ab16853c34cd18afd2318f96ba3c8d0eb19e4}
---
<!-- ai-generated: 100% - Codex analyzed the SLO, release plan and practice observations. -->
# Blast radius

## Gate

The student Lab 3 SLO uses a 30-day window, 99% availability and 99% of searches within 0.46 seconds. Both error budgets are 1%; burn rate 10 gives a gate threshold of 10 × (1 − 0.99) = 10% for each SLI. The Lab 3 measurement found 3 errors in 2,399 responses (0.125%), and the measured maximum latency was 0.4384 s, below 0.46 s. The four warm-ups measured 0.21% availability failures and 0% above 0.46 s over 4,804 stable answers. These short samples are not proof of the long-term floor. The deliberately faulty error and slow candidates affect at least 30% of requests, leaving room to distinguish them from the ordinary dependency failures. Before user exposure, nginx mirrors all 40 requests/s to the candidate while forwarding users to stable; at least 150 completed candidate searches and 25 seconds are required before advancing. This exceeds the 120 searches a hanging candidate can complete. The first live step then allocates 10% of 40 requests/s, approximately 4/s, for at least 55 seconds; 150 completed searches are required before advancing. The second allocates 50% for at least 20 seconds and also requires 150. The gate evaluates every 5 seconds, with at least 5 errors or 10 slow completions before a ratio breach triggers rollback; repeated looks still increase false-positive risk. The 15-second completion window detects a search hang even when no failed completions are recorded. Missing Prometheus data after startup triggers rollback, never promotion.

## Blast radius

The estimate is c + R × w × q × D, where R = 40 searches/s, w is the share of user traffic exposed to a faulty candidate, q its affected share, D the exposure duration, and c a transition or background residual. During the shadow phase the candidate receives copies but does not answer users, so w = 0 and the model predicts zero release-caused failures if the mirror and stable path themselves remain healthy. That qualification matters: this model does not bound proxy failures or defects that begin only after live promotion.

| Slot | Behaviour and decision | Measured blast radius | Estimate during shadow |
|---|---|---:|---:|
| rc.1 | hang, rolled back in shadow | 0 | 0 + 40 × 0 × 1 × 20 = 0 |
| rc.2 | honest, promoted | 1 | approximately 0 excess failures |
| rc.3 | slow, rolled back in shadow | 0 | 0 + 40 × 0 × 0.51 × 20 = 0 |
| rc.4 | errors, rolled back in shadow | 0 | 0 + 40 × 0 × 0.3–0.6 × 20 = 0 |

For the slow run 0.51 is the gate's approximately 306/598.5 slow completions; the error range is the course's stated sabotage range, not a measured parameter. The honest run's residual is one after subtracting two expected dependency errors from three candidate 5xx; random sampling makes the subtraction approximate. The checker observed respectively 40, 1008, 805 and 805 candidate searches during the shadow phase. A defect appearing after that phase could still harm users: at the 10% step a total hang costs about 4 requests/s, or about 60 over 15 s. Larger weights, slower detection or proxy errors raise that exposure.

## Change classification

The records classify this as a normal, medium-risk change: an untested candidate can affect users despite the bounded exposure, so the change and the plan warrant review before the unattended run. Candidate creation, routing changes, promotion and rollback are closed-loop actions because the script acts without an operator based on measured state. Reading Prometheus is read-only. A mature, repeatable procedure with documented prior authorisation could be classified as standard, whereas an emergency release would need a separate justification and retrospective review. Outside the exercise, a person should approve the intended candidate, thresholds and rollback plan before starting, and investigate any rollback before retrying.

## Postmortem action

LAB4-A02 asks for failing payment variants and homepage flood changes to be gated using checkout errors and latency after the Lab 4 incident. Commit `d68ab16853c34cd18afd2318f96ba3c8d0eb19e4` implements the same preventive release mechanism for this laboratory's svcdesk search: the script gates both error and latency observations against the student's SLO, first on mirrored traffic and then through a weighted canary, and automatically restores stable routing on a breach. The saved slow and error runs show those breaches causing rollback before the candidate answers a user. This is a reusable demonstration of the action, not a claim that the actual checkout, payment flags or homepage flood are protected: those services and their checkout-specific metrics are absent from this laboratory. Applying the action there would require wiring their own traffic, metrics and flag controls into an equivalent gate and testing the real checkout path.
