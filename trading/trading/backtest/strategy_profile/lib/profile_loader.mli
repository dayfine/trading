(** Read one run cell's artefacts and the index bars into {!Profile_types}.

    A cell is named by its file prefix: [<prefix>-equity_curve.csv],
    [<prefix>-trades.csv], [<prefix>-macro_trend.sexp] and
    [<prefix>-summary.sexp], the layout the experiment chains commit. The
    parsers are exposed so tests can feed them synthetic text. *)

open Core

val parse_equity_csv : string list -> (Date.t * float) list
(** [parse_equity_csv lines] parses a [date,portfolio_value] CSV (header first).
    Raises on a malformed row. *)

val parse_trades_csv : string list -> Profile_types.trade list
(** [parse_trades_csv lines] parses [trades.csv] by header name, so extra or
    reordered columns are fine. Required columns: [symbol], [entry_date],
    [exit_date], [days_held], [entry_price], [quantity], [pnl_dollars],
    [pnl_percent]; [entry_stop] is optional (missing or blank -> [None]). Raises
    when a required column is missing or a value does not parse. *)

val parse_macro_sexp : Sexp.t -> Profile_types.macro_week list
(** [parse_macro_sexp sexp] reads the list of
    [((date D) (trend T) (breadth_state B))] rows, ignoring fields other than
    [date] and [trend]. Sorted by date. *)

val parse_summary_sexp : Sexp.t -> Profile_types.pain
(** [parse_summary_sexp sexp] reads aspect E from the [metrics] list of a
    [summary.sexp]: keys whose last dot-separated segment is [maxdrawdown],
    [ulcerindex], [timeindrawdownpct] or [maxdrawdowndurationdays]. A key not
    present gives [None]. *)

val load_cell_exn :
  arm:string -> seed:string -> prefix:string -> Profile_types.cell
(** [load_cell_exn ~arm ~seed ~prefix] reads the four files named above. The
    equity curve and trades are required; a missing macro file gives an empty
    macro list and a missing summary gives an all-[None] pain record. *)

val bars_lookup : data_dir:string -> string -> (Date.t * float) list option
(** [bars_lookup ~data_dir] is a memoizing lookup of a symbol's adjusted closes
    (as {!load_index_exn}); [None] when the symbol cannot be read. A symbol with
    no [data.csv] is [None] without touching [data_dir] (no directory is created
    for it). *)

val load_index_exn : data_dir:string -> symbol:string -> (Date.t * float) list
(** [load_index_exn ~data_dir ~symbol] reads [symbol]'s daily adjusted closes
    from the CSV bar store under [data_dir], date-ascending. Raises when the
    symbol cannot be read. *)
