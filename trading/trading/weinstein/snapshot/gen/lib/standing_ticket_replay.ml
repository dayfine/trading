open Core
open Weinstein_snapshot
module Bar_reader = Weinstein_strategy.Bar_reader

type week = {
  macro : Macro.result;
  sector_map : (string, Screener.sector_context) Hashtbl.t;
  stocks : Stock_analysis.t list;
  snapshot : extra_held:string list -> Weekly_snapshot.t;
}

let _days_per_week = 7

let _stage_table (stocks : Stock_analysis.t list) =
  let stage_of = String.Table.create () in
  List.iter stocks ~f:(fun (a : Stock_analysis.t) ->
      Hashtbl.set stage_of ~key:a.ticker ~data:a.stage);
  stage_of

(* This review date's resting-ticket review inputs: the macro suspension and the
   F2 re-screen, both the strategy's own predicates over this week's reads. *)
let _review_of ~config ~date (w : week) : Standing_tickets.review =
  let config = Standing_tickets.library_config config in
  let stage_of = _stage_table w.stocks in
  let still_qualifies ~symbol ~side =
    Weinstein_strategy.Entry_ticket_requalify.still_qualifies ~config
      ~macro_result:w.macro ~sector_map:w.sector_map
      ~stage:(Hashtbl.find stage_of symbol)
      ~side ~symbol
  in
  {
    date;
    macro = w.macro;
    suspends =
      Weinstein_strategy.Entry_ticket_suspend.suspends ~config
        ~macro_result:w.macro;
    still_qualifies;
  }

(* One review date, in the strategy's order: the day's fills, the ticket review,
   then the screen with every ticket symbol held. Returns the reviewed ledger and
   the date's snapshot (no standing rows yet). *)
let _review_step ~config ~bar_reader ~week_at ~date ledger =
  let filled = Standing_tickets.fill_through ~config ~bar_reader ~date ledger in
  let week = week_at date in
  let reviewed =
    Standing_tickets.review ~config ~bar_reader
      (_review_of ~config ~date week)
      filled
  in
  let extra_held =
    Standing_tickets.screen_held ~before:filled ~after:reviewed
  in
  (reviewed, week.snapshot ~extra_held)

(* The day the list of [friday]'s week was dated: the primary index's last bar
   through [friday], when that bar ends its week. That is [friday] itself, or
   the last session before it when the exchange was closed that Friday. [None]
   when the index just lacks the bar: that week had no review. *)
let _review_day_of_week ~(config : Weinstein_strategy.config) ~bar_reader friday
    =
  Bar_reader.daily_bars_for bar_reader ~symbol:config.indices.primary
    ~as_of:friday
  |> List.last
  |> Option.map ~f:(fun (b : Types.Daily_price.t) -> b.date)
  |> Option.filter ~f:(fun date ->
      Date.diff friday date < _days_per_week
      && Weinstein_strategy.Exchange_calendar.is_last_trading_day_of_week date)

(* The weeks back a ticket can still be standing: the long clock, or the short
   clock ([short_entry_order_max_rest_weeks]) when shorts rest and it is longer. *)
let _window_weeks (config : Weinstein_strategy.config) =
  let long_weeks = config.entry_order_max_rest_weeks in
  match config.short_entry_order_max_rest_weeks with
  | Some short_weeks when config.enable_short_side ->
      Int.max long_weeks short_weeks
  | Some _ | None -> long_weeks

(* The Friday of [date]'s Monday-to-Sunday week. *)
let _friday_of_week date =
  let weekday d = Day_of_week.iso_8601_weekday_number d in
  Date.add_days date (weekday Day_of_week.Fri - weekday (Date.day_of_week date))

(* The earlier review days a ticket still standing on [as_of] can have been
   placed on: {!_window_weeks} back, oldest first. Counted from the Friday of
   [as_of]'s week, so a list dated Thursday in a holiday week still replays the
   earlier weeks' own review days. *)
let _earlier_review_dates ~(config : Weinstein_strategy.config) ~bar_reader
    ~as_of =
  let this_friday = _friday_of_week as_of in
  List.range ~stride:(-1) (_window_weeks config) 0
  |> List.map ~f:(fun k -> Date.add_days this_friday (-(k * _days_per_week)))
  |> List.filter_map ~f:(_review_day_of_week ~config ~bar_reader)

(* The ledger entering [as_of]: every earlier review date replayed, each
   placing its actionable longs. *)
let _ledger_before ~config ~bar_reader ~as_of ~week_at =
  let step ledger date =
    let reviewed, snapshot =
      _review_step ~config ~bar_reader ~week_at ~date ledger
    in
    Standing_tickets.place ~config ~bar_reader ~date
      ~shorts:snapshot.short_candidates snapshot.long_candidates reviewed
  in
  List.fold (_earlier_review_dates ~config ~bar_reader ~as_of) ~init:[] ~f:step

let _unbounded_clock_warning =
  "standing tickets not computed: entry_order_max_rest_weeks <= 0 leaves the \
   resting-ticket clock unbounded"

let _with_warning (snapshot : Weekly_snapshot.t) =
  { snapshot with warnings = snapshot.warnings @ [ _unbounded_clock_warning ] }

let _replayed ~config ~bar_reader ~as_of ~week_at =
  let ledger = _ledger_before ~config ~bar_reader ~as_of ~week_at in
  let reviewed, snapshot =
    _review_step ~config ~bar_reader ~week_at ~date:as_of ledger
  in
  { snapshot with standing_tickets = Standing_tickets.rows ~as_of reviewed }

let generate ~(config : Weinstein_strategy.config) ~bar_reader ~as_of ~week_at =
  if not (Standing_tickets.armed config) then
    (week_at as_of).snapshot ~extra_held:[]
  else if config.entry_order_max_rest_weeks <= 0 then
    _with_warning ((week_at as_of).snapshot ~extra_held:[])
  else _replayed ~config ~bar_reader ~as_of ~week_at
