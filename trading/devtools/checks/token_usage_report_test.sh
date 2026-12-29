#!/bin/sh
# token_usage_report_test.sh -- fixture-driven regression test for
# dev/scripts/token_usage_report.sh (issue #2922, item 1).
#
# HERMETIC BY CONSTRUCTION. Every invocation passes an explicit
# `--projects-dir` pointing into
# `trading/devtools/checks/fixtures/token_usage/`; the real `~/.claude/projects`
# tree is never read. That tree is per-machine local state -- it does not exist
# on a CI runner, and where it does exist it is different on every run, so a
# test that touched it would be both non-reproducible and vacuous.
#
# WHY THESE ASSERTIONS AND NOT OTHERS
# -----------------------------------
# Each one pins a way the report could silently produce a wrong number that
# still LOOKS like a report. Cheerful-zero and double-counting are the two
# failure shapes that matter here, because nobody re-derives a token figure by
# hand to check it -- that is the entire reason this script exists.
#
#   1-4   message.id DEDUP. The transcript writes ONE RECORD PER CONTENT BLOCK,
#         each carrying the SAME `usage` object. `agent-a1.jsonl` contains
#         THREE assistant records but only TWO distinct message ids: msg_a1
#         appears twice (text block + tool_use block) with identical usage.
#         Without the dedup every one of its four token classes reads ~1.7x
#         high. This is not hypothetical -- it is the correction the 09-08
#         hand audit had to publish against itself ("absolute figures above
#         are ~2x too high").
#   5-7   AGENT-TYPE ATTRIBUTION and its precedence. a1 has BOTH a sibling
#         meta.json (`qc-behavioral`) and a launching Agent tool_use in the
#         parent transcript (`qc-structural`) -- deliberately DIFFERENT, so
#         the assertion pins which one wins (the meta, being the per-agent
#         record) rather than passing under either. b2 has no meta.json at
#         all and must fall back to the parent-transcript join. c3 has
#         neither and must read `unknown`, never an invented type.
#   8-10  RESUME accounting. b2's transcript carries a second externally
#         injected prompt (the "please continue" nudge after a stall). That
#         must increment `resumes` on the EXISTING row, never add a row --
#         a resumed agent keeps writing to the same transcript file, so
#         counting it as a new dispatch would both inflate the dispatch count
#         and hide the replay cost this column exists to expose.
#   11-13 OUTCOME classification, including `stalled` for a transcript that
#         ends mid tool-loop (c3).
#   14-16 CONTEXT HISTOGRAM -- the /compact-threshold question (default 250k,
#         --context-threshold overrides; #2946). Fixture context
#         sizes are 45001 / 161001 / 251001, one per bucket, so a bucket
#         boundary error shows up as a specific bucket, not as a vague total.
#   17-20 LOUD FAILURE on absent / empty / malformed input. A missing dir, a
#         dir with no transcripts, and a mid-file parse error must each exit
#         non-zero with a distinct code. "Could not measure" reported as
#         "measured zero" is the single most dangerous output this script
#         could produce.
#   21-22 PARTIAL TRAILING LINE is tolerated with a WARNING (a live session is
#         routinely caught mid-write) and the valid prefix is still counted.
#   23-26 ARGUMENT VALIDATION.
#   27-29 JSON output shape -- the keys item 3 of #2922 will need to write
#         dev/budget/local-<date>.json.
#   30-31 WINDOW FILTERING, including that the agent-type join still works for
#         a row whose parent session record is OUTSIDE the window (the index
#         is built before filtering).
#   32-37 TOTALS BY VALUE. Asserting only that the `totals` KEY EXISTS is the
#         cheerful-zero hole in its purest form: every aggregate could read 0,
#         or silently drop a whole token class, and the report still has the
#         right shape. On this fixture, dropping `cache_read` from
#         `subagent_tokens` turns 4491 into 891 (5x) and `main_tokens`
#         457063 into 7063 (65x) -- both are the figures the report prints
#         LAST and LARGEST, i.e. the ones a reader quotes. Each total is
#         pinned to a value that differs under each of its terms being lost.
#   38-42 PER-ROW FIELDS the earlier blocks do not reach: `input_tokens`
#         (pinned by value, so a zeroed column is caught), `ref` parsed from
#         the description AND its empty case (a `ref` must never be invented,
#         same discipline as `unknown` in 5-7), `wall_seconds` derived from
#         the timestamp span, and histogram `p50` (pinned to a value distinct
#         from `max`, so a percentile that silently reports the max is
#         caught).
#   43    ROWS ORDERING. `rows` is sorted largest-total-first, and that order
#         is the contract `--top` truncates against -- an inverted sort makes
#         `--top N` report the N SMALLEST dispatches under a header that says
#         otherwise.
#   44    --until, symmetric with the --since coverage in 30-31.
#   45-48 TABLE CONTENT. `table` is the DEFAULT format and the one a human
#         actually reads, so the assertions above (all JSON) leave the primary
#         renderer unpinned: it could print zeros for every headline total or
#         emit no dispatch rows at all. These pin the totals line by value,
#         the dispatch row count, and that --top truncation is both ANNOUNCED
#         (47) and APPLIED (48) -- dropping the `.rows[0:$top]` slice leaves
#         the suppression notice intact, so 47 alone does not catch it.
#   49-50 MODEL ON THE UNIFORM FIXTURE. Every message in the main `projects`
#         fixture carries the same model (claude-opus-5), so `model` and the
#         one-entry `models` breakdown must both reflect it on an ordinary
#         row -- the trivial case a multi-model fixture alone would not cover.
#   51-58 MODEL ATTRIBUTION on the `model-mix` fixture
#         (fixtures/token_usage/model-mix/): a main session whose two messages
#         use DIFFERENT models (claude-opus-5 output=10, claude-haiku-5
#         output=50) and a subagent dispatch using a third (claude-sonnet-5).
#         Pins: (a) `model` picks the model with the MOST OUTPUT TOKENS, not
#         the first or last message -- a naive "last message wins" or
#         "first model wins" reading would report opus, not haiku; (b) the
#         per-model `models` breakdown carries BOTH models' full token
#         classes, not just the winner's; (c) `totals.by_model` sums the
#         breakdown ACROSS rows (session + dispatch), so a model used only by
#         a subagent still shows up in the report-wide total.
#   59-61 TABLE: the model column renders with the "claude-" prefix stripped
#         (short form), on both the dispatch and session tables, and the
#         totals-by-model section lists every model.
#   62-66 `totals.by_model` SUMS ACROSS ROWS of the SAME model, not just the
#         first row's figures. The model-mix fixture never repeats a model
#         across rows, so 51-58's single-row pins would still pass a
#         `merge_models` that took the first row per model instead of
#         summing (confirmed: this mutant passed 73/73 before this fix). The
#         main `projects` fixture is entirely claude-opus-5 across its
#         session AND all three dispatches, so its `totals.by_model` entry
#         must equal the whole-report totals for api_calls / output_tokens /
#         input_tokens / cache_read_input_tokens / cache_creation_input_tokens -- a value only a real cross-row sum produces.
#   67    `model` TIE-BREAK is alphabetical, not "last/first model wins" or
#         reverse-alphabetical. `model-mix`'s agent-m2 dispatch uses two
#         models (claude-haiku-5, claude-opus-5) with EQUAL output tokens
#         (3 each); claude-haiku-5 must win because it sorts first.
#   68-69 `model` "unknown" FALLBACK, exercised (not just documented): the
#         `partial-tail` fixture's two valid records carry no `message.model`
#         at all, so its session's `model` and its `models` breakdown's one
#         key must both read "unknown" -- never blank or invented.
#   70-73 EMPTY-BREAKDOWN "unknown": see the no-usage fixture block below.
#   74-85 PER-ROW `models.<model>` CLASSES on the model-mix fixture. 51-58 pin
#         only output_tokens per model and totals.by_model; a mutant charging
#         the whole row's totals to every model in the row (or swapping
#         token classes) survived because the row-level input / cache_read /
#         cache_creation figures were never pinned. Here each model of the
#         mixed session (opus 1/100/10, haiku 2/200/20 = input/cache_read/
#         cache_creation, output 10 / 50) and the mixed dispatch m2 (output
#         3 each) is pinned per class, plus the single-model dispatch m1
#         (sonnet 1/10/1, output 5); distinct values per class so a swap
#         is caught.
#
# Run:
#   sh trading/devtools/checks/token_usage_report_test.sh

set -eu

. "$(dirname "$0")/_check_lib.sh"

LABEL="token_usage_report_test"
PASS=0
FAILED=0

ok() {
  printf 'OK: %s\n' "$1"
  PASS=$((PASS + 1))
}

bad() {
  printf 'FAIL: %s\n' "$1" >&2
  FAILED=$((FAILED + 1))
}

expect_eq() {
  # $1 = label, $2 = expected, $3 = actual
  if [ "$2" = "$3" ]; then
    ok "$1 ($3)"
  else
    bad "$1: expected '$2', got '$3'"
  fi
}

ROOT="$(repo_root)"
SCRIPT="${ROOT}/dev/scripts/token_usage_report.sh"
FIX="${ROOT}/trading/devtools/checks/fixtures/token_usage"

[ -f "$SCRIPT" ] || die "script under test not found: $SCRIPT"
[ -d "$FIX" ] || die "fixture tree not found: $FIX"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT INT TERM

# --------------------------------------------------------------------------
# Baseline run over the good fixture tree.
# --------------------------------------------------------------------------
set +e
sh "$SCRIPT" --projects-dir "$FIX/projects" --format json >"$TMP/good.json" 2>"$TMP/good.err"
GOOD_RC=$?
set -e
expect_eq "good fixture exits 0" "0" "$GOOD_RC"

if [ "$GOOD_RC" -ne 0 ]; then
  printf 'FAIL: %s -- baseline run failed, remaining assertions are meaningless:\n' "$LABEL" >&2
  cat "$TMP/good.err" >&2
  exit 1
fi

q() { jq -r "$1" "$TMP/good.json"; }
row() { jq -r --arg id "$1" '.rows[] | select(.agent_id == $id) | '"$2" "$TMP/good.json"; }

# --- 1-4: message.id dedup -------------------------------------------------
# agent-a1.jsonl holds 3 assistant records / 2 distinct message ids.
RAW_A1=$(grep -c '"type":"assistant"' "$FIX/projects/proj-demo/sess-main/subagents/agent-a1.jsonl")
expect_eq "fixture agent-a1 really has 3 raw assistant records" "3" "$RAW_A1"
expect_eq "dedup: agent-a1 api_calls counts messages not records" "2" "$(row a1 .api_calls)"
expect_eq "dedup: agent-a1 cache_read not doubled by the repeated msg_a1" \
  "3000" "$(row a1 .cache_read_input_tokens)"
expect_eq "dedup: agent-a1 output not doubled by the repeated msg_a1" \
  "150" "$(row a1 .output_tokens)"

# --- 5-7: agent_type attribution ------------------------------------------
expect_eq "attribution: sibling meta.json agentType wins over the tool_use join" \
  "qc-behavioral" "$(row a1 .agent_type)"
expect_eq "attribution: no meta.json falls back to Agent tool_use subagent_type" \
  "harness-maintainer" "$(row b2 .agent_type)"
expect_eq "attribution: neither source available reads 'unknown', not invented" \
  "unknown" "$(row c3 .agent_type)"

# --- 8-10: resumes ---------------------------------------------------------
expect_eq "resume: a second injected prompt increments resumes" "1" "$(row b2 .resumes)"
expect_eq "resume: a normal tool-loop transcript has zero resumes" "0" "$(row a1 .resumes)"
expect_eq "resume: a resume is NOT counted as an extra dispatch row" \
  "3" "$(q '.rows | length')"

# --- 11-13: outcome --------------------------------------------------------
expect_eq "outcome: APPROVED read from the final text" "APPROVED" "$(row a1 .outcome)"
expect_eq "outcome: NEEDS_REWORK read from the final text" "NEEDS_REWORK" "$(row b2 .outcome)"
expect_eq "outcome: transcript ending mid tool-loop reads 'stalled'" \
  "stalled" "$(row c3 .outcome)"

# --- 14-16: context histogram (the /compact-threshold question) -------------
expect_eq "histogram: counts one entry per main-session API call" "3" "$(q '.context_histogram.calls')"
expect_eq "histogram: default threshold is 250k" "250000" "$(q '.context_histogram.compact_threshold')"
expect_eq "histogram: calls above the default 250k counted (45001/161001/251001)" \
  "1" "$(q '.context_histogram.calls_above_threshold')"
thr() { sh "$SCRIPT" --projects-dir "$FIX/projects" --format json --context-threshold "$1" 2>/dev/null | jq -r .context_histogram.calls_above_threshold; }
expect_eq "histogram: --context-threshold 150000 counts 161001 and 251001" "2" "$(thr 150000)"
expect_eq "histogram: threshold is strict (> N): 251001 at N=251001 is not over" "0" "$(thr 251001)"
expect_eq "histogram: ... and 251000 counts it" "1" "$(thr 251000)"
set +e
sh "$SCRIPT" --projects-dir "$FIX/projects" --context-threshold 250k >"$TMP/o" 2>"$TMP/e"
expect_eq "histogram: non-integer --context-threshold is a usage error (exit 2)" "2" "$?"
sh "$SCRIPT" --projects-dir "$FIX/projects" --context-threshold 0 >"$TMP/o" 2>"$TMP/e"
expect_eq "histogram: --context-threshold 0 is a usage error (exit 2)" "2" "$?"
sh "$SCRIPT" --projects-dir "$FIX/projects" --context-threshold 00 >"$TMP/o" 2>"$TMP/e"
expect_eq "histogram: --context-threshold 00 (numerically zero) is a usage error (exit 2)" "2" "$?"
# Validated BEFORE any transcript is read: against the empty fixture a bad
# threshold must exit 2 (usage), not 3 (no transcripts).
sh "$SCRIPT" --projects-dir "$FIX/empty" --context-threshold 250k >"$TMP/o" 2>"$TMP/e"
expect_eq "histogram: threshold is validated before transcripts are read (exit 2, not 3)" "2" "$?"
set -e
expect_eq "histogram: leading zeros are fine (007 is 7, not rejected)" "3" "$(thr 007)"
set +e
set -e
expect_eq "table: the above-threshold line names the threshold" "1" \
  "$(sh "$SCRIPT" --projects-dir "$FIX/projects" 2>/dev/null | grep -c '^  above 250k: 1/3 calls')"
expect_eq "histogram: 45001 lands in the 0-50k bucket" \
  "1" "$(q '.context_histogram.buckets[] | select(.label == "0-50k") | .calls')"

# --- 17-20: loud failure ---------------------------------------------------
set +e
sh "$SCRIPT" --projects-dir "$FIX/does-not-exist" >"$TMP/o" 2>"$TMP/e"
expect_eq "absent projects dir exits 2" "2" "$?"
set -e
if grep -q '^FAIL: token_usage_report' "$TMP/e"; then
  ok "absent projects dir prints a FAIL: line"
else
  bad "absent projects dir printed no FAIL: line"
fi

set +e
sh "$SCRIPT" --projects-dir "$FIX/empty" >"$TMP/o" 2>"$TMP/e"
expect_eq "projects dir with no transcripts exits 3 (not a cheerful zero)" "3" "$?"
sh "$SCRIPT" --projects-dir "$FIX/malformed-mid" >"$TMP/o" 2>"$TMP/e"
expect_eq "malformed mid-file transcript exits 4" "4" "$?"
set -e

# --- 21-22: partial trailing line ------------------------------------------
set +e
sh "$SCRIPT" --projects-dir "$FIX/partial-tail" --format json >"$TMP/tail.json" 2>"$TMP/tail.err"
expect_eq "partial trailing line still produces a report (exit 0)" "0" "$?"
set -e
if grep -q 'partial trailing line' "$TMP/tail.err"; then
  ok "partial trailing line warns on stderr"
else
  bad "partial trailing line produced no WARN on stderr"
fi
expect_eq "partial trailing line: the valid 2-record prefix is still counted" \
  "2" "$(jq -r '.sessions[0].api_calls' "$TMP/tail.json")"

# --- a transcript that grows while it is read -------------------------------
# A jq stub appends three new records (own ids, so dedup cannot hide them) to the live transcript just before the parse,
# which is what another running session does.
cp -R "$FIX/partial-tail" "$TMP/live"
LIVE=$(find "$TMP/live" -name '*.jsonl' | head -1)
awk 'NR <= 2' "$LIVE" >"$TMP/two.jsonl"
cp "$TMP/two.jsonl" "$LIVE"
mkdir "$TMP/bin"
cat >"$TMP/bin/jq" <<STUB
#!/bin/sh
if [ "\$1" = -c ]; then for n in 1 2 3; do head -1 "$TMP/two.jsonl" | sed "s/msg_y1/msg_new\$n/" >>"$LIVE"; done; fi
exec "$(command -v jq)" "\$@"
STUB
chmod +x "$TMP/bin/jq"
set +e
PATH="$TMP/bin:$PATH" sh "$SCRIPT" --projects-dir "$TMP/live" --format json >"$TMP/live.json" 2>"$TMP/live.err"
expect_eq "a transcript that grows during the read still reports (exit 0)" "0" "$?"
set -e
expect_eq "growing transcript: the stub did append" "5" "$(awk 'END {print NR}' "$LIVE")"
expect_eq "growing transcript: the records present at the start are counted" \
  "2" "$(jq -r '.sessions[0].api_calls' "$TMP/live.json")"
# Read-only logs: the working copy must not inherit the mode, or the second fails.
mkdir -p "$TMP/ro/p"
cp "$TMP/two.jsonl" "$TMP/ro/p/a.jsonl"
cp "$TMP/two.jsonl" "$TMP/ro/p/b.jsonl"
chmod 444 "$TMP/ro/p/a.jsonl" "$TMP/ro/p/b.jsonl"
expect_eq "read-only transcripts are all counted" "2" \
  "$(sh "$SCRIPT" --projects-dir "$TMP/ro" --format json 2>/dev/null | jq -r '.sessions | length')"

# --- 23-26: argument validation --------------------------------------------
set +e
sh "$SCRIPT" --projects-dir "$FIX/projects" --format yaml >/dev/null 2>&1
expect_eq "--format yaml is rejected" "2" "$?"
sh "$SCRIPT" --projects-dir "$FIX/projects" --since 2026-9-1 >/dev/null 2>&1
expect_eq "--since with a non-ISO date is rejected" "2" "$?"
sh "$SCRIPT" --projects-dir "$FIX/projects" --top x >/dev/null 2>&1
expect_eq "--top with a non-integer is rejected" "2" "$?"
sh "$SCRIPT" --frobnicate >/dev/null 2>&1
expect_eq "an unknown argument is rejected" "2" "$?"
set -e

# --- 27-29: JSON shape (what #2922 item 3 will write to dev/budget/) -------
expect_eq "json: source names the measurement surface" "local-transcripts" "$(q .source)"
expect_eq "json: date is the newest row date" "2026-09-21" "$(q .date)"
MISSING=$(q '["date","source","totals","rows"] - (. | keys) | join(",")')
expect_eq "json: dev/budget-compatible top-level keys all present" "" "$MISSING"

# --- 30-31: window filtering -----------------------------------------------
set +e
sh "$SCRIPT" --projects-dir "$FIX/projects" --since 2026-09-21 --format json >"$TMP/win.json" 2>&1
WIN_RC=$?
set -e
if [ "$WIN_RC" -ne 0 ]; then
  bad "--since window run failed (rc=$WIN_RC)"
else
  expect_eq "--since 2026-09-21 keeps only the one later dispatch" \
    "1" "$(jq -r '.rows | length' "$TMP/win.json")"
  expect_eq "--since: agent_type join survives its parent session being filtered out" \
    "harness-maintainer" "$(jq -r '.rows[0].agent_type' "$TMP/win.json")"
fi

# --- 32-37: totals.* BY VALUE (key presence alone is a cheerful-zero hole) --
expect_eq "totals: subagent_tokens sums all four token classes over dispatches" \
  "4491" "$(q '.totals.subagent_tokens')"
expect_eq "totals: main_tokens sums all four token classes over sessions" \
  "457063" "$(q '.totals.main_tokens')"
expect_eq "totals: api_calls spans dispatches + sessions" "8" "$(q '.totals.api_calls')"
expect_eq "totals: input_tokens spans dispatches + sessions" "24" "$(q '.totals.input_tokens')"
expect_eq "totals: cache_read spans dispatches + sessions" \
  "453600" "$(q '.totals.cache_read_input_tokens')"
expect_eq "totals: resumes aggregates the per-row resume counts" "1" "$(q '.totals.resumes')"

# --- 38-42: per-row fields not otherwise pinned ----------------------------
expect_eq "row: input_tokens is summed, not zeroed" "15" "$(row a1 .input_tokens)"
expect_eq "ref: parsed from the description" "#2922" "$(row b2 .ref)"
expect_eq "ref: a description with no #NNNN yields empty, not invented" "" "$(row c3 .ref)"
expect_eq "wall_seconds: last timestamp minus first" "630" "$(row b2 .wall_seconds)"
expect_eq "histogram: p50 is a median, not the max" "161001" "$(q '.context_histogram.p50')"

# --- 43: rows ordering (the contract --top truncates against) --------------
expect_eq "rows sorted by total tokens, largest first" \
  "a1 b2 c3" "$(q '[.rows[].agent_id] | join(" ")')"

# --- 44: --until, symmetric with the --since coverage above ----------------
set +e
sh "$SCRIPT" --projects-dir "$FIX/projects" --until 2026-09-20 --format json \
  >"$TMP/until.json" 2>&1
UNTIL_RC=$?
set -e
if [ "$UNTIL_RC" -ne 0 ]; then
  bad "--until window run failed (rc=$UNTIL_RC)"
else
  expect_eq "--until 2026-09-20 drops the later dispatch" \
    "2" "$(jq -r '.rows | length' "$TMP/until.json")"
fi

# --- 45-47: table format -- CONTENT, not just exit code --------------------
# `table` is the default format and the one a human reads; every assertion
# above runs against --format json, so without these the primary renderer is
# entirely unpinned.
sh "$SCRIPT" --projects-dir "$FIX/projects" >"$TMP/table.txt" 2>/dev/null
expect_eq "table: totals line carries the real headline figures" \
  "1" "$(grep -c 'subagent_tokens 4491   main_tokens 457063' "$TMP/table.txt")"
expect_eq "table: one line per dispatch row" \
  "3" "$(grep -cE '^2026-09-[0-9]{2} sess-main  [a-z]' "$TMP/table.txt")"
expect_eq "table: --top 1 truncates and says so" \
  "1" "$(sh "$SCRIPT" --projects-dir "$FIX/projects" --top 1 2>/dev/null \
         | grep -c 'further dispatch row(s) suppressed')"
# The line above pins that the suppression NOTICE is printed; this one pins
# that the truncation actually HAPPENED. Dropping the `.rows[0:$top]` slice
# leaves the notice intact, so the notice alone does not catch it.
expect_eq "table: --top 1 emits exactly one dispatch row" \
  "1" "$(sh "$SCRIPT" --projects-dir "$FIX/projects" --top 1 2>/dev/null \
         | grep -cE '^2026-09-[0-9]{2} sess-main  [a-z]')"

# --- 49-50: model on the uniform fixture (every message is claude-opus-5) --
expect_eq "model: uniform row reports the only model present" \
  "claude-opus-5" "$(row a1 .model)"
expect_eq "models: uniform row's breakdown has exactly one key" \
  "claude-opus-5" "$(row a1 '.models | keys | join(",")')"

# --- 51-58: model attribution on the model-mix fixture ---------------------
MMFIX="${ROOT}/trading/devtools/checks/fixtures/token_usage/model-mix"
[ -d "$MMFIX" ] || die "model-mix fixture tree not found: $MMFIX"
sh "$SCRIPT" --projects-dir "$MMFIX" --format json >"$TMP/mm.json" 2>"$TMP/mm.err"
MM_RC=$?
expect_eq "model-mix fixture exits 0" "0" "$MM_RC"
mmq() { jq -r "$1" "$TMP/mm.json"; }

expect_eq "model: session with two models picks the one with more OUTPUT tokens" \
  "claude-haiku-5" "$(mmq '.sessions[0].model')"
expect_eq "models: session breakdown keeps BOTH models, not just the winner" \
  "claude-haiku-5,claude-opus-5" "$(mmq '.sessions[0].models | keys | sort | join(",")')"
expect_eq "models: the non-winning model's own output_tokens are still correct" \
  "10" "$(mmq '.sessions[0].models["claude-opus-5"].output_tokens')"
expect_eq "models: the winning model's own output_tokens are correct" \
  "50" "$(mmq '.sessions[0].models["claude-haiku-5"].output_tokens')"
expect_eq "model: a dispatch using a single model reports it trivially" \
  "claude-sonnet-5" "$(mmq '.rows[0].model')"
expect_eq "totals.by_model: sums across BOTH session and dispatch rows (3 models total)" \
  "claude-haiku-5,claude-opus-5,claude-sonnet-5" \
  "$(mmq '.totals.by_model | keys | sort | join(",")')"
expect_eq "totals.by_model: a model used only by a subagent still totals correctly" \
  "5" "$(mmq '.totals.by_model["claude-sonnet-5"].output_tokens')"

# --- 59-61: table renders the short model form ------------------------------
sh "$SCRIPT" --projects-dir "$MMFIX" >"$TMP/mm_table.txt" 2>/dev/null
expect_eq "table: dispatch row shows the short model form (sonnet-5, not claude-sonnet-5)" \
  "1" "$(grep -cE '^2026-09-25 sess-mm    unknown              sonnet-5' "$TMP/mm_table.txt")"
expect_eq "table: session row shows the short model form (haiku-5, winner by output)" \
  "1" "$(grep -cE '^2026-09-25 sess-mm      haiku-5' "$TMP/mm_table.txt")"
expect_eq "table: totals-by-model section lists all three models" \
  "3" "$(grep -cE '^  (haiku-5|opus-5|sonnet-5)  *[0-9]+ calls' "$TMP/mm_table.txt")"

# --- 62-66: totals.by_model SUMS across rows of the SAME model -------------
# The `projects` fixture is entirely claude-opus-5: its session (3 messages)
# plus all three dispatches (a1, b2, c3). A `merge_models` that took only the
# FIRST row's figures per model (instead of summing) would still report a
# non-empty, plausible-looking "claude-opus-5" entry here -- just the wrong
# one. Equality against the whole-report totals is only possible if every
# row's contribution was actually summed.
expect_eq "totals.by_model: api_calls for the one model equals the report-wide total" \
  "$(q '.totals.api_calls')" "$(q '.totals.by_model["claude-opus-5"].api_calls')"
expect_eq "totals.by_model: output_tokens for the one model equals the report-wide total" \
  "$(q '.totals.output_tokens')" "$(q '.totals.by_model["claude-opus-5"].output_tokens')"
expect_eq "totals.by_model: input_tokens for the one model equals the report-wide total" \
  "$(q '.totals.input_tokens')" "$(q '.totals.by_model["claude-opus-5"].input_tokens')"
expect_eq "totals.by_model: cache_read_input_tokens for the one model equals the report-wide total" \
  "$(q '.totals.cache_read_input_tokens')" "$(q '.totals.by_model["claude-opus-5"].cache_read_input_tokens')"
expect_eq "totals.by_model: cache_creation_input_tokens for the one model equals the report-wide total" \
  "$(q '.totals.cache_creation_input_tokens')" "$(q '.totals.by_model["claude-opus-5"].cache_creation_input_tokens')"

# --- 67: model tie-break is alphabetical, not first/last/reverse -----------
# agent-m2 (model-mix fixture) uses claude-haiku-5 and claude-opus-5 with
# EQUAL output tokens (3 each); claude-haiku-5 must win the tie because it
# sorts first alphabetically.
expect_eq "model: an output-token tie is broken alphabetically (claude-haiku-5 < claude-opus-5)" \
  "claude-haiku-5" "$(mmq '.rows[] | select(.agent_id == "m2") | .model')"

# --- 68-69: model "unknown" fallback, exercised -----------------------------
# partial-tail's two valid records (msg_y1, msg_y2) carry no `message.model`
# at all. Its session's `model` and its one-entry `models` breakdown must
# both read "unknown" -- never blank (a missing `// "unknown"`) or invented.
tailq() { jq -r "$1" "$TMP/tail.json"; }
expect_eq "model: absent on every record reads 'unknown', not blank" \
  "unknown" "$(tailq '.sessions[0].model')"
expect_eq "models: the 'unknown' breakdown is the row's only key" \
  "unknown" "$(tailq '.sessions[0].models | keys | join(",")')"

# --- 70-73: empty-breakdown "unknown" (top_model guard), exercised ----------
# no-usage: a subagent transcript holding only a timestamped `user` record (a
# dispatch killed before its first reply) still gets a row, with no usage
# messages -- `models` is {} and `model` must read "unknown", and it must add
# nothing to `totals.by_model` (only the session's claude-opus-5 appears).
NUFIX="${ROOT}/trading/devtools/checks/fixtures/token_usage/no-usage"
[ -d "$NUFIX" ] || die "no-usage fixture tree not found: $NUFIX"
sh "$SCRIPT" --projects-dir "$NUFIX" --format json >"$TMP/nu.json" 2>"$TMP/nu.err"
nuq() { jq -r "$1" "$TMP/nu.json"; }
expect_eq "model: a row with no usage messages reads 'unknown'" \
  "unknown" "$(nuq '.rows[] | select(.agent_id == "n1") | .model')"
expect_eq "models: a row with no usage messages has an empty breakdown" \
  "0" "$(nuq '.rows[] | select(.agent_id == "n1") | .models | length')"
expect_eq "totals.by_model: the usage-less row adds no model entry" \
  "claude-opus-5" "$(nuq '.totals.by_model | keys | join(",")')"
expect_eq "totals.by_model: the usage-less row adds no api_calls" \
  "1" "$(nuq '.totals.by_model["claude-opus-5"].api_calls')"

# --- 74-85: per-row models.<model> token CLASSES (see header) ---------------
for spec in \
  "claude-opus-5 input_tokens 1" \
  "claude-opus-5 cache_read_input_tokens 100" \
  "claude-opus-5 cache_creation_input_tokens 10" \
  "claude-haiku-5 input_tokens 2" \
  "claude-haiku-5 cache_read_input_tokens 200" \
  "claude-haiku-5 cache_creation_input_tokens 20"; do
  set -- $spec
  expect_eq "models: mixed session $1 $2 is that model's own figure" \
    "$3" "$(mmq ".sessions[0].models[\"$1\"].$2")"
done
expect_eq "models: mixed dispatch m2 haiku output_tokens is its own (3)" \
  "3" "$(mmq '.rows[] | select(.agent_id == "m2") | .models["claude-haiku-5"].output_tokens')"
expect_eq "models: mixed dispatch m2 opus output_tokens is its own (3)" \
  "3" "$(mmq '.rows[] | select(.agent_id == "m2") | .models["claude-opus-5"].output_tokens')"
for spec in "input_tokens 1" "cache_read_input_tokens 10" "cache_creation_input_tokens 1" "output_tokens 5"; do
  set -- $spec
  expect_eq "models: single-model dispatch m1 sonnet $1 is its own figure" \
    "$2" "$(mmq ".rows[] | select(.agent_id == \"m1\") | .models[\"claude-sonnet-5\"].$1")"
done

# --------------------------------------------------------------------------
printf '=== Results: %s passed, %s failed ===\n' "$PASS" "$FAILED"
if [ "$FAILED" -gt 0 ]; then
  printf 'FAIL: %s -- %s assertion(s) failed.\n' "$LABEL" "$FAILED" >&2
  exit 1
fi
printf 'OK: %s -- all %s assertions passed.\n' "$LABEL" "$PASS"
