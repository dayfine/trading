#!/bin/sh
# make_specs.sh -- writes the 33 cells of scoring-axes-2026-12-07, as PREREG.md "Arms" and "Tripwire" fix them. It
# overwrites specs/.
#   sa-S3-kK     ../universe-depth-rerun-2026-11-26/specs/udr-S3-kK.sexp below its header, name and description changed,
#                with every universe_schedule list replaced by the same pit-v13 list minus BASFY (#3775, the quarantine
#                of ../score-floor-2-basfy-rerun-2026-12-05/; chain.sh qlists derives the lists at run time and checks
#                them against that kit's qlists.md5.txt). The control, K = 0..4. On k3 / k4 its body equals that kit's
#                sf2q-S3-kK below the list directory.
#   sa-ARM-kK    sa-S3-kK plus the arm's override line(s) after the last override (the live-size hold floor), K = 0..4:
#                  RC    ((screening_config ((weights ((w_positive_rs_flat (20)))))))      (#3784, B2)
#                  RG    the RC line, then ((enable_rs_positive_declining true))            (#2556, on main)
#                  RL13  ((rs_trend_lookback (13)))                                        (#3787, B3)
#                  T4    ((screening_config ((score_tier_edges (85 95 105)))))             (#3785, B4)
#                  T2    ((screening_config ((score_tier_edges (95)))))                    (#3785, B4)
#   sa-E0-k0     udr-S3-k0 below its header, unchanged (the pit-v13 lists, BASFY in): the E0 diagnostic cell, run with
#                --emit-candidates (#3786, B1). Its trades.csv md5 must equal udr-S3-k0's: k0's build tripwire.
#   sa-S3u-kK    udr-S3-kK below its header, unchanged, K = 1, 2: the build tripwire of seeds 1 and 2, whose quarantined
#                control has no committed md5 to match (PREREG "Tripwire").
# Override spellings: each is the form its PR's overlay test pins through Overlay_validator.apply_overrides
# (test_rs_flat_points_overlays, test_rs_trend_lookback_overlays, test_seeded_tiebreak_overlays); an int option is
# written (n), an int list (a b c).
set -eu
cd "$(dirname "$0")/../../.."   # the repo root
EXP=dev/experiments/scoring-axes-2026-12-07
UDR=dev/experiments/universe-depth-rerun-2026-11-26/specs
QREL=../../../.sweep-output/scoring-axes/qlists/composition
LAST='((liquidity_config ((min_hold_dollar_adv 50000.0))))'
mkdir -p "$EXP/specs"
rm -f "$EXP/specs"/sa-*.sexp
arm_lines() { # $1 arm -> its override lines, one per line
  case $1 in
    S3|E0|S3u) ;;
    RC) echo '((screening_config ((weights ((w_positive_rs_flat (20)))))))' ;;
    RG) echo '((screening_config ((weights ((w_positive_rs_flat (20)))))))'; echo '((enable_rs_positive_declining true))' ;;
    RL13) echo '((rs_trend_lookback (13)))' ;;
    T4) echo '((screening_config ((score_tier_edges (85 95 105)))))' ;;
    T2) echo '((screening_config ((score_tier_edges (95)))))' ;;
  esac
}
arm_desc() {
  case $1 in
    S3) echo "control" ;;
    E0) echo "the E0 score-part log cell (run with --emit-candidates), not an arm" ;;
    S3u) echo "the build-tripwire cell (unquarantined control)" ;;
    RC) echo "RS flat scores as rising (screening_config weights w_positive_rs_flat 20)" ;;
    RG) echo "RC plus the RS-declining gate (enable_rs_positive_declining true)" ;;
    RL13) echo "RS trend lookback 13 weeks (rs_trend_lookback 13)" ;;
    T4) echo "score tiers 85 95 105 as the ranking key (screening_config score_tier_edges)" ;;
    T2) echo "score tier edge 95 as the ranking key (screening_config score_tier_edges)" ;;
  esac
}
write() { # $1 cell name, $2 arm, $3 seed, $4 quarantine (q|u), $5 header line 2
  src=$UDR/udr-S3-k$3.sexp
  [ "$(grep -cF "$LAST" "$src")" = 1 ] || { echo "make_specs: $src must hold the live-size hold line once" >&2; exit 1; }
  n=$(grep -c '^  ([0-9-]* "pit-v13/composition/top-3000-[0-9]*\.sexp")$' "$src")
  [ "$n" = 27 ] || { echo "make_specs: $src has $n pit-v13 top-3000 schedule lines, expected 27" >&2; exit 1; }
  lines=$(arm_lines "$2" | paste -sd "|" -)   # awk -v takes no newline: "|" joins the lines
  {
    echo ";; scoring-axes-2026-12-07 $1: ../universe-depth-rerun-2026-11-26/specs/udr-S3-k$3.sexp below this header"
    echo ";; $5"
    echo ";; Staging scenario, NOT a golden. Pre-registration: ../PREREG.md. Written by ../make_specs.sh."
    awk -v nm="$1" -v a="$2" -v k="$3" -v q="$4" -v qrel="$QREL" -v last="$LAST" -v lines="$lines" -v d="$(arm_desc "$2")" '
      /^;;/ { next }
      /^\(\(name "/ { print "((name \"" nm "\")"; next }
      /^ \(description "/ {
        u = (q == "q") ? "pit-v13 top-3000 minus BASFY (#3775)" : "repaired pit-v13 top-3000"
        print " (description \"scoring-axes " nm ": universe-depth-rerun S3 (record at live size, " u ", Seeded tie order seed " k ", 26y), " d "\")"; next }
      q == "q" && /^  \([0-9-]* "pit-v13\/composition\/top-3000-[0-9]*\.sexp"\)$/ { sub(/"pit-v13\/composition\//, "\"" qrel "/"); print; next }
      { print }
      lines != "" && index($0, last) { m = split(lines, l, "|"); for (i = 1; i <= m; i++) print "   " l[i] }' "$src"
  } > "$EXP/specs/$1.sexp"
}
for k in 0 1 2 3 4; do
  for arm in S3 RC RG RL13 T4 T2; do
    h="schedule lists minus BASFY (chain.sh qlists)"
    [ "$arm" = S3 ] || h="$h, plus $(arm_lines "$arm" | tr '\n' ' ')after the last override."
    write "sa-$arm-k$k" "$arm" "$k" q "$h"
  done
done
write sa-E0-k0 E0 0 u "unchanged (BASFY in): the E0 cell, run with --emit-candidates; k0's tripwire (md5 = udr-S3-k0)."
for k in 1 2; do write "sa-S3u-k$k" S3u "$k" u "unchanged (BASFY in): seed $k's tripwire cell (md5 = udr-S3-k$k)."; done
ls "$EXP/specs" | wc -l
