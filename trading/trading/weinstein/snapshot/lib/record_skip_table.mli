(** The "Screened, record would skip" section's content, shared by
    {!Report_renderer} and {!Html_report_renderer} so the two cannot drift
    (issue #3726).

    The section lists {!Weekly_snapshot.t.record_would_skip}: one row per
    candidate the record would not place, with no shares and no order. Both
    renderers emit it unconditionally, ["(none)"] when it is empty, like every
    other section. *)

val title : string
(** ["Screened, record would skip"]. *)

val columns : string list
(** Symbol, Side, Entry, Stop, Stop distance, Reason. *)

val cells : Weekly_snapshot.screened_skip -> string list
(** The row's cells, unescaped, in {!columns} order: prices as ["$12.34"], the
    distance as a percent with one decimal (["18.0%"]). *)
