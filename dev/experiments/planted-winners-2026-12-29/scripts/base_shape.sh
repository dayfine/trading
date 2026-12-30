#!/bin/sh
# Shape of the 40 weeks before each start: total move, range, and whether the start week closes above every earlier
# high of those 40 weeks or of the 8-51 week window the entry level uses. From rebuilt bars.
# Writes base-<seed>.tsv: seed symbol group start move40 range40 week0_close/high40 week0_close/E pos_in_range eve_to_high40
# Usage: base_shape.sh <flat-dir> [seeds...]
set -eu
flat=$1; shift
[ $# -gt 0 ] || set -- $(ls "$flat"/recount-*.tsv | sed 's/.*recount-//; s/\.tsv//')
for s in "$@"; do
  gzip -dc "$flat/bars-$s.tsv.gz" | awk -v OFS='\t' -v s="$s" -v rf="$flat/recount-$s.tsv" '
    BEGIN { while ((getline line < rf) > 0) { split(line, a, "\t"); st[a[2]] = a[5]; g[a[2]] = (a[3] == "placebo") ? "placebo-" (a[4] ~ /^textbook/ ? "text" : "plain") : (a[3] ~ /^textbook/ ? "textbook" : "plain"); o[a[2]] = a[11] } }
    function done_(  i, i0, hi, lo, e, cw, hh) { if (sym == "" || !(sym in st)) return; i0 = 0; for (i = 1; i <= n; i++) if (d[i] >= st[sym]) { i0 = i; break } if (i0 < 201 + 60) { print s, sym, g[sym], st[sym], "NA"; return }
      hi = 0; lo = 1e18; for (i = i0 - 200; i < i0; i++) { if (h[i] > hi) hi = h[i]; if (l[i] < lo) lo = l[i] }
      cw = c[i0 + 4]; hh = 0; for (i = i0 + 4 - 5 * 52 + 1; i <= i0 + 4 - 5 * 8; i++) if (i > 0 && h[i] > hh) hh = h[i]
      print s, sym, g[sym], st[sym], log(c[i0 - 1] / c[i0 - 201]), log(hi / lo), cw / hi, cw / (hh * 1.005), (c[i0 - 1] - lo) / (hi - lo), log(hi / c[i0 - 1]), o[sym] }
    $1 != sym { done_(); sym = $1; n = 0 }
    { n++; d[n] = $2; h[n] = $4; l[n] = $5; c[n] = $6 }
    END { done_() }' > "$flat/base-$s.tsv"
done
