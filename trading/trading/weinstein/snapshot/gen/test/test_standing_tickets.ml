(** Tests for {!Standing_tickets} (issue #3825): a ticket placed on an earlier
    Friday that is unfilled and still valid is listed; one that filled, one past
    the TTL clock, and one retired by each of the strategy's and simulator's
    cancels is not.

    Every case places one ticket for [XYZ] on Friday 2024-01-05 at [E = 110] and
    plays the weekly reviews forward on hand-built daily bars that trade flat at
    100 unless the case says otherwise. *)

open Core
open OUnit2
open Matchers
open Weinstein_snapshot
module Bar_reader = Weinstein_strategy.Bar_reader
module ST = Weinstein_snapshot_gen.Standing_tickets

let _symbol = "XYZ"
let _placed = Date.of_string "2024-01-05"
let _entry = 110.0
let _stop = 95.0
let _shares = 50

let _bar ?(active_through = None) ?(adjusted_ratio = 1.0) ~date ~high ~low
    ~close () : Types.Daily_price.t =
  {
    date;
    open_price = close;
    high_price = high;
    low_price = low;
    close_price = close;
    volume = 1_000_000;
    adjusted_close = close *. adjusted_ratio;
    active_through;
  }

let _weekdays ~from ~until =
  List.init (Date.diff until from + 1) ~f:(Date.add_days from)
  |> List.filter ~f:(fun d -> Date.is_weekday d)

(* Flat bars at 100 from 2024-01-02 to [until]; [override date] replaces one. *)
let _flat_bars ?(override = fun _ -> None) ?(active_through = None) ~until () =
  _weekdays ~from:(Date.of_string "2024-01-02") ~until
  |> List.map ~f:(fun date ->
      match override date with
      | Some bar -> bar
      | None -> _bar ~active_through ~date ~high:101.0 ~low:99.0 ~close:100.0 ())

let _reader bars = Bar_reader.of_in_memory_bars [ (_symbol, bars) ]

let _config =
  let base =
    Weinstein_snapshot_gen.Generator_config.base
      ~ticker_sectors:[ (_symbol, "Information Technology") ]
      ~index_symbol:"IDX"
  in
  {
    base with
    enable_sim_entry_stoplimit = true;
    entry_extension_max_pct = 2.0;
    sim_entry_trigger_at_suggested = true;
    sim_entry_stoplimit_fresh_bar_only = true;
    entry_order_max_rest_weeks = 52;
    enable_entry_ticket_rescreen = false;
    cancel_resting_entry_on_split = false;
  }

let _candidate ?(shares = _shares)
    ?(reconciliation = Entry_reconciliation.Not_reconciled) () :
    Weekly_snapshot.candidate =
  {
    symbol = _symbol;
    score = 80.0;
    grade = "A";
    entry = _entry;
    stop = _stop;
    sector = "Information Technology";
    rationale = "test";
    rs_vs_spy = None;
    resistance_grade = None;
    sized_shares = shares;
    sized_position_value = 0.0;
    sized_position_pct = 0.0;
    sized_risk_amount = 0.0;
    sizing_note = None;
    stop_is_structural = true;
    data_suspect = false;
    reconciliation;
    score_components = [];
  }

(* A macro read with [trend]; only [trend] is read by the ticket review. *)
let _macro trend : Macro.result =
  {
    index_stage =
      {
        stage = Weinstein_types.Stage4 { weeks_declining = 3 };
        ma_value = 100.0;
        ma_direction = Weinstein_types.Declining;
        ma_slope_pct = -0.01;
        transition = None;
        above_ma_count = 0;
      };
    indicators = [];
    trend;
    breadth_state = Weinstein_types.Bearish_breadth;
    confidence = 0.8;
    regime_changed = false;
    rationale = [ "fixture" ];
  }

let _review ?(suspends = false) ?(qualifies = true) ?(short_qualifies = true)
    ?(trend = Weinstein_types.Bearish) date : ST.review =
  {
    date = Date.of_string date;
    macro = _macro trend;
    suspends;
    still_qualifies =
      (fun ~symbol:_ ~(side : Trading_base.Types.position_side) ->
        match side with Long -> qualifies | Short -> short_qualifies);
  }

(* Place on [_placed], then fill and review on each review date in turn. *)
let _run ?(config = _config) ?(candidates = [ _candidate () ]) ?shorts ~bars
    reviews =
  let bar_reader = _reader bars in
  let ledger =
    ST.place ?shorts ~config ~bar_reader ~date:_placed candidates []
  in
  List.fold reviews ~init:ledger ~f:(fun ledger (r : ST.review) ->
      ST.fill_through ~config ~bar_reader ~date:r.date ledger
      |> ST.review ~config ~bar_reader r)

let _symbols_at ~as_of ledger =
  List.map
    (ST.rows ~as_of:(Date.of_string as_of) ledger)
    ~f:(fun (r : Weekly_snapshot.standing_ticket) -> r.symbol)

let _three_weeks =
  [ _review "2024-01-12"; _review "2024-01-19"; _review "2024-01-26" ]

let _until = Date.of_string "2024-01-26"

let test_unfilled_valid_ticket_is_listed _ =
  let ledger = _run ~bars:(_flat_bars ~until:_until ()) _three_weeks in
  assert_that
    (ST.rows ~as_of:_until ledger)
    (elements_are
       [
         equal_to
           ({
              symbol = _symbol;
              placed = _placed;
              weeks_standing = 3;
              entry = _entry;
              stop = _stop;
              shares = _shares;
              ticket_side = "long";
            }
             : Weekly_snapshot.standing_ticket);
       ])

(* A bar whose high reaches E and whose low is inside the cap fills it. *)
let test_filled_ticket_is_not_listed _ =
  let fill_day = Date.of_string "2024-01-17" in
  let override d =
    if Date.equal d fill_day then
      Some (_bar ~date:d ~high:111.0 ~low:99.0 ~close:110.5 ())
    else None
  in
  let ledger =
    _run ~bars:(_flat_bars ~override ~until:_until ()) _three_weeks
  in
  assert_that (_symbols_at ~as_of:"2024-01-26" ledger) is_empty

(* Under [sim_entry_stoplimit_fresh_bar_only] the placement Friday's own bar
   traded before the ticket existed, so a cross on it does not fill. *)
let test_cross_on_placement_bar_does_not_fill _ =
  let override d =
    if Date.equal d _placed then
      Some (_bar ~date:d ~high:111.0 ~low:99.0 ~close:100.0 ())
    else None
  in
  let ledger =
    _run ~bars:(_flat_bars ~override ~until:_until ()) _three_weeks
  in
  assert_that (_symbols_at ~as_of:"2024-01-26" ledger) (equal_to [ _symbol ])

(* A bar that gaps past the do-not-chase cap and never trades back is no fill:
   the order keeps resting. *)
let test_gap_past_cap_keeps_ticket _ =
  let gap_day = Date.of_string "2024-01-17" in
  let override d =
    if Date.equal d gap_day then
      Some (_bar ~date:d ~high:130.0 ~low:125.0 ~close:126.0 ())
    else None
  in
  let ledger =
    _run ~bars:(_flat_bars ~override ~until:_until ()) _three_weeks
  in
  assert_that (_symbols_at ~as_of:"2024-01-26" ledger) (equal_to [ _symbol ])

(* The clock: placed on week 0, it survives review week [max_rest_weeks] and
   is cancelled at week [max_rest_weeks + 1]. *)
let test_ticket_past_ttl_is_not_listed _ =
  let config = { _config with entry_order_max_rest_weeks = 2 } in
  let bars = _flat_bars ~until:_until () in
  assert_that
    (_symbols_at ~as_of:"2024-01-19"
       (_run ~config ~bars [ _review "2024-01-12"; _review "2024-01-19" ]))
    (equal_to [ _symbol ]);
  assert_that
    (_symbols_at ~as_of:"2024-01-26" (_run ~config ~bars _three_weeks))
    is_empty

(* The F2 re-screen cancels only when armed. *)
let test_rescreen_cancel _ =
  let bars = _flat_bars ~until:_until () in
  let failing =
    [ _review "2024-01-12"; _review ~qualifies:false "2024-01-19" ]
  in
  assert_that
    (_symbols_at ~as_of:"2024-01-19" (_run ~bars failing))
    (equal_to [ _symbol ]);
  assert_that
    (_symbols_at ~as_of:"2024-01-19"
       (_run
          ~config:{ _config with enable_entry_ticket_rescreen = true }
          ~bars failing))
    is_empty

(* A 2:1 split while resting: the raw close halves while the back-adjusted
   series does not move. Cancelled only under [cancel_resting_entry_on_split]. *)
let test_split_cancel _ =
  let split_day = Date.of_string "2024-01-17" in
  let override d =
    if Date.( < ) d split_day then
      Some
        (_bar ~adjusted_ratio:0.5 ~date:d ~high:101.0 ~low:99.0 ~close:100.0 ())
    else Some (_bar ~date:d ~high:51.0 ~low:49.0 ~close:50.0 ())
  in
  let bars = _flat_bars ~override ~until:_until () in
  assert_that
    (_symbols_at ~as_of:"2024-01-26" (_run ~bars _three_weeks))
    (equal_to [ _symbol ]);
  assert_that
    (_symbols_at ~as_of:"2024-01-26"
       (_run
          ~config:{ _config with cancel_resting_entry_on_split = true }
          ~bars _three_weeks))
    is_empty

(* The delisting marker strictly before the review date retires the ticket. *)
let test_delisted_cancel _ =
  let bars =
    _flat_bars
      ~active_through:(Some (Date.of_string "2024-01-18"))
      ~until:(Date.of_string "2024-01-18")
      ()
  in
  assert_that
    (_symbols_at ~as_of:"2024-01-26" (_run ~bars _three_weeks))
    is_empty

(* Macro suspension withdraws the ticket (not listed while suspended), and the
   first admitting review re-issues it at its original placement date. *)
let test_macro_suspension_withdraws_then_reissues _ =
  let bars = _flat_bars ~until:_until () in
  let suspended =
    _run ~bars [ _review "2024-01-12"; _review ~suspends:true "2024-01-19" ]
  in
  assert_that (_symbols_at ~as_of:"2024-01-19" suspended) is_empty;
  assert_that (ST.held_symbols suspended) (equal_to [ _symbol ]);
  let reissued =
    _run ~bars
      [
        _review "2024-01-12";
        _review ~suspends:true "2024-01-19";
        _review "2024-01-26";
      ]
  in
  assert_that
    (ST.rows ~as_of:_until reissued)
    (elements_are
       [
         field
           (fun (r : Weekly_snapshot.standing_ticket) ->
             (r.placed, r.weeks_standing))
           (equal_to (_placed, 3));
       ])

(* A suspended ticket the close now trades above is dropped, not re-issued
   (#3126). *)
let test_suspended_ticket_above_market_is_dropped _ =
  let override d =
    if Date.( >= ) d (Date.of_string "2024-01-22") then
      Some (_bar ~date:d ~high:121.0 ~low:119.0 ~close:120.0 ())
    else None
  in
  let bars = _flat_bars ~override ~until:_until () in
  let ledger =
    _run ~bars
      [
        _review "2024-01-12";
        _review ~suspends:true "2024-01-19";
        _review "2024-01-26";
      ]
  in
  assert_that (ST.held_symbols ledger) is_empty

(* While suspended a ticket is not checked for fills: a bar inside the band
   (high at E, low under the cap) during the suspension leaves it held, and the
   admitting review re-issues it at its placement date. *)
let test_suspended_ticket_does_not_fill _ =
  let band_day = Date.of_string "2024-01-22" in
  let override d =
    if Date.equal d band_day then
      Some (_bar ~date:d ~high:111.0 ~low:105.0 ~close:106.0 ())
    else None
  in
  let ledger =
    _run
      ~bars:(_flat_bars ~override ~until:_until ())
      [
        _review "2024-01-12";
        _review ~suspends:true "2024-01-19";
        _review "2024-01-26";
      ]
  in
  assert_that
    (ST.rows ~as_of:_until ledger)
    (elements_are
       [
         field
           (fun (r : Weekly_snapshot.standing_ticket) ->
             (r.symbol, r.placed, r.weeks_standing))
           (equal_to (_symbol, _placed, 3));
       ])

(* [screen_held]: a ticket the review cancels this week is still held for this
   week's screen; a suspended ticket the review drops above the market is not.
   [OLD] (placed in 2023, past a 2-week clock) is cancelled; [STASH] (suspended,
   trigger 90 under its close of 100) is dropped. *)
let test_screen_held_keeps_cancelled_drops_above_market _ =
  let bar_reader =
    Bar_reader.of_in_memory_bars
      [
        ("OLD", _flat_bars ~until:_until ());
        ("STASH", _flat_bars ~until:_until ());
      ]
  in
  let ticket symbol ~placed ~entry ~suspended : ST.ticket =
    {
      symbol;
      side = Long;
      placed = Date.of_string placed;
      entry;
      limit = entry *. 1.02;
      stop = 80.0;
      shares = 10;
      next_check = _until;
      suspended;
    }
  in
  let before =
    [
      ticket "OLD" ~placed:"2023-12-01" ~entry:110.0 ~suspended:false;
      ticket "STASH" ~placed:"2024-01-12" ~entry:90.0 ~suspended:true;
    ]
  in
  let after =
    ST.review
      ~config:{ _config with entry_order_max_rest_weeks = 2 }
      ~bar_reader (_review "2024-01-26") before
  in
  assert_that (ST.screen_held ~before ~after) (equal_to [ "OLD" ])

(* With [sim_entry_trigger_at_suggested] off the ticket rests at the placement
   close (the strategy's G14 default), not at the candidate's entry. *)
let test_trigger_falls_back_to_placement_close _ =
  let ledger =
    _run
      ~config:{ _config with sim_entry_trigger_at_suggested = false }
      ~bars:(_flat_bars ~until:_until ())
      []
  in
  assert_that
    (ST.rows ~as_of:_placed ledger)
    (elements_are
       [
         field
           (fun (r : Weekly_snapshot.standing_ticket) -> r.entry)
           (float_equal 100.0);
       ])

(* With [sim_entry_stoplimit_fresh_bar_only] off the simulator's Saturday step
   checks the placement Friday's own bar, so a cross on it fills. *)
let test_cross_on_placement_bar_fills_without_fresh_bar_only _ =
  let override d =
    if Date.equal d _placed then
      Some (_bar ~date:d ~high:111.0 ~low:99.0 ~close:100.0 ())
    else None
  in
  let ledger =
    _run
      ~config:{ _config with sim_entry_stoplimit_fresh_bar_only = false }
      ~bars:(_flat_bars ~override ~until:_until ())
      _three_weeks
  in
  assert_that (_symbols_at ~as_of:"2024-01-26" ledger) is_empty

let test_only_actionable_longs_are_placed _ =
  let bar_reader = _reader (_flat_bars ~until:_until ()) in
  let place candidates =
    ST.held_symbols
      (ST.place ~config:_config ~bar_reader ~date:_placed candidates [])
  in
  assert_that (place [ _candidate ~shares:0 () ]) is_empty;
  assert_that (place [ _candidate () ]) (equal_to [ _symbol ])

(* An Extended candidate (close past the cap when placed) carries a ticket, as
   the simulator places it. While every bar stays above the cap it cannot fill;
   once price comes back under the cap without trading the band (a gap down
   below E) it rests as an ordinary buy-stop and is listed. A bar that trades
   into the band fills it. *)
let _extended =
  Entry_reconciliation.Extended
    { close = 120.0; overshoot_pct = 9.1; cap = 112.2 }

let _extended_bars ~band_day =
  let gap_down = Date.of_string "2024-01-15" in
  let override d =
    if Option.exists band_day ~f:(Date.equal d) then
      Some (_bar ~date:d ~high:111.0 ~low:104.0 ~close:105.0 ())
    else if Date.( < ) d gap_down then
      Some (_bar ~date:d ~high:122.0 ~low:118.0 ~close:120.0 ())
    else Some (_bar ~date:d ~high:106.0 ~low:104.0 ~close:105.0 ())
  in
  _flat_bars ~override ~until:_until ()

let test_extended_ticket_that_pulls_back_is_listed _ =
  let candidates = [ _candidate ~reconciliation:_extended () ] in
  assert_that
    (ST.rows ~as_of:_until
       (_run ~candidates ~bars:(_extended_bars ~band_day:None) _three_weeks))
    (elements_are
       [
         equal_to
           ({
              symbol = _symbol;
              placed = _placed;
              weeks_standing = 3;
              entry = _entry;
              stop = _stop;
              shares = _shares;
              ticket_side = "long";
            }
             : Weekly_snapshot.standing_ticket);
       ])

let test_extended_ticket_fills_in_the_band _ =
  let candidates = [ _candidate ~reconciliation:_extended () ] in
  assert_that
    (_symbols_at ~as_of:"2024-01-26"
       (_run ~candidates
          ~bars:(_extended_bars ~band_day:(Some (Date.of_string "2024-01-22")))
          _three_weeks))
    is_empty

(* Under the Market fill model every entry fills on the next bar: nothing
   rests, so the generator computes no standing ticket. *)
let test_market_fill_model_is_not_armed _ =
  assert_that (ST.armed _config) (equal_to true);
  assert_that
    (ST.armed { _config with enable_sim_entry_stoplimit = false })
    (equal_to false);
  assert_that
    (ST.armed { _config with entry_extension_max_pct = 0.0 })
    (equal_to false)

(* {1 Short tickets (issue #3849)}

   A short candidate for [XYZ] screened on [_placed] at [E = 90] (stop 105,
   unsized, as the snapshot leaves shorts) against the same flat bars at 100:
   its sell-stop never triggers unless the case says so. The macro read is
   Bearish unless the case says otherwise. *)
let _short_entry = 90.0
let _short_stop = 105.0

let _short_candidate () =
  { (_candidate ~shares:0 ()) with entry = _short_entry; stop = _short_stop }

let _run_short ?(config = _config) ~bars reviews =
  _run ~config ~candidates:[] ~shorts:[ _short_candidate () ] ~bars reviews

let _short_row weeks : Weekly_snapshot.standing_ticket =
  {
    symbol = _symbol;
    placed = _placed;
    weeks_standing = weeks;
    entry = _short_entry;
    stop = _short_stop;
    shares = 0;
    ticket_side = "short";
  }

(* Placed on Friday F, listed on F+1, F+2, F+3 while it neither fills nor is
   cancelled. *)
let test_short_ticket_rests_week_after_week _ =
  let bars = _flat_bars ~until:_until () in
  let listed_at as_of reviews =
    ST.rows ~as_of:(Date.of_string as_of) (_run_short ~bars reviews)
  in
  assert_that
    (listed_at "2024-01-12" [ _review "2024-01-12" ])
    (elements_are [ equal_to (_short_row 1) ]);
  assert_that
    (listed_at "2024-01-19" [ _review "2024-01-12"; _review "2024-01-19" ])
    (elements_are [ equal_to (_short_row 2) ]);
  assert_that
    (listed_at "2024-01-26" _three_weeks)
    (elements_are [ equal_to (_short_row 3) ])

(* The sell-stop fills on a bar whose low reaches E and whose high reaches the
   do-not-chase cap [E * 0.98]; a bar that gaps below the cap and never trades
   back does not. *)
let test_short_ticket_fills_on_sell_stop _ =
  let bars_with day_bar =
    let day = Date.of_string "2024-01-17" in
    _flat_bars
      ~override:(fun d -> if Date.equal d day then Some (day_bar d) else None)
      ~until:_until ()
  in
  let fill d = _bar ~date:d ~high:91.0 ~low:89.0 ~close:89.5 () in
  let gap d = _bar ~date:d ~high:80.0 ~low:75.0 ~close:78.0 () in
  assert_that
    (_symbols_at ~as_of:"2024-01-26"
       (_run_short ~bars:(bars_with fill) _three_weeks))
    is_empty;
  assert_that
    (_symbols_at ~as_of:"2024-01-26"
       (_run_short ~bars:(bars_with gap) _three_weeks))
    (equal_to [ _symbol ])

(* [enable_short_side false]: no short ticket is placed, and a long-only ledger
   is the same whether or not short candidates are passed. *)
let test_short_side_off_places_no_short _ =
  let config = { _config with enable_short_side = false } in
  let bars = _flat_bars ~until:_until () in
  assert_that (ST.held_symbols (_run_short ~config ~bars _three_weeks)) is_empty;
  assert_that
    (_run ~config
       ~shorts:[ { (_short_candidate ()) with symbol = "SHT" } ]
       ~bars _three_weeks)
    (equal_to (_run ~config ~bars _three_weeks))

(* Rule [short_cancel_on_non_bearish]: a non-Bearish read cancels a resting
   short (not when the flag is off, and never a long). *)
let test_short_cancel_macro_not_bearish _ =
  let bars = _flat_bars ~until:_until () in
  let neutral =
    [
      _review "2024-01-12"; _review ~trend:Weinstein_types.Neutral "2024-01-19";
    ]
  in
  let on = { _config with short_cancel_on_non_bearish = true } in
  assert_that
    (_symbols_at ~as_of:"2024-01-19" (_run_short ~bars neutral))
    (equal_to [ _symbol ]);
  assert_that
    (_symbols_at ~as_of:"2024-01-19" (_run_short ~config:on ~bars neutral))
    is_empty;
  assert_that
    (_symbols_at ~as_of:"2024-01-19" (_run ~config:on ~bars neutral))
    (equal_to [ _symbol ])

(* Rule [short_entry_order_max_rest_weeks]: a [Some 2] short clock cancels the
   short at week 3 while the long clock (52) would keep it; [None] inherits the
   long clock. *)
let test_short_cancel_short_clock _ =
  let bars = _flat_bars ~until:_until () in
  let listed config =
    _symbols_at ~as_of:"2024-01-26" (_run_short ~config ~bars _three_weeks)
  in
  assert_that (listed _config) (equal_to [ _symbol ]);
  assert_that
    (listed { _config with short_entry_order_max_rest_weeks = Some 2 })
    is_empty;
  assert_that (listed { _config with entry_order_max_rest_weeks = 2 }) is_empty;
  assert_that
    (_symbols_at ~as_of:"2024-01-26"
       (_run
          ~config:{ _config with short_entry_order_max_rest_weeks = Some 2 }
          ~bars _three_weeks))
    (equal_to [ _symbol ])

(* Rule [enable_entry_ticket_rescreen]: the re-screen is asked with
   [~side:Short]. *)
let test_short_cancel_rescreen _ =
  let bars = _flat_bars ~until:_until () in
  let failing =
    [ _review "2024-01-12"; _review ~short_qualifies:false "2024-01-19" ]
  in
  let on = { _config with enable_entry_ticket_rescreen = true } in
  assert_that
    (_symbols_at ~as_of:"2024-01-19" (_run_short ~bars failing))
    (equal_to [ _symbol ]);
  assert_that
    (_symbols_at ~as_of:"2024-01-19" (_run_short ~config:on ~bars failing))
    is_empty

(* Rule [cancel_resting_entry_on_split]: a 2:1 split while resting. The raw bars
   after the split trade at 50 with high 51, so they would also fill the
   sell-stop at 90 — the cap 88.2 is out of reach, so they do not. *)
let test_short_cancel_split _ =
  let split_day = Date.of_string "2024-01-17" in
  let override d =
    if Date.( < ) d split_day then
      Some
        (_bar ~adjusted_ratio:0.5 ~date:d ~high:101.0 ~low:99.0 ~close:100.0 ())
    else Some (_bar ~date:d ~high:51.0 ~low:49.0 ~close:50.0 ())
  in
  let bars = _flat_bars ~override ~until:_until () in
  assert_that
    (_symbols_at ~as_of:"2024-01-26" (_run_short ~bars _three_weeks))
    (equal_to [ _symbol ]);
  assert_that
    (_symbols_at ~as_of:"2024-01-26"
       (_run_short
          ~config:{ _config with cancel_resting_entry_on_split = true }
          ~bars _three_weeks))
    is_empty

(* Rule delisted: the marker strictly before the review date retires the
   short. *)
let test_short_cancel_delisted _ =
  let bars =
    _flat_bars
      ~active_through:(Some (Date.of_string "2024-01-18"))
      ~until:(Date.of_string "2024-01-18")
      ()
  in
  assert_that
    (_symbols_at ~as_of:"2024-01-26" (_run_short ~bars _three_weeks))
    is_empty

(* The #2976 suspension is long-only: a short keeps resting through it. *)
let test_short_rests_through_long_suspension _ =
  let bars = _flat_bars ~until:_until () in
  assert_that
    (_symbols_at ~as_of:"2024-01-19"
       (_run_short ~bars
          [ _review "2024-01-12"; _review ~suspends:true "2024-01-19" ]))
    (equal_to [ _symbol ])

(* A long row serializes without a [ticket_side] atom, exactly as before the field
   existed, so a long-only weekly record is byte-identical; a short row carries
   it. *)
let test_long_row_sexp_has_no_side _ =
  let bars = _flat_bars ~until:_until () in
  let sexp_of ledger =
    List.map (ST.rows ~as_of:_until ledger) ~f:(fun r ->
        Sexp.to_string (Weekly_snapshot.sexp_of_standing_ticket r))
  in
  assert_that
    (sexp_of (_run ~bars _three_weeks))
    (equal_to
       [
         "((symbol XYZ)(placed 2024-01-05)(weeks_standing 3)(entry 110)(stop \
          95)(shares 50))";
       ]);
  assert_that
    (sexp_of (_run_short ~bars _three_weeks))
    (equal_to
       [
         "((symbol XYZ)(placed 2024-01-05)(weeks_standing 3)(entry 90)(stop \
          105)(shares 0)(ticket_side short))";
       ])

let suite =
  "standing_tickets"
  >::: [
         "unfilled_valid_ticket_is_listed"
         >:: test_unfilled_valid_ticket_is_listed;
         "filled_ticket_is_not_listed" >:: test_filled_ticket_is_not_listed;
         "cross_on_placement_bar_does_not_fill"
         >:: test_cross_on_placement_bar_does_not_fill;
         "gap_past_cap_keeps_ticket" >:: test_gap_past_cap_keeps_ticket;
         "ticket_past_ttl_is_not_listed" >:: test_ticket_past_ttl_is_not_listed;
         "rescreen_cancel" >:: test_rescreen_cancel;
         "split_cancel" >:: test_split_cancel;
         "delisted_cancel" >:: test_delisted_cancel;
         "macro_suspension_withdraws_then_reissues"
         >:: test_macro_suspension_withdraws_then_reissues;
         "suspended_ticket_above_market_is_dropped"
         >:: test_suspended_ticket_above_market_is_dropped;
         "suspended_ticket_does_not_fill"
         >:: test_suspended_ticket_does_not_fill;
         "screen_held_keeps_cancelled_drops_above_market"
         >:: test_screen_held_keeps_cancelled_drops_above_market;
         "trigger_falls_back_to_placement_close"
         >:: test_trigger_falls_back_to_placement_close;
         "cross_on_placement_bar_fills_without_fresh_bar_only"
         >:: test_cross_on_placement_bar_fills_without_fresh_bar_only;
         "only_actionable_longs_are_placed"
         >:: test_only_actionable_longs_are_placed;
         "extended_ticket_that_pulls_back_is_listed"
         >:: test_extended_ticket_that_pulls_back_is_listed;
         "extended_ticket_fills_in_the_band"
         >:: test_extended_ticket_fills_in_the_band;
         "market_fill_model_is_not_armed"
         >:: test_market_fill_model_is_not_armed;
         "short_ticket_rests_week_after_week"
         >:: test_short_ticket_rests_week_after_week;
         "short_ticket_fills_on_sell_stop"
         >:: test_short_ticket_fills_on_sell_stop;
         "short_side_off_places_no_short"
         >:: test_short_side_off_places_no_short;
         "short_cancel_macro_not_bearish"
         >:: test_short_cancel_macro_not_bearish;
         "short_cancel_short_clock" >:: test_short_cancel_short_clock;
         "short_cancel_rescreen" >:: test_short_cancel_rescreen;
         "short_cancel_split" >:: test_short_cancel_split;
         "short_cancel_delisted" >:: test_short_cancel_delisted;
         "short_rests_through_long_suspension"
         >:: test_short_rests_through_long_suspension;
         "long_row_sexp_has_no_side" >:: test_long_row_sexp_has_no_side;
       ]

let () = run_test_tt_main suite
