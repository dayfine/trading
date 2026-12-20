; Shorts watch profile (issue #3849): layered ON TOP of record-config-overrides.sexp.
; weekly.sh (WEEKLY_PROFILE=shorts) writes the record file followed by this one into
; the work dir and passes the result as --config-overrides; this line replaces the
; record's enable_short_side false and nothing else.
;
; The record trades no shorts, so its weekly run lists none. This profile exists to
; list the short candidates and carry their resting tickets week to week (the
; standing-ticket table), as a watch list. It is not a tested edge: the 10-03..10-13
; shorts screens were all NO-BUILD. Universe floors are the record's ($5 / $1M ADV).
((enable_short_side true))
