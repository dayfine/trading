---
name: Experiment proposal
about: Propose one backtest experiment for the cloud runner. Written to be filled in by an agent. Rules in dev/rules/experiment-proposals.md.
title: "experiment: <label> -- <one-line question>"
labels: kind/research, experiment/proposed, needs-triage
---

<!-- One experiment per issue. Keep every heading and every key. Replace each <...>. Before posting, run
sh dev/scripts/experiment_proposal_check.sh <file> and fix every FAIL line. No prices or per-trade results: this issue is
public. -->

```proposal
label: <short-slug, e.g. cap-40>
route: <config-arm | kit | needs-build>
override: <((screening_config ((max_buy_candidates 40)))) -- one field per line; repeat the key for more fields>
baseline: record
universe: top-3000-pit
window: 2000-01-01..2026-06-26
seeds: 5
rule: <lane-flag | gain | no-harm>
dial: <which item under "The dials" in .claude/rules/weinstein-faithful-core.md, or input-fix>
book: <docs/design/weinstein-book-reference.md section, e.g. §4.6>
prior: <repo path of the closest earlier record; repeat the key for more>
```

## Question

<!-- One sentence: what does the strategy do differently, and what do we decide with the answer? -->

## Mechanism

<!-- Cause and effect: which decisions change (entries, stops, exits, the macro gate), on what kind of week, and why that
should change end value or drawdown. The return comes from a few very large winners: say what this does to them. -->

## Evidence that it can matter

<!-- Show that the setting binds: how many decisions or Fridays it would change, and the command or artifact that says so.
A setting that changes no trades wastes the run. Write "not measured" if so. -->

## Prior art

<!-- What the closest records in dev/experiments/_ledger/ and dev/experiments/ found, and what this run adds. If one of
them closed this lever, say what is different now. List the search terms you used. -->

## Prediction

<!-- Fixed before the run: the expected sign and rough size, and the result that would prove the mechanism wrong. -->

## Known limits

<!-- What the run cannot show, and the most likely way to misread it. -->

## Done when

- [merge] <the queue row or run kit is on main; for needs-build, first the default-off flag and its tests>
- [after-merge] <the results PR applies the rule above and adds a ledger entry>
