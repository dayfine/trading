(** Aspect F of the strategy profile: deployment by macro trend state. Pure.

    [equity_curve.csv] carries only the total portfolio value, so the invested
    share is rebuilt from [trades.csv] open intervals at cost basis, an
    approximation. *)

open Core

val invested_pct :
  equity:(Date.t * float) list ->
  Profile_types.trade list ->
  (Date.t * float) list
(** Per equity date, the sum of [quantity * entry_price] over trades with
    [entry_date <= d < exit_date], as a percent of that day's portfolio value
    ({e at cost}). *)

val deployment :
  equity:(Date.t * float) list ->
  macro:Profile_types.macro_week list ->
  Profile_types.trade list ->
  Profile_types.deployment
(** Aspect F. A day or a week belongs to the trend of the last macro row dated
    on or before it (for a week's return: on or before the week's starting
    Friday). Days and weeks before the first macro row are counted overall but
    in no state. *)
