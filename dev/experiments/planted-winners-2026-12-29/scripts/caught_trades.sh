#!/bin/sh
# Every trade inside a caught winner's window, joined to the price path after the sale.
# Writes caught-trades.tsv: 1 seed 2 symbol 3 kind 4 start 5 half 6 end 7 trade_no 8 entry 9 exit 10 days_held 11 entry_price
# 12 exit_price 13 trigger 14 first_stop_pct 15 raises 16 log_gain 17 share_of_move 18 frac_of_window_at_entry
# 19 frac_of_window_at_exit 20 log_to_end_after_exit 21 max_high_after/exit 22 min_low_after_before_that_high/exit 23 log_peak_in_trade
# Usage: caught_trades.sh <art-dir> <flat-dir>
set -eu
art=$1; flat=$2
for f in "$flat"/recount-*.tsv; do
  s=$(basename "$f" .tsv | sed 's/^recount-//')
  gzip -dc "$flat/bars-$s.tsv.gz" | awk -v OFS='\t' -v s="$s" -v rf="$f" -v tf="$art/pw-$s-trades.csv" -v of="$art/pw-$s-open_positions.csv" '
    function jd(d,  y, m, dd, a) { y = substr(d, 1, 4) + 0; m = substr(d, 6, 2) + 0; dd = substr(d, 9, 2) + 0; a = int((14 - m) / 12); y = y + 4800 - a; m = m + 12 * a - 3; return dd + int((153 * m + 2) / 5) + 365 * y + int(y / 4) - int(y / 100) + int(y / 400) - 32045 }
    BEGIN {
      while ((getline line < rf) > 0) { split(line, a, "\t"); if (a[3] != "placebo" && a[11] == "caught") { k = a[2]; kind[k] = a[3]; st[k] = a[5]; hf[k] = a[6]; en[k] = a[7]; eve[k] = a[8]; ec[k] = a[10]; mv[k] = a[16] } }
      getline line < tf; while ((getline line < tf) > 0) { split(line, a, ","); k = a[1]; if ((k in kind) && a[3] >= st[k] && a[3] <= en[k]) { i = ++nt[k]; te[k, i] = a[3]; tx[k, i] = a[4]; dh[k, i] = a[5]; ep[k, i] = a[6]; xp[k, i] = a[7]; tr[k, i] = a[13]; sd[k, i] = a[16]; nr[k, i] = a[23] } }
      getline line < of; while ((getline line < of) > 0) { split(line, a, ","); k = a[1]; if ((k in kind) && a[3] >= st[k] && a[3] <= en[k]) { i = ++nt[k]; te[k, i] = a[3]; tx[k, i] = "open"; dh[k, i] = ""; ep[k, i] = a[4]; xp[k, i] = ""; tr[k, i] = "open_at_end"; sd[k, i] = ""; nr[k, i] = "" } } }
    function flush_(  i, j, x, xd, xpv, mh, ml, mlb, pk, g) { if (!(sym in kind)) return
      for (i = 1; i <= nt[sym]; i++) { xd = tx[sym, i]; xpv = xp[sym, i]; if (xd == "open" || xd > en[sym]) { xpv = ec[sym]; x = (xd == "open") ? "open" : xd; xd = en[sym] } else x = xd
        mh = 0; ml = 1e18; mlb = ""; pk = 0; for (j = 1; j <= n; j++) { if (d[j] >= te[sym, i] && d[j] <= xd && h[j] > pk) pk = h[j]; if (d[j] > xd && d[j] <= en[sym]) { if (l[j] < ml) ml = l[j]; if (h[j] > mh) { mh = h[j]; mlb = ml } } }
        g = log(xpv / ep[sym, i]); print s, sym, kind[sym], st[sym], hf[sym], en[sym], i, te[sym, i], x, dh[sym, i], ep[sym, i], xpv, tr[sym, i], sd[sym, i], nr[sym, i], g, (mv[sym] > 0) ? g / mv[sym] : "", (jd(te[sym, i]) - jd(st[sym])) / (jd(en[sym]) - jd(st[sym])), (jd(xd) - jd(st[sym])) / (jd(en[sym]) - jd(st[sym])), log(ec[sym] / xpv), mh ? mh / xpv : "", (mh && mlb != "") ? mlb / xpv : "", log(pk / ep[sym, i]) } }
    $1 != sym { flush_(); sym = $1; n = 0 } (sym in kind) { n++; d[n] = $2; h[n] = $4; l[n] = $5; c[n] = $6 } END { flush_() }'
done > "$flat/caught-trades.tsv"
wc -l "$flat/caught-trades.tsv"
