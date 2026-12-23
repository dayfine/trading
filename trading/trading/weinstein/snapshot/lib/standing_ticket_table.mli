(** The "Standing tickets" section's content, shared by {!Report_renderer} and
    {!Html_report_renderer} so the two cannot drift (issue #3825).

    The section lists {!Weekly_snapshot.t.standing_tickets}: entry orders from
    earlier Fridays the simulator would still hold resting this week. Unlike the
    other sections it is emitted only when non-empty, so a week with no standing
    ticket renders exactly as before the field existed. *)

val title : string
(** ["Standing tickets from earlier weeks"]. *)

val columns : string list
(** Symbol, Placed, Weeks standing, Entry, Stop, Shares. *)

val symbol_label : Weekly_snapshot.standing_ticket -> string
(** The symbol, suffixed [" (short)"] for a short ticket (issue #3849); a long
    ticket is the bare symbol, as before the side existed. *)

val cells : Weekly_snapshot.standing_ticket -> string list
(** The row's cells, unescaped, in {!columns} order: {!symbol_label}, prices as
    ["$12.34"], the placement date as [YYYY-MM-DD], and ["unsized"] for a ticket
    with no sized shares (the snapshot does not size shorts). *)
