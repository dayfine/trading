; Shorts watch profile (issue #3849): layered ON TOP of record-config-overrides.sexp.
; weekly.sh (WEEKLY_PROFILE=shorts) writes the record file followed by this one into
; the work dir and passes the result as --config-overrides; each line replaces just
; the field it names.
;
; The record run already lists short candidates, but only the screener's top 10, and
; the record-would-skip gate (no structural stop) removes nearly all of them: on
; 2026-12-18 it listed 0 of 287.
; This profile:
;   1. widens the short list to 1000, in effect no cap. The screener cuts to the cap by score before
;      the no-structural-stop names are dropped, so a cap hides names the list exists to show: on
;      2026-12-18, 286 names screened, a cap of 100 listed 1 and no cap listed 8;
;   2. turns on the short side, so the standing-ticket table carries each short's
;      resting sell-stop ticket week to week (#3852) until it fills or is cancelled.
; A watch list, not a tested edge: the 10-03..10-13 shorts screens were all NO-BUILD.
; Universe floors are the record's ($5 / $1M ADV).
((enable_short_side true))
((screening_config ((max_short_candidates 1000))))
