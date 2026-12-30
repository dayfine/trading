#!/bin/sh
# Furthest point each planted winner reached in its first eight Fridays only (weeks 0-7), against the whole-window label.
# Usage: early_furthest.sh <flat-dir>
set -eu
awk -F'\t' '
  function rank(r) { if (r == "market") return 1; if (r == "stage4" || r == "stage4-unlogged") return 2; if (r == "stage1" || r == "stage3") return 3; if (r == "weak-sector") return 4; if (r ~ /^stage2/) return 5; if (r == "volume") return 6; if (r == "rs") return 7; if (r == "grade-or-top20") return 8; if (r ~ /^stop:/) return 10; if (r == "cash" || r == "volume-share" || r == "not-reached") return 9; if (r == "order" ) return 11; if (r == "held-or-waiting") return 12; return 0 }
  $3 == "textbook" || $3 == "plain" { k = $1 "," $2; g[k] = $3; o[k] = $4; st[k] = $5; x = rank($7); if (x > m[k]) { m[k] = x } }
  END { split("market bearish on all eight|only Stage 4 (or bearish)|Stage 1 or 3 at best|Stage 2 but weak sector at best|Stage 2, age over 4 weeks and not at new high ground|volume|relative strength|grade or top 20|cash or share-of-volume limit|stop geometry (no usable stop)|order placed|held or order waiting", nm, "|")
    for (k in g) { c[g[k], o[k], m[k]]++; n[g[k], o[k]]++; if (o[k] == "missed" && g[k] == "textbook") l[m[k] "\t" st[k]]++ }
    printf "%-55s %18s %18s %18s\n", "furthest in weeks 0-7", "textbook missed", "textbook caught", "plain missed"
    for (i = 1; i <= 12; i++) printf "%-55s %8d %6.1f%%  %8d %6.1f%%  %8d %6.1f%%\n", nm[i], c["textbook", "missed", i], 100 * c["textbook", "missed", i] / n["textbook", "missed"], c["textbook", "caught", i], 100 * c["textbook", "caught", i] / n["textbook", "caught"], c["plain", "missed", i], 100 * c["plain", "missed", i] / n["plain", "missed"]
    print ""; print "textbook missed: furthest in weeks 0-7 against the whole-window label"; for (x in l) { split(x, a, "\t"); printf "%2d %-55s %-16s %d\n", a[1], nm[a[1]], a[2], l[x] } }' "$1/early-weeks.tsv"
