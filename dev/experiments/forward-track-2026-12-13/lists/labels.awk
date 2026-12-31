# file 1: labels (ticker, sector, tab-separated); file 2: tickers that no longer trade. Then lists. Fills blank sectors
# only. A filled "Real Estate" entry goes to DROPS as "LIST SYM": the live rule excludes property companies by this label
# (composition_policy.ml), so one without a label had slipped through. Writes OUT/LIST and, on stdout, the share labelled.
function die(m) { print "labels.awk: " m > "/dev/stderr"; bad = 1; exit 1 }
function pct(a, b) { return sprintf("%d/%d %.1f%%", a, b, b ? 100 * a / b : 0) }
function line(l, k) { return "LABELS " l " trading before " pct(h[k, 0, 0], n[k, 0]) " after " pct(h[k, 0, 1], m[k, 0]) \
  " gone before " pct(h[k, 1, 0], n[k, 1]) " after " pct(h[k, 1, 1], m[k, 1]) " filled " f[k] + 0 " property " p[k] + 0 }
function count(k, g, was, now) { n[k, g]++; h[k, g, 0] += was; if (now < 0) p[k]++; else { m[k, g]++; h[k, g, 1] += now; f[k] += now - was } }
BEGIN { FS = "\t" }
FILENAME == ARGV[1] { if (NF < 2 || $2 == "") die("bad label line " FNR); if (($1 in lab) && lab[$1] != $2) die("two labels for " $1); lab[$1] = $2; next }
FILENAME == ARGV[2] { gone[$1] = 1; next }
FNR == 1 { if (l != "") { if (s != "") die("no sector field for " s " in " l); close(out) }
  l = FILENAME; sub(/.*\//, "", l); out = OUT "/" l; sub(/\.sexp/, "", l); order[++lists] = l }
/\(symbol / { if (s != "") die("no sector field for " s " in " l); match($0, /\(symbol [^)]+\)/); s = substr($0, RSTART + 8, RLENGTH - 9) }
s != "" && /\(sector / { was = !index($0, "(sector \"\")"); now = was; g = s in gone
  if (!was && (s in lab)) { now = 1; v = lab[s]; if (v == "Real Estate") { now = -1; print l " " s > DROPS }
    sub(/\(sector ""\)/, "(sector " (v ~ /^[A-Za-z]+$/ ? v : "\"" v "\"") ")") }
  count(l, g, was, now); count("*", g, was, now); s = "" }
{ print > out }
END { if (bad) exit 1; if (s != "") die("no sector field for " s " in " l); for (i = 1; i <= lists; i++) print line(order[i], order[i]); print line("all", "*") }
