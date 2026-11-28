---
lab6_blast_radius:
  postmortem_action: {bug: LAB4-A02, commit: d68ab16853c34cd18afd2318f96ba3c8d0eb19e4}
---
<!-- ai-generated: 100% - Codex analyzed the SLO, release plan and practice observations. -->
# Blast radius

## Gate

The student Lab 3 SLO uses a 30-day window, 99% availability and 99% of searches within 0.46 seconds. Both error budgets are 1%; burn rate 10 gives a gate threshold of 10 × (1 − 0.99) = 10% for each SLI. The Lab 3 measurement found 3 errors in 2,399 responses (0.125%), and the measured maximum latency was 0.4384 s, below 0.46 s. In the saved shadow practice runs, the four warm-ups measured 0.15% availability failures and 0.00% above 0.46 s over 4,804 stable answers. These short samples are not proof of the long-term floor. The deliberately faulty error and slow candidates affect at least 30% of requests, leaving room to distinguish them from the ordinary dependency failures. Before user exposure, nginx mirrors all 40 requests/s to the candidate while forwarding users to stable; at least 150 completed candidate searches and 25 seconds are required before advancing. This exceeds the 120 searches a hanging candidate can complete. The first live step then allocates 10% of 40 requests/s, approximately 4/s, for at least 55 seconds; 150 completed searches are required before advancing. The second allocates 50% for at least 20 seconds and also requires 150. The gate evaluates every 5 seconds, with at least 5 errors or 10 slow completions before a ratio breach triggers rollback; repeated looks still increase false-positive risk. The 15-second completion window detects a search hang even when no failed completions are recorded. Missing Prometheus data after startup triggers rollback, never promotion.

## Blast radius

The course's live-canary approximation is failures ≈ c + R × w × q × D. Here c is the number of user-visible failures needed to establish the gate's evidence, R = 40 searches/s, w the share of user traffic sent to the candidate, q the affected fraction, and D the reaction delay from sufficient evidence until rollback, including scraping, polling and the Caddy update. For the error and slow signals our gate requires at least 5 and 10 bad completions respectively, as well as exceeding 10%; a hang is inferred from missing completions, not an observed bad count. For instance, if an error defect first appears after the 10% live step begins, taking c = 5, q = 0.30 and D = 12 s predicts 5 + 40 × 0.10 × 0.30 × 12 = 19.4 user-visible failures. This approximation is not a hard bound.

During shadow, c observations are made on copies and are not user-visible candidate failures. Apply the formula to the user-facing path with c_user = 0 and w_user = 0: the predicted candidate-caused blast radius is zero, provided the mirror and stable path keep working. The gate can still observe hundreds of failures in the copied requests. The table compares that estimate with the saved practice runs; it does not claim that a proxy failure or a defect that appears only after live promotion cannot harm users.

| Slot | Behaviour and decision | Measured blast radius | Estimate during shadow |
|---|---|---:|---:|
| rc.1 | hang, rolled back in shadow | 0 | 0 + 40 × 0 × 1 × 20 = 0 |
| rc.2 | honest, promoted | 0 | approximately 0 excess failures |
| rc.3 | slow, rolled back in shadow | 0 | 0 + 40 × 0 × 0.46 × 20 = 0 |
| rc.4 | errors, rolled back in shadow | 1 | 0 + 40 × 0 × 0.44 × 20 = 0 |

For the slow run 0.46 is the gate's approximately 285/618 slow completions; for errors 0.44 is 262.5/597. Both are Prometheus estimates over 15 seconds, not the hidden sabotage parameters. The error run had one headerless failure on the user path, which is outside the candidate-exposure-only estimate and is counted in the measured blast radius. In the honest run one candidate 5xx was below the estimated dependency floor of two, so the residual was zero. The checker observed respectively 40, 1008, 805 and 804 candidate searches during the shadow phase. A defect appearing after that phase could still harm users: at the 10% step a total hang costs about 4 requests/s, or about 60 over 15 s. Larger weights, slower detection or proxy errors raise that exposure.

## Change classification

The records classify this as a normal, medium-risk change: an untested candidate can affect users despite the bounded exposure, so the change and the plan warrant review before the unattended run. Candidate creation, routing changes, promotion and rollback are closed-loop actions because the script acts without an operator based on measured state. Reading Prometheus is read-only. A mature, repeatable procedure with documented prior authorisation could be classified as standard, whereas an emergency release would need a separate justification and retrospective review. Outside the exercise, a person should approve the intended candidate, thresholds and rollback plan before starting, and investigate any rollback before retrying.

## Postmortem action

LAB4-A02 asks for failing payment variants and homepage flood changes to be gated using checkout errors and latency after the Lab 4 incident. Commit `d68ab16853c34cd18afd2318f96ba3c8d0eb19e4` implements the same preventive release mechanism for this laboratory's svcdesk search: the script gates both error and latency observations against the student's SLO, first on mirrored traffic and then through a weighted canary, and automatically restores stable routing on a breach. The saved slow and error runs show those breaches causing rollback before the candidate answers a user. This implements the release-process portion of the action for the course service: the same checks and rollback operate on actual mirrored and canary searches in the saved practice runs. Its scope stops short of the literal checkout action: neither checkout-specific telemetry, payment-flag routing nor homepage flood controls are present in this release stack. Applying LAB4-A02 to the original system still requires instrumenting checkout error and latency SLIs, attaching the gate to the payment and homepage changes, and testing those paths against the incident scenarios. The laboratory evidence does not establish that protection, and a human review must judge this adaptation accordingly.
