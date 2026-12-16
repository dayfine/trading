(** TSV rendering of one Friday's macro reading for [macro_dump.exe].

    A row is the date, the composite trend, the breadth state, the confidence
    score, and then, for each of the five indicators the macro analyzer reads
    ({!indicator_names}, in that order), its signal, weight and detail. The
    column set is fixed so 26 years of rows line up: an indicator missing from a
    result renders as [na] in all three of its columns. *)

val indicator_names : string list
(** The {!Macro.indicator_reading.name}s, in column order: ["Index Stage"],
    ["A-D Line"], ["Momentum Index"], ["NH-NL"], ["Global Markets"]. *)

val header : string
(** The tab-separated header line (no trailing newline): [date], [trend],
    [breadth_state], [confidence], then [<slug>_signal], [<slug>_weight],
    [<slug>_detail] for each indicator, with slugs [index_stage], [ad_line],
    [momentum], [nh_nl], [global]. *)

val render : date:Core.Date.t -> Macro.result -> string
(** [render ~date result] is the tab-separated row for [result] (no trailing
    newline), in {!header}'s column order. Confidence prints with 4 decimals,
    weights with 2; a signal prints as [Bullish] / [Bearish] / [Neutral]. Tabs
    and newlines inside a detail become spaces so the row stays one TSV line. *)
