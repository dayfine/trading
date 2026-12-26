# closed longs, all seeds. files: x_inv.tsv (seed date invested_share), k<K>-eq.csv, k<K>-trades.csv
# out: key seed entry_year vol_ratio pnl_pct weight cal_days trading_days days_over_60pct
BEGIN { FS = "\t"; OFS = "\t" }
FNR == 1 { fk = FILENAME; sub(/.*\/k/, "", fk); sub(/-.*/, "", fk) }
FILENAME ~ /x_inv/ { c = ++NI[$1]; ID[$1, c] = $2; IS[$1, c] = $3; next }
FILENAME ~ /eq\.csv$/ { if (FNR > 1) { split($0, e, ","); c = ++NE[fk]; ED[fk, c] = e[1]; EV[fk, c] = e[2] } next }
function at(k, d, lo, hi, m) { lo = 0; hi = NI[k]; while (lo < hi) { m = int((lo + hi + 1) / 2); if (ID[k, m] < d) lo = m; else hi = m - 1 } return lo + 1 }
function eq(k, d, lo, hi, m) { lo = 1; hi = NE[k]; while (lo < hi) { m = int((lo + hi + 1) / 2); if (ED[k, m] <= d) lo = m; else hi = m - 1 } return EV[k, lo] }
FNR > 1 { split($0, t, ","); if (tolower(t[2]) != "long") next
  n = o = 0; for (i = at(fk, t[3]); i <= NI[fk] && ID[fk, i] < t[4]; i++) { n++; if (IS[fk, i] > 0.6) o++ }
  print t[1] " " t[3], fk, substr(t[3], 1, 4), (t[15] == "" ? "NA" : t[15]), t[10], t[6] * t[8] / eq(fk, t[3]), t[5], n, o }
