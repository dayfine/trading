#!/bin/sh
# What each missed stock that ended at breakout_check was doing in weeks 0-7 (while the planted heavy week still counts) and afterwards.
# Usage: breakout_split.sh <flat-dir>
set -eu
flat=$1
cat "$flat"/swj-*.tsv | awk -F'\t' '
  { g = ($3 == "placebo") ? "placebo-" ($4 ~ /^textbook/ ? "text" : "plain") : ($3 ~ /^textbook/ ? "textbook" : "plain"); if ($5 != "missed" || $6 != "breakout_check") next
    k = $1 SUBSEP $2; grp[k] = g; s = $9; if (s == "S") s = ($23 == "4") ? "S4" : "S2"; if (s == ".") s = "-"
    e = ($7 <= 7) ? "early" : "late"; c[k, e, s]++; m[k, e]++; if ($9 == "S" && $23 == "2") { if ($15 > wk[k]) wk[k] = $15; if (!((k) in fw)) fw[k] = $15 } }
  END { split("B - S2 S4 V R O", st, " ")
    for (k in grp) { g = grp[k]; n[g]++
      if (c[k, "early", "V"]) ev[g]++; if (c[k, "late", "V"]) lv[g]++
      cls = ""
      if (c[k, "early", "B"] == m[k, "early"]) cls = "1 bearish market in every week 0-7"
      else if (c[k, "early", "S2"] == 0 && c[k, "early", "S4"] == 0 && c[k, "early", "V"] == 0) cls = "2 never logged on a non-bearish week 0-7 (Stage 1/3 or weak sector)"
      else if (c[k, "early", "S2"] > 0) cls = "3 Stage 2 but failed the stage gate at least once in weeks 0-7"
      else if (c[k, "early", "S4"] > 0) cls = "4 only Stage 4 in weeks 0-7"
      else cls = "5 other"
      q[g, cls]++; cl[cls] = 1
      late = (c[k, "late", "V"] > 0) ? "volume refused later" : (c[k, "late", "S2"] > 0) ? "stage gate only later" : "neither later"
      l[g, late]++; ll[late] = 1
      two[g, cls, late]++ }
    for (g in n) { printf "%s: %d stocks; volume refusal in weeks 0-7: %d; later: %d\n", g, n[g], ev[g], lv[g]
      for (cls in cl) printf "    %-72s %5d %5.1f %%\n", cls, q[g, cls], 100 * q[g, cls] / n[g] | "sort"
      close("sort")
      for (late in ll) printf "    later: %-65s %5d %5.1f %%\n", late, l[g, late], 100 * l[g, late] / n[g] | "sort"
      close("sort") } }'
