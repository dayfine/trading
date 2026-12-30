# The renamed-ticker rule (dev/plans/symbol-change-2026-12-30.md, "The fix"). File 1: the table symbol_change_scan
# writes. File 2: "LIST SYM" members, LIST = live-<date>. Prints one line per entry to change, for apply-clean.awk:
#   LIST OLD NEW   the list predates the change: name the new ticker instead
#   LIST OLD       the new ticker is on the list already, or the old one is frozen on the list's date: drop it
# A list dated outside history_from .. last_placeholder_date keeps the old ticker: that is another company.
# partial_cover rows only drop the frozen dates. Fails when a new ticker is itself replaced, or an entry has two names.
function die(m) { print "renames.awk: " m > "/dev/stderr"; bad = 1; exit 1 }
BEGIN { FS = "," }
FILENAME == ARGV[1] {
  if (FNR == 1) { for (i = 1; i <= NF; i++) c[$i] = i
    if (!(("old_symbol" in c) && ("history_from" in c) && ("change_date" in c) && ("last_placeholder_date" in c) && ("successor" in c) && ("class" in c))) die("the table lacks a column")
    next }
  k = $c["class"]; if (k != "substitute" && k != "partial_cover") next
  o = $c["old_symbol"]; m = ++n[o]
  from[o, m] = $c["history_from"]; chg[o, m] = $c["change_date"]; last[o, m] = $c["last_placeholder_date"]
  to[o, m] = k == "substitute" ? $c["successor"] : ""
  if (k == "substitute") { olds[o] = 1; news[$c["successor"]] = 1 }
  next
}
FNR == 1 { for (s in news) if (s in olds) die(s " replaces a ticker and is itself replaced: point the older row at the newest ticker, or drop the row, then rerun"); FS = " "; $0 = $0 }
{ line[++rows] = $0; on[$1, $2] = 1 }
END {
  if (bad) exit 1
  for (r = 1; r <= rows; r++) {
    split(line[r], f, " "); l = f[1]; o = f[2]; d = substr(l, 6); act = ""; name = ""
    for (m = 1; m <= n[o]; m++) {
      if (d >= chg[o, m] && d <= last[o, m]) act = "drop"
      else if (to[o, m] != "" && d >= from[o, m] && d < chg[o, m]) {
        if (name != "" && name != to[o, m]) die(l " " o " has two new names")
        name = to[o, m]
      }
    }
    if (act == "" && name == "") continue
    if (act == "" && !((l, name) in on) && !((l, name) in used)) { used[l, name] = 1; print l, o, name }
    else print l, o
  }
}
