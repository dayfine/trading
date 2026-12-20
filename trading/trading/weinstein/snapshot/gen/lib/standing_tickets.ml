open Core
open Weinstein_snapshot
module Bar_reader = Weinstein_strategy.Bar_reader
module Position = Trading_strategy.Position

type ticket = {
  symbol : string;
  side : Trading_base.Types.position_side;
  placed : Date.t;
  entry : float;
  limit : float;
  stop : float;
  shares : int;
  next_check : Date.t;
  suspended : bool;
}
[@@deriving sexp, eq, show]

type t = ticket list

type review = {
  date : Date.t;
  macro : Macro.result;
  suspends : bool;
  still_qualifies :
    symbol:string -> side:Trading_base.Types.position_side -> bool;
}

(* [entry_extension_max_pct] is in percentage points. *)
let _pct_to_fraction = 100.0
let _days_per_week = 7

let armed (config : Weinstein_strategy.config) =
  config.enable_sim_entry_stoplimit
  && Float.(config.entry_extension_max_pct > 0.0)

(* The ticket predicates take the library config record, of which
   [Weinstein_strategy.config] is a re-declared twin: cross over by sexp, as
   [Snapshot_macro] does. *)
let library_config (config : Weinstein_strategy.config) =
  Weinstein_strategy.Weinstein_strategy_config.config_of_sexp
    (Weinstein_strategy.sexp_of_config config)

(* Every reconciliation class carries a ticket, [Extended] included: the
   simulator places its [StopLimit (E, cap)] too, and it fills if price returns
   into the band (#2404). Candidates the record would skip are already out of
   the long list ([Record_skip_gate]). *)
let actionable (c : Weekly_snapshot.candidate) = c.sized_shares > 0
let held_symbols (t : t) = List.map t ~f:(fun tk -> tk.symbol)

let _live_symbols (t : t) =
  List.filter_map t ~f:(fun tk -> if tk.suspended then None else Some tk.symbol)

let screen_held ~before ~after =
  List.dedup_and_sort ~compare:String.compare
    (_live_symbols before @ held_symbols after)

let _daily ~bar_reader ~symbol ~date =
  Bar_reader.daily_bars_for bar_reader ~symbol ~as_of:date

let _last_close ~bar_reader ~symbol ~date =
  _daily ~bar_reader ~symbol ~date
  |> List.last
  |> Option.map ~f:(fun (b : Types.Daily_price.t) -> b.close_price)

(* [Entry_walk]: the order rests at the graded breakout level [E] when
   [sim_entry_trigger_at_suggested] is armed (with the StopLimit family), else
   at the most recent close. The rule is side-agnostic. *)
let _trigger ~(config : Weinstein_strategy.config) ~bar_reader ~date
    (c : Weekly_snapshot.candidate) =
  if config.sim_entry_trigger_at_suggested then c.entry
  else
    Option.value
      (_last_close ~bar_reader ~symbol:c.symbol ~date)
      ~default:c.entry

(* The first daily bar a ticket placed (or re-issued) on [date] is checked
   against: the next session under [sim_entry_stoplimit_fresh_bar_only], else
   the placement day's own bar, which the simulator's Saturday step re-reads. *)
let _first_check ~(config : Weinstein_strategy.config) date =
  if config.sim_entry_stoplimit_fresh_bar_only then Date.add_days date 1
  else date

(* The do-not-chase cap, one [entry_extension_max_pct] past the trigger in the
   trade's own direction: [Order_generator._entry_order_type]'s arithmetic. *)
let _cap ~(config : Weinstein_strategy.config) ~side entry =
  let frac = config.entry_extension_max_pct /. _pct_to_fraction in
  match (side : Trading_base.Types.position_side) with
  | Long -> entry *. (1.0 +. frac)
  | Short -> entry *. (1.0 -. frac)

let _ticket_of ~(config : Weinstein_strategy.config) ~bar_reader ~date ~side
    (c : Weekly_snapshot.candidate) =
  let entry = _trigger ~config ~bar_reader ~date c in
  {
    symbol = c.symbol;
    side;
    placed = date;
    entry;
    limit = _cap ~config ~side entry;
    stop = c.stop;
    shares = c.sized_shares;
    next_check = _first_check ~config date;
    suspended = false;
  }

(* [eligible] candidates not yet holding a ticket, as tickets on [side]. *)
let _fresh ~config ~bar_reader ~date ~side ~eligible ~(held : t) candidates =
  let held = String.Set.of_list (held_symbols held) in
  List.filter candidates ~f:(fun (c : Weekly_snapshot.candidate) ->
      eligible c && not (Set.mem held c.symbol))
  |> List.map ~f:(_ticket_of ~config ~bar_reader ~date ~side)

let place ?(shorts = []) ~(config : Weinstein_strategy.config) ~bar_reader ~date
    candidates (t : t) =
  let t =
    t
    @ _fresh ~config ~bar_reader ~date ~side:Long ~eligible:actionable ~held:t
        candidates
  in
  if not config.enable_short_side then t
  else
    t
    @ _fresh ~config ~bar_reader ~date ~side:Short
        ~eligible:(fun _ -> true)
        ~held:t shorts

(* The ticket as the strategy's [Entering] position, so the strategy's own
   cancel predicates can be asked about it. The id is the symbol: one ticket per
   symbol. *)
let _reasoning = Position.ManualDecision { description = "standing ticket" }

(* [Position] refuses a zero target, and the snapshot leaves shorts unsized:
   such a ticket is asked about as a one-share position. No cancel predicate
   reads the quantity. *)
let _unsized_quantity = 1.0

let _target_quantity (tk : ticket) =
  if tk.shares > 0 then Float.of_int tk.shares else _unsized_quantity

let _create_entering (tk : ticket) =
  Position.CreateEntering
    {
      symbol = tk.symbol;
      side = tk.side;
      target_quantity = _target_quantity tk;
      entry_price = tk.entry;
      reasoning = _reasoning;
    }

let _position (tk : ticket) : Position.t option =
  let transition : Position.transition =
    { position_id = tk.symbol; date = tk.placed; kind = _create_entering tk }
  in
  Result.ok (Position.create_entering transition)

let _positions tickets =
  List.filter_map tickets ~f:_position
  |> List.map ~f:(fun (p : Position.t) -> (p.id, p))
  |> String.Map.of_alist_reduce ~f:(fun first _ -> first)

let _cancelled_ids (transitions : Position.transition list) =
  List.map transitions ~f:(fun tr -> tr.position_id) |> String.Set.of_list

(* The entry order's side: a long buys, a short sells. *)
let _order_side (tk : ticket) =
  match tk.side with
  | Long -> Trading_base.Types.Buy
  | Short -> Trading_base.Types.Sell

(* {b Fill}: the engine's OHLC pre-check for the [StopLimit (E, cap)] entry —
   a buy-stop for a long, a sell-stop for a short. *)
let _fills (tk : ticket) (bar : Types.Daily_price.t) =
  Trading_engine.Price_path.might_fill
    {
      symbol = tk.symbol;
      open_price = bar.open_price;
      high_price = bar.high_price;
      low_price = bar.low_price;
      close_price = bar.close_price;
    }
    (_order_side tk)
    (Trading_base.Types.StopLimit (tk.entry, tk.limit))

(* {b Split while resting}: the strategy's cancel, asked on [bar]'s date. *)
let _split_on ~bar_reader ~date ~symbol =
  Weinstein_strategy.Stops_split_runner.detect_split ~bar_reader ~symbol
    ~as_of:date ()

let _splits ~(config : Weinstein_strategy.config) ~bar_reader (tk : ticket)
    (bar : Types.Daily_price.t) =
  let cancels () =
    Weinstein_strategy.Split_ticket_cancel.cancellations
      ~positions:(_positions [ tk ])
      ~split_factor:(_split_on ~bar_reader ~date:bar.date)
      ~current_date:bar.date
  in
  config.cancel_resting_entry_on_split && not (List.is_empty (cancels ()))

(* {b Delisted}: the series' marker is strictly before [date]. *)
let _delisted bars ~date =
  List.find_map bars ~f:(fun (b : Types.Daily_price.t) -> b.active_through)
  |> Option.exists ~f:(fun marker -> Date.( < ) marker date)

let _survives_days ~config ~bar_reader ~date (tk : ticket) =
  let bars = _daily ~bar_reader ~symbol:tk.symbol ~date in
  (not (_delisted bars ~date))
  && List.for_all bars ~f:(fun (b : Types.Daily_price.t) ->
      Date.( < ) b.date tk.next_check
      || ((not (_fills tk b)) && not (_splits ~config ~bar_reader tk b)))

let fill_through ~config ~bar_reader ~date (t : t) =
  List.filter_map t ~f:(fun tk ->
      if tk.suspended then Some tk
      else if _survives_days ~config ~bar_reader ~date tk then
        Some { tk with next_check = Date.add_days date 1 }
      else None)

(* {b Clock TTL + re-screen + the #3218 short levers}: the strategy's own
   resting-ticket cancels over the live tickets. With no short ticket in the
   ledger this is exactly [Entry_ticket_ttl.run] (the short macro pass only
   touches shorts, and the short clock override only re-partitions them); the
   frozen-[E] table is a fresh one, as the ledger keeps no pins. *)
let _f2_cancels ~config (r : review) live =
  Weinstein_strategy.Short_ticket_policy.run (library_config config)
    ~macro_result:r.macro
    ~pending_entry_e:(Weinstein_strategy.Entry_freeze.create ())
    ~positions:(_positions live) ~still_qualifies:r.still_qualifies
    ~current_date:r.date
  |> _cancelled_ids

(* The clock alone, for a suspended ticket (it is not a position, so the
   re-screen does not reach it; the suspension prunes it on the same clock).
   Only longs are ever suspended. *)
let _always_qualifies ~symbol:_ ~side:_ = true

let _clock_expired ~(config : Weinstein_strategy.config) ~date (tk : ticket) =
  let cancels =
    Weinstein_strategy.Entry_ticket_ttl.cancellations ~rescreen:false
      ~max_rest_weeks:config.entry_order_max_rest_weeks
      ~positions:(_positions [ tk ]) ~still_qualifies:_always_qualifies
      ~current_date:date
  in
  not (List.is_empty cancels)

(* #3126: the close already trades above a suspended ticket's trigger. *)
let _above_market ~bar_reader ~date (tk : ticket) =
  _last_close ~bar_reader ~symbol:tk.symbol ~date
  |> Option.exists ~f:(fun close -> Float.( > ) close tk.entry)

(* The #2976 suspension withdraws resting {b long} tickets only
   ([Entry_ticket_suspend]); a short ticket keeps resting through it. *)
let _review_live ~cancelled (r : review) (tk : ticket) =
  if Set.mem cancelled tk.symbol then None
  else
    match tk.side with
    | Long when r.suspends -> Some { tk with suspended = true }
    | Long | Short -> Some tk

let _review_suspended ~config ~bar_reader (r : review) (tk : ticket) =
  if _clock_expired ~config ~date:r.date tk then None
  else if r.suspends then Some tk
  else if _above_market ~bar_reader ~date:r.date tk then None
  else
    Some { tk with suspended = false; next_check = _first_check ~config r.date }

let review ~config ~bar_reader (r : review) (t : t) =
  let cancelled =
    _f2_cancels ~config r (List.filter t ~f:(fun tk -> not tk.suspended))
  in
  List.filter_map t ~f:(fun tk ->
      if tk.suspended then _review_suspended ~config ~bar_reader r tk
      else _review_live ~cancelled r tk)

let _side_label : Trading_base.Types.position_side -> string = function
  | Long -> "long"
  | Short -> "short"

let _row ~as_of (tk : ticket) : Weekly_snapshot.standing_ticket =
  {
    symbol = tk.symbol;
    placed = tk.placed;
    weeks_standing = Date.diff as_of tk.placed / _days_per_week;
    entry = tk.entry;
    stop = tk.stop;
    shares = tk.shares;
    ticket_side = _side_label tk.side;
  }

let rows ~as_of (t : t) =
  List.filter t ~f:(fun tk -> not tk.suspended) |> List.map ~f:(_row ~as_of)
