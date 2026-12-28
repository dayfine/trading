(** The reasons a screened candidate is skipped, as stored in
    {!Weekly_snapshot.screened_skip.reason}.

    The strings are part of the record format: earlier records are read back by
    {!Watchlist}, so changing one changes how old records are followed. *)

val wrong_side : string
(** ["stop on wrong side of entry"]. *)

val no_daily_bar : string
(** ["no daily bar"]: the entry walk had no bar to decide on. *)

val fallback_stop : string
(** ["fallback stop"]: no structural level was found, so the stop is a fixed
    distance from entry. *)

val too_wide : drop_threshold:float -> string
(** ["stop > N% from entry"], [N] being [drop_threshold] in percent. *)

val stop_marks_failure : string -> bool
(** [stop_marks_failure reason] is whether a skip's recorded stop is a level
    whose breach says the setup failed. [false] for {!no_daily_bar} and
    {!fallback_stop}, whose stops come from no chart level, and for
    {!wrong_side}, whose stop (structural or not) sits beyond the trigger, so
    price is already past it before the trigger is reached. [true] otherwise,
    notably for {!too_wide}, whose stop is structural when
    [require_structural_stop] is on (as in the weekly configs). *)
