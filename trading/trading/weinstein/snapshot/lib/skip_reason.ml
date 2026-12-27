open Core

let wrong_side = "stop on wrong side of entry"
let no_daily_bar = "no daily bar"
let fallback_stop = "fallback stop"

let too_wide ~drop_threshold =
  sprintf "stop > %g%% from entry" (drop_threshold *. 100.0)

let _without_failure_level = [ wrong_side; no_daily_bar; fallback_stop ]

let stop_marks_failure reason =
  not (List.mem _without_failure_level reason ~equal:String.equal)
