(** Aspect F of the strategy profile: deployment by macro trend state. Pure.

    [equity_curve.csv] carries only the total portfolio value, so the invested
    share is rebuilt from [trades.csv] open intervals, in two ways: at cost
    basis (an approximation that understates exposure once winners grow), and
    marked to market on the symbols' daily adjusted closes. *)

open Core

val invested_pct :
  equity:(Date.t * float) list ->
  Profile_types.trade list ->
  (Date.t * float) list
(** Per equity date, the sum of [quantity * entry_price] over trades with
    [entry_date <= d < exit_date], as a percent of that day's portfolio value
    ({e at cost}). *)

val marked_invested_pct :
  equity:(Date.t * float) list ->
  bars:(string -> (Date.t * float) list option) ->
  Profile_types.trade list ->
  (Date.t * float) list * int
(** Same open/close convention as {!invested_pct}, but each open trade is worth
    [quantity * entry_price * adj(d) / adj(entry_date)] where [adj] is the
    symbol's daily adjusted close, so splits do not show as a drop. The small
    dividend drift baked into adjusted closes is accepted. [bars symbol] gives
    date-ascending adjusted closes. A day without a bar carries the last known
    adjusted close forward. A trade whose bars are [None], or have no bar on or
    before its entry date (or a non-positive one), is valued at cost; the second
    component counts those trades. *)

val deployment :
  ?bars:(string -> (Date.t * float) list option) ->
  equity:(Date.t * float) list ->
  macro:Profile_types.macro_week list ->
  Profile_types.trade list ->
  Profile_types.deployment
(** Aspect F. A day or a week belongs to the trend of the last macro row dated
    on or before it (for a week's return: on or before the week's starting
    Friday). Days and weeks before the first macro row are counted overall but
    in no state. The marked fields and [n_cost_fallback_trades] come from
    {!marked_invested_pct} when [bars] is given; otherwise they are [None] and
    [0]. *)
