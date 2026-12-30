#!/bin/sh
# Key figures from the independent recount: counts, per-market means, 95 % bootstrap over markets.
# Usage: figures.sh <flat-dir> [rng-seed]
set -eu
flat=$1; rs=${2:-4242}
cat "$flat"/recount-*.tsv | awk -F'\t' -v rs="$rs" '
  function add(g, m, num, den) { N[g, m] += num; D[g, m] += den; if (!(g in seen)) { seen[g] = 1; ord[++ng] = g } }
  function boot(g,   i, j, r, s, c, n, v, b, lo, hi, mean, tot, dt) {
    n = 0; s = 0; tot = 0; dt = 0
    for (i = 1; i <= nm; i++) if (D[g, mk[i]] > 0) { v[++n] = N[g, mk[i]] / D[g, mk[i]]; s += v[n]; tot += N[g, mk[i]]; dt += D[g, mk[i]] }
    if (!n) return; mean = s / n
    for (r = 1; r <= 10000; r++) { s = 0; for (j = 1; j <= n; j++) s += v[1 + int(rand() * n)]; b[r] = s / n }
    qsort(b, 1, 10000); printf "%-34s n=%2d  %9.1f / %9.1f  mean %.4f  (%.4f .. %.4f)  pooled %.4f\n", g, n, tot, dt, mean, b[250], b[9751], tot / dt }
  function qsort(a, l, h,   i, j, p, t) { if (l >= h) return; i = l; j = h; p = a[int((l + h) / 2)]
    while (i <= j) { while (a[i] < p) i++; while (a[j] > p) j--; if (i <= j) { t = a[i]; a[i] = a[j]; a[j] = t; i++; j-- } }
    qsort(a, l, j); qsort(a, i, h) }
  BEGIN { srand(rs) }
  { m = $1; if (!(m in mm)) { mm[m] = 1; mk[++nm] = m }
    kind = $3; win = $4; o = $11; tb = (win ~ /^textbook/)
    if (kind == "placebo") { grp[1] = tb ? "placebo_textbook_len(210)" : "placebo_plain_len(210)"; grp[2] = "placebo_all(420)"; ng2 = 2 }
    else { grp[1] = tb ? "textbook" : "plain"; grp[2] = kind; ng2 = 2 }
    if (o == "held") { for (i = 1; i <= ng2; i++) held[grp[i]]++; next }
    for (i = 1; i <= ng2; i++) add("catch " grp[i], m, o == "caught", 1)
    if (o == "missed") { st = $13
      if (st == "not_in_log" && $17 > 0 && $17 == $18) st = "market_filter"
      for (i = 1; i <= ng2; i++) if (grp[i] !~ /-[38]x/) { for (k in stp) ; miss[grp[i], m]++; ms[grp[i], m, st]++; allst[st] = 1; allg[grp[i]] = 1; if ($14 != "") { ms[grp[i], m, "  gate " $14]++; allst["  gate " $14] = 1 } } }
    if (o == "caught" && $15 != "") for (i = 1; i <= ng2; i++) if (grp[i] !~ /placebo/) { add("kept " grp[i], m, $15 * $16, $16) }
    if (o == "caught" && $15 != "" && kind != "placebo") add("kept all winners", m, $15 * $16, $16)
    if (o == "caught" && $15 == "") nokept[kind]++
  }
  END {
    for (i = 1; i <= ng; i++) boot(ord[i])
    # differences, paired by market
    split("catch placebo_textbook_len(210)|catch placebo_all(420)", P, "|")
    for (q = 1; q <= 2; q++) { for (i = 1; i <= nm; i++) { dlt[i] = N["catch textbook", mk[i]] / D["catch textbook", mk[i]] - N[P[q], mk[i]] / D[P[q], mk[i]]; }
      s = 0; pos = 0; for (i = 1; i <= nm; i++) { s += dlt[i]; if (dlt[i] > 0) pos++ }
      for (r = 1; r <= 10000; r++) { t = 0; for (j = 1; j <= nm; j++) t += dlt[1 + int(rand() * nm)]; b[r] = t / nm }
      qsort(b, 1, 10000); printf "diff textbook - %-28s %.4f (%.4f .. %.4f), above in %d of %d markets\n", P[q], s / nm, b[250], b[9751], pos, nm }
    split("catch placebo_plain_len(210)|catch placebo_all(420)", P, "|")
    for (q = 1; q <= 2; q++) { for (i = 1; i <= nm; i++) dlt[i] = N["catch plain", mk[i]] / D["catch plain", mk[i]] - N[P[q], mk[i]] / D[P[q], mk[i]]
      s = 0; pos = 0; for (i = 1; i <= nm; i++) { s += dlt[i]; if (dlt[i] > 0) pos++ }
      for (r = 1; r <= 10000; r++) { t = 0; for (j = 1; j <= nm; j++) t += dlt[1 + int(rand() * nm)]; b[r] = t / nm }
      qsort(b, 1, 10000); printf "diff plain - %-31s %.4f (%.4f .. %.4f), above in %d of %d markets\n", P[q], s / nm, b[250], b[9751], pos, nm }
    for (i = 1; i <= nm; i++) dlt[i] = N["catch textbook", mk[i]] / D["catch textbook", mk[i]] - N["catch plain", mk[i]] / D["catch plain", mk[i]]
    s = 0; pos = 0; for (i = 1; i <= nm; i++) { s += dlt[i]; if (dlt[i] > 0) pos++ }
    for (r = 1; r <= 10000; r++) { t = 0; for (j = 1; j <= nm; j++) t += dlt[1 + int(rand() * nm)]; b[r] = t / nm }
    qsort(b, 1, 10000); printf "diff textbook - plain                          %.4f (%.4f .. %.4f), above in %d of %d markets\n", s / nm, b[250], b[9751], pos, nm
    print ""; for (g in allg) for (st in allst) for (i = 1; i <= nm; i++) add("miss " g " @ " st, mk[i], ms[g, mk[i], st] + 0, miss[g, mk[i]])
    for (i = 1; i <= ng; i++) if (ord[i] ~ /^miss/) { t = 0; for (j = 1; j <= nm; j++) t += N[ord[i], mk[j]]; if (t > 0) boot(ord[i]) }
    print ""; for (g in held) print "held at start", g, held[g]; for (k in nokept) print "caught, no kept share", k, nokept[k]
  }' 
