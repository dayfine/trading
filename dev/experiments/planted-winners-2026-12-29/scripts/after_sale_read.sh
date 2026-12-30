#!/bin/sh
# Summary of after-sale.tsv: weeks by state after the first sale, the furthest any stock got, and how often a wrong (too
# old) Stage 2 age stood between a sold winner and a second purchase. Usage: after_sale_read.sh <flat-dir>
set -eu
awk -F'\t' '
  BEGIN { nm["P"] = "order placed"; nm["B"] = "market bearish"; nm["S"] = "stage gate"; nm["V"] = "volume"; nm["R"] = "relative strength"; nm["O"] = "grade / top 20"; nm["N"] = "no usable stop"; nm["Z"] = "stop at or above entry level"; nm["M"] = "cash or volume cap"; nm["."] = "not logged"; o = split("B . S V R O N Z M P", ord, " ") }
  { g = $3 " " $5; k = $1 "," $2; G[g] = 1; K[g, k] = 1; f[k] = g; w[g]++; c[g, $7]++; split($9, a, ":"); if ($7 == ".") u[g, a[1]]++
    if ($7 == "S" && $8 > 4 && a[1] == 2 && a[2] <= 4) { bad[g]++; if (!((g, k) in bs)) { bs[g, k] = 1; bn[g]++; ex[g] = ex[g] " " $1 "/" $2 "@" $6 "(" $8 "vs" a[2] ")" } }
    r = index("..B.S.V.R.O.N.Z.M.P", $7); if ($7 == "N" || $7 == "Z") nstop[k]++; if ($7 == "P") pl[k]++; if ($7 == "V") vv[k]++; if ($7 == "S") ss[k]++; n[k]++ }
  END { for (g in G) { line = ""; for (i = 1; i <= o; i++) line = line sprintf("  %s %.1f%%", nm[ord[i]], 100 * c[g, ord[i]] / w[g]); printf "%s: %d stock-weeks\n %s\n   not logged by true stage: 1 %d, 2 %d, 3 %d, 4 %d\n   stage gate with a true age of 4 weeks or less: %d weeks in %d stocks%s\n", g, w[g], line, u[g, 1], u[g, 2], u[g, 3], u[g, 4], bad[g], bn[g], ex[g] }
    for (k in f) { g = f[k]; q = pl[k] ? "order placed again" : nstop[k] ? "reached the stop check, refused every time" : vv[k] ? "stopped at volume" : ss[k] ? "stopped at the stage gate" : "never logged"; F[g, q]++; Q[q] = 1; t[g]++ }
    print ""; for (g in G) { printf "%s, %d sold winners:", g, t[g]; for (q in Q) if (F[g, q]) printf "  %s %d;", q, F[g, q]; print "" } }' "$1/after-sale.tsv"
