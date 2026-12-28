# with lib.awk; listed.tsv sorted by symbol, date. One row per listing episode (gap over 56 days starts a new one).
# out: friday ratio funded peak_age replayed_ratio r4 r8 r12 r26 (percent, adjusted close; a delisted name keeps its last close)
BEGIN { FS = OFS = "\t" }
function flush() { if (fr != "") print fr, ra, fu, rest; fr = "" }
{ new = ($1 != ps || jd($2) - pj > 56); if (!new) { if ($4) fu = 1; pj = jd($2); next }
  flush(); if ($1 != ps) { load($1); delete V; delete VW
    f = ROOT "/" substr($1, 1, 1) "/" substr($1, length($1), 1) "/" $1 "/data.csv"; i = 0
    while ((getline l < f) > 0) { split(l, a, ","); if (a[1] ~ /^[12]/) V[++i] = a[7] } close(f) }
  ps = $1; pj = jd($2); fr = $2; ra = $3; fu = $4; rest = "NA\tNA\tNA\tNA\tNA\tNA"
  i = find($2); if (!i || C[i] <= 0) next
  split("", w); w0 = WI[i]; for (j = i; j > 0 && w0 - WI[j] < 12; j--) w[w0 - WI[j]] += V[j]
  b = -1; for (o = 7; o >= 0; o--) if ((o in w) && (b < 0 || w[o] > w[b])) b = o
  m = b < 0 ? 0 : (w[b + 1] + w[b + 2] + w[b + 3] + w[b + 4]) / 4; rest = b "\t" (m > 0 ? sprintf("%.4f", w[b] / m) : "NA")
  split("28 56 84 182", H, " ")
  for (h = 1; h <= 4; h++) { t = pj + H[h]; if (t > jd(END_)) { rest = rest "\tNA"; continue }
    lo = i; hi = N; while (lo < hi) { q = int((lo + hi + 1) / 2); if (jd(D_[q]) <= t) lo = q; else hi = q - 1 }
    rest = rest "\t" sprintf("%.4f", 100 * (C[lo] / C[i] - 1)) } }
END { flush() }
