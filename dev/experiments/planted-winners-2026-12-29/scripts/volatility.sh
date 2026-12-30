#!/bin/sh
# Realised yearly volatility (sd of daily log close-to-close moves x sqrt(260)) of each planted winner, inside its window
# and in the 40 weeks (200 trading days) before it. Writes vol.tsv: 1 seed 2 symbol 3 kind 4 outcome 5 vol_in_window
# 6 vol_base 7 deepest close-to-close fall inside the window (log) 8 step
# Usage: volatility.sh <flat-dir>
set -eu
flat=$1
for f in "$flat"/recount-*.tsv; do s=$(basename "$f" .tsv | sed 's/^recount-//')
  gzip -dc "$flat/bars-$s.tsv.gz" | awk -F'\t' -v OFS='\t' -v s="$s" -v rf="$f" '
    BEGIN { while ((getline line < rf) > 0) { split(line, a, "\t"); if (a[3] != "placebo") { K[a[2]] = a[3]; S[a[2]] = a[5]; E[a[2]] = a[7]; O[a[2]] = a[11]; ST[a[2]] = a[13] } } }
    function out(  i, m, v, lo, hi, u, w, pk, dd) { if (!(sym in K)) return
      for (i = 1; i <= n; i++) { if (!lo && d[i] >= S[sym]) lo = i; if (d[i] <= E[sym]) hi = i }
      m = 0; for (i = lo; i <= hi; i++) m += r[i]; m /= hi - lo + 1; v = 0; for (i = lo; i <= hi; i++) v += (r[i] - m) ^ 2; v = sqrt(v / (hi - lo) * 260)
      u = lo - 200; if (u < 2) u = 2; m = 0; for (i = u; i < lo; i++) m += r[i]; m /= lo - u; w = 0; for (i = u; i < lo; i++) w += (r[i] - m) ^ 2; w = sqrt(w / (lo - u - 1) * 260)
      pk = -1e9; dd = 0; for (i = lo; i <= hi; i++) { if (c[i] > pk) pk = c[i]; if (pk - c[i] > dd) dd = pk - c[i] }
      print s, sym, K[sym], O[sym], v, w, dd, ST[sym] }
    $1 != sym { out(); sym = $1; n = 0 } { n++; d[n] = $2; c[n] = log($6); r[n] = (n > 1) ? c[n] - c[n - 1] : 0 } END { out() }' > "$flat/vol-$s.part" &
  case $s in *3|*7) wait ;; esac
done; wait
cat "$flat"/vol-*.part > "$flat/vol.tsv"; rm -f "$flat"/vol-*.part
wc -l "$flat/vol.tsv"
