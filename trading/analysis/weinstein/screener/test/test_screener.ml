open OUnit2
open Core
open Matchers
open Screener
open Weinstein_types
open Types

(* ------------------------------------------------------------------ *)
(* Helpers                                                              *)
(* ------------------------------------------------------------------ *)

let cfg = default_config
let as_of = Date.of_string "2024-01-01"

let make_bar ?(volume = 1000) date adjusted_close =
  {
    Daily_price.date = Date.of_string date;
    open_price = adjusted_close;
    high_price = adjusted_close *. 1.02;
    low_price = adjusted_close *. 0.98;
    close_price = adjusted_close;
    adjusted_close;
    volume;
    active_through = None;
  }

let weekly_bars_with_volumes prices_and_volumes =
  let base = Date.of_string "2020-01-06" in
  List.mapi prices_and_volumes ~f:(fun i (p, v) ->
      make_bar ~volume:v (Date.to_string (Date.add_days base (i * 7))) p)

let weekly_bars prices =
  weekly_bars_with_volumes (List.map prices ~f:(fun p -> (p, 1000)))

let rising_bars ~n start stop_ =
  let step = (stop_ -. start) /. Float.of_int (n - 1) in
  List.init n ~f:(fun i -> start +. (Float.of_int i *. step)) |> weekly_bars

(** Rising bars with a configurable volume spike at [spike_idx]. *)
let rising_bars_with_custom_spike ~n start stop_ ~spike_idx ~spike_volume =
  let step = (stop_ -. start) /. Float.of_int (n - 1) in
  List.init n ~f:(fun i ->
      let p = start +. (Float.of_int i *. step) in
      let v = if i = spike_idx then spike_volume else 1000 in
      (p, v))
  |> weekly_bars_with_volumes

(** Rising bars with a Strong-volume spike (3000) at [spike_idx]. *)
let rising_bars_with_spike ~n start stop_ ~spike_idx =
  rising_bars_with_custom_spike ~n start stop_ ~spike_idx ~spike_volume:3000

(** Declining bars with a Strong-volume spike (3000) at [spike_idx]. *)
let declining_bars_with_spike ~n start stop_ ~spike_idx =
  let step = (start -. stop_) /. Float.of_int (n - 1) in
  List.init n ~f:(fun i ->
      let p = start -. (Float.of_int i *. step) in
      let v = if i = spike_idx then 3000 else 1000 in
      (p, v))
  |> weekly_bars_with_volumes

(** Make a Stock_analysis.t for a given ticker with controlled stage. *)
let make_analysis ticker prior bars =
  Stock_analysis.analyze ~config:Stock_analysis.default_config ~ticker ~bars
    ~benchmark_bars:[] ~prior_stage:prior ~as_of_date:as_of

(** Build a sector context. *)
let make_sector ?(rating = (Neutral : sector_rating)) name =
  {
    sector_name = name;
    rating;
    stage = Stage2 { weeks_advancing = 5; late = false };
  }

(** Build an empty sector map. *)
let empty_sector_map () = Hashtbl.create (module String)

(** Build a sector map with entries. *)
let sector_map_of entries =
  let m = Hashtbl.create (module String) in
  List.iter entries ~f:(fun (ticker, sector) ->
      Hashtbl.set m ~key:ticker ~data:sector);
  m

(* ------------------------------------------------------------------ *)
(* Macro gate: Bearish → no buys                                       *)
(* ------------------------------------------------------------------ *)

let test_bearish_macro_no_buys _ =
  let bars = rising_bars ~n:35 50.0 100.0 in
  let stocks =
    [ make_analysis "AAPL" (Some (Stage1 { weeks_in_base = 12 })) bars ]
  in
  let result =
    screen ~config:cfg ~macro_trend:Bearish ~sector_map:(empty_sector_map ())
      ~stocks ~held_tickers:[]
  in
  assert_that result.buy_candidates is_empty

let test_bullish_macro_no_shorts _ =
  let declining = List.init 15 ~f:(fun i -> 100.0 -. Float.of_int i) in
  let flat = List.init 50 ~f:(fun _ -> 85.0) in
  let decline2 = List.init 20 ~f:(fun i -> 85.0 -. (Float.of_int i *. 1.5)) in
  let bars = declining @ flat @ decline2 |> weekly_bars in
  let stocks =
    [ make_analysis "XYZ" (Some (Stage3 { weeks_topping = 8 })) bars ]
  in
  let result =
    screen ~config:cfg ~macro_trend:Bullish ~sector_map:(empty_sector_map ())
      ~stocks ~held_tickers:[]
  in
  assert_that result.short_candidates is_empty

(* ------------------------------------------------------------------ *)
(* Sector gate: weak sector excluded from buys                         *)
(* ------------------------------------------------------------------ *)

let test_weak_sector_excluded_from_buys _ =
  let bars = rising_bars ~n:35 50.0 100.0 in
  let stocks =
    [ make_analysis "AAPL" (Some (Stage1 { weeks_in_base = 12 })) bars ]
  in
  let sector_map =
    sector_map_of [ ("AAPL", make_sector ~rating:Weak "Tech") ]
  in
  let result =
    screen ~config:cfg ~macro_trend:Neutral ~sector_map ~stocks ~held_tickers:[]
  in
  assert_that result.buy_candidates is_empty

let test_strong_sector_excluded_from_shorts _ =
  let declining = List.init 15 ~f:(fun i -> 100.0 -. Float.of_int i) in
  let flat = List.init 50 ~f:(fun _ -> 85.0) in
  let decline2 = List.init 20 ~f:(fun i -> 85.0 -. (Float.of_int i *. 1.5)) in
  let bars = declining @ flat @ decline2 |> weekly_bars in
  let stocks =
    [ make_analysis "XYZ" (Some (Stage3 { weeks_topping = 8 })) bars ]
  in
  let sector_map =
    sector_map_of [ ("XYZ", make_sector ~rating:Strong "Energy") ]
  in
  let result =
    screen ~config:cfg ~macro_trend:Neutral ~sector_map ~stocks ~held_tickers:[]
  in
  assert_that result.short_candidates is_empty

(* ------------------------------------------------------------------ *)
(* Held tickers excluded                                               *)
(* ------------------------------------------------------------------ *)

let test_held_tickers_excluded _ =
  let bars = rising_bars ~n:35 50.0 100.0 in
  let stocks =
    [ make_analysis "AAPL" (Some (Stage1 { weeks_in_base = 12 })) bars ]
  in
  let result =
    screen ~config:cfg ~macro_trend:Bullish ~sector_map:(empty_sector_map ())
      ~stocks ~held_tickers:[ "AAPL" ]
  in
  assert_that result.buy_candidates is_empty

(* ------------------------------------------------------------------ *)
(* Macro trend propagated                                              *)
(* ------------------------------------------------------------------ *)

let test_macro_trend_propagated _ =
  let result =
    screen ~config:cfg ~macro_trend:Bearish ~sector_map:(empty_sector_map ())
      ~stocks:[] ~held_tickers:[]
  in
  assert_that result.macro_trend (equal_to Bearish)

let test_macro_trend_neutral _ =
  let result =
    screen ~config:cfg ~macro_trend:Neutral ~sector_map:(empty_sector_map ())
      ~stocks:[] ~held_tickers:[]
  in
  assert_that result.macro_trend (equal_to Neutral)

(* ------------------------------------------------------------------ *)
(* Candidate fields                                                     *)
(* ------------------------------------------------------------------ *)

let test_candidate_has_suggested_entry _ =
  (* spike_idx = n-4 = 31: inside default 8-bar lookback, 4 baseline bars
     before it → ratio = 3.0 → Strong volume → is_breakout_candidate = true *)
  let bars = rising_bars_with_spike ~n:35 50.0 100.0 ~spike_idx:31 in
  let stocks =
    [ make_analysis "MSFT" (Some (Stage1 { weeks_in_base = 10 })) bars ]
  in
  let result =
    screen ~config:cfg ~macro_trend:Bullish ~sector_map:(empty_sector_map ())
      ~stocks ~held_tickers:[]
  in
  assert_that result.buy_candidates
    (all_of
       [
         size_is 1;
         elements_are
           [
             all_of
               [
                 field (fun c -> c.suggested_entry) (gt (module Float_ord) 0.0);
                 field
                   (fun c -> c.suggested_entry -. c.suggested_stop)
                   (gt (module Float_ord) 0.0);
                 field (fun c -> c.risk_pct) (gt (module Float_ord) 0.0);
               ];
           ];
       ])

(* ------------------------------------------------------------------ *)
(* Purity                                                               *)
(* ------------------------------------------------------------------ *)

let test_pure_same_inputs _ =
  let bars = rising_bars ~n:35 50.0 100.0 in
  let stocks =
    [ make_analysis "AAPL" (Some (Stage1 { weeks_in_base = 12 })) bars ]
  in
  let r1 =
    screen ~config:cfg ~macro_trend:Neutral ~sector_map:(empty_sector_map ())
      ~stocks ~held_tickers:[]
  in
  let r2 =
    screen ~config:cfg ~macro_trend:Neutral ~sector_map:(empty_sector_map ())
      ~stocks ~held_tickers:[]
  in
  assert_that
    (List.length r1.buy_candidates)
    (equal_to (List.length r2.buy_candidates));
  assert_that
    (List.length r1.short_candidates)
    (equal_to (List.length r2.short_candidates))

(* ------------------------------------------------------------------ *)
(* Sort order: higher score appears first                              *)
(* ------------------------------------------------------------------ *)

let test_scores_drive_sort_order _ =
  (* Both stocks: Stage1→Stage2 breakout + Strong volume.
     A is in a Strong sector (+10 pts), B is Neutral → A scores higher. *)
  let bars = rising_bars_with_spike ~n:35 50.0 100.0 ~spike_idx:31 in
  let prior = Some (Stage1 { weeks_in_base = 10 }) in
  let stocks = [ make_analysis "A" prior bars; make_analysis "B" prior bars ] in
  let sector_map =
    sector_map_of
      [
        ("A", make_sector ~rating:Strong "Tech");
        ("B", make_sector ~rating:Neutral "Tech");
      ]
  in
  let result =
    screen ~config:cfg ~macro_trend:Bullish ~sector_map ~stocks ~held_tickers:[]
  in
  assert_that result.buy_candidates
    (all_of
       [
         size_is 2;
         elements_are
           [
             field (fun c -> c.ticker) (equal_to "A");
             field (fun c -> c.ticker) (equal_to "B");
           ];
         field
           (fun cs ->
             let c1 = List.nth_exn cs 0 in
             let c2 = List.nth_exn cs 1 in
             c1.score - c2.score)
           (gt (module Int_ord) 0);
       ])

(* ------------------------------------------------------------------ *)
(* Max cap: only top-N returned                                        *)
(* ------------------------------------------------------------------ *)

let test_max_buy_candidates_cap _ =
  let bars = rising_bars_with_spike ~n:35 50.0 100.0 ~spike_idx:31 in
  let prior = Some (Stage1 { weeks_in_base = 10 }) in
  let stocks =
    List.init 4 ~f:(fun i -> make_analysis (Printf.sprintf "T%d" i) prior bars)
  in
  let capped_cfg = { cfg with max_buy_candidates = 2 } in
  let result =
    screen ~config:capped_cfg ~macro_trend:Bullish
      ~sector_map:(empty_sector_map ()) ~stocks ~held_tickers:[]
  in
  assert_that (List.length result.buy_candidates) (equal_to 2)

(* Twelve identical breakouts screened under a cap of three. Returns the
   screen's [buy_candidates] tickers, [rank_survivors]' long tickers, and the
   first three of those longs re-sorted by the same seeded tiebreak without the
   screen date. *)
let _capped_and_ranked ~macro_trend =
  let bars = rising_bars_with_spike ~n:35 50.0 100.0 ~spike_idx:31 in
  let prior = Some (Stage1 { weeks_in_base = 10 }) in
  let stocks =
    List.init 12 ~f:(fun i -> make_analysis (Printf.sprintf "T%d" i) prior bars)
  in
  let config = { cfg with max_buy_candidates = 3 } in
  let candidates = ref [] in
  let result =
    screen_with_cooldown ~config ~macro_trend ~sector_map:(empty_sector_map ())
      ~stocks ~held_tickers:[] ~as_of ~last_stop_out_dates:[]
      ~on_candidates:(fun cs -> candidates := cs)
      ()
  in
  let longs, _ = rank_survivors ~config ~as_of ~candidates:!candidates in
  let tickers = List.map ~f:(fun (c : scored_candidate) -> c.ticker) in
  let undated =
    List.sort longs
      ~compare:
        (compare_for_ranking ~tiebreak_seed:config.tiebreak_seed
           config.candidate_ranking)
  in
  ( tickers result.buy_candidates,
    tickers longs,
    List.take (tickers undated) config.max_buy_candidates )

(** [rank_survivors] is the cap's own order with the cap lifted: all twelve
    survivors, and its first [max_buy_candidates] are exactly the screen's
    [buy_candidates], in order. The twelve tie on score, so the seeded tiebreak,
    keyed on the screen date, decides the order. The undated draw picks a
    different first three (asserted, so the pin stays date-sensitive): a
    [rank_survivors] that dropped its [as_of] would fail here. *)
let test_rank_survivors_prefix_is_the_capped_screen _ =
  let kept, ranked, undated_prefix = _capped_and_ranked ~macro_trend:Bullish in
  assert_that (ranked, undated_prefix)
    (all_of
       [
         field fst
           (all_of
              [ size_is 12; field (fun l -> List.take l 3) (equal_to kept) ]);
         field snd (not_ (equal_to kept));
       ])

(** The macro gate is not applied: on a Bearish tape the screen buys nothing,
    yet the same twelve survivors are ranked. *)
let test_rank_survivors_ignores_the_macro_gate _ =
  let kept, ranked, _ = _capped_and_ranked ~macro_trend:Bearish in
  assert_that (kept, List.length ranked) (equal_to ([], 12))

(* ------------------------------------------------------------------ *)
(* Grade filter and watchlist                                          *)
(* ------------------------------------------------------------------ *)

(** A stock with Stage1→Stage2 + Adequate volume scores grade C (40 pts). With
    [min_grade=B] it is excluded from buy_candidates but grade C ≥ D, so it ends
    up on the watchlist. *)
let test_watchlist_captures_low_grade _ =
  (* Adequate volume: spike=1500 → ratio 1.5 → Adequate (+10).
     Score: Stage1→Stage2 (30) + Adequate (10) = 40 → grade C.
     With min_grade=B that excludes this stock from buy_candidates,
     but grade C lands on the watchlist. *)
  let bars =
    rising_bars_with_custom_spike ~n:35 50.0 100.0 ~spike_idx:31
      ~spike_volume:1500
  in
  let prior = Some (Stage1 { weeks_in_base = 10 }) in
  let stocks = [ make_analysis "LOW" prior bars ] in
  let b_cfg = { cfg with min_grade = B } in
  let result =
    screen ~config:b_cfg ~macro_trend:Bullish ~sector_map:(empty_sector_map ())
      ~stocks ~held_tickers:[]
  in
  assert_that result.buy_candidates is_empty;
  assert_bool "LOW on watchlist"
    (List.exists result.watchlist ~f:(fun (t, _) -> String.(t = "LOW")))

(* ------------------------------------------------------------------ *)
(* min_score_override: numeric threshold gate                           *)
(* ------------------------------------------------------------------ *)

(** Build two breakout candidates with distinct scores by varying volume
    confirmation: [LOW] uses Adequate-volume bars (spike_volume 1500 → ratio
    1.5, [w_adequate_volume = 10]); [HIGH] uses Strong-volume bars (spike_volume
    3000 → ratio 3.0, [w_strong_volume = 20]). Both share the Stage1→Stage2 stem
    so the score delta isolates the volume signal. The exact integer scores
    depend on additional analyzer signals (RS, resistance) — tests below probe
    the [min_score_override] gate by comparing scores from the screener output
    rather than pinning specific integers. *)
let _two_breakouts () =
  let bars_low =
    rising_bars_with_custom_spike ~n:35 50.0 100.0 ~spike_idx:31
      ~spike_volume:1500
  in
  let bars_high = rising_bars_with_spike ~n:35 50.0 100.0 ~spike_idx:31 in
  let prior = Some (Stage1 { weeks_in_base = 10 }) in
  [ make_analysis "LOW" prior bars_low; make_analysis "HIGH" prior bars_high ]

(** Probe scores by running the screener with [min_grade = F] and no override —
    every breakout that passes the per-stock filters lands in the output, and we
    can read [score] for each ticker. *)
let _scores_by_ticker stocks =
  let probe_cfg = { cfg with min_grade = F; min_score_override = None } in
  let result =
    screen ~config:probe_cfg ~macro_trend:Bullish
      ~sector_map:(empty_sector_map ()) ~stocks ~held_tickers:[]
  in
  String.Map.of_alist_reduce
    (List.map result.buy_candidates ~f:(fun (c : scored_candidate) ->
         (c.ticker, c.score)))
    ~f:(fun a _ -> a)

(** [min_score_override = Some n] strictly above LOW's score and at-or-below
    HIGH's score admits only HIGH — pure numeric gate, not grade-dependent. *)
let test_min_score_override_filters_below_threshold _ =
  let stocks = _two_breakouts () in
  let scores = _scores_by_ticker stocks in
  let low_score = Map.find_exn scores "LOW" in
  let high_score = Map.find_exn scores "HIGH" in
  assert_that high_score (gt (module Int_ord) low_score);
  let threshold = low_score + 1 in
  let cfg_override = { cfg with min_score_override = Some threshold } in
  let result =
    screen ~config:cfg_override ~macro_trend:Bullish
      ~sector_map:(empty_sector_map ()) ~stocks ~held_tickers:[]
  in
  assert_that result.buy_candidates
    (elements_are
       [ field (fun (c : scored_candidate) -> c.ticker) (equal_to "HIGH") ])

(** [min_score_override = Some n] equal to HIGH's exact score still admits HIGH
    — the gate is [>=], not [>]. *)
let test_min_score_override_inclusive_at_boundary _ =
  let stocks = _two_breakouts () in
  let scores = _scores_by_ticker stocks in
  let high_score = Map.find_exn scores "HIGH" in
  let cfg_override = { cfg with min_score_override = Some high_score } in
  let result =
    screen ~config:cfg_override ~macro_trend:Bullish
      ~sector_map:(empty_sector_map ()) ~stocks ~held_tickers:[]
  in
  assert_that result.buy_candidates
    (elements_are
       [ field (fun (c : scored_candidate) -> c.ticker) (equal_to "HIGH") ])

(** [min_score_override] strictly above HIGH's score excludes both — pins the
    [>=] semantics from above (no candidate strictly less than the threshold
    passes). *)
let test_min_score_override_strict_above_score _ =
  let stocks = _two_breakouts () in
  let scores = _scores_by_ticker stocks in
  let high_score = Map.find_exn scores "HIGH" in
  let cfg_override = { cfg with min_score_override = Some (high_score + 1) } in
  let result =
    screen ~config:cfg_override ~macro_trend:Bullish
      ~sector_map:(empty_sector_map ()) ~stocks ~held_tickers:[]
  in
  assert_that result.buy_candidates is_empty

(** [min_score_override = None] (default) is bit-equal to the legacy
    {!min_grade}-based filter — for each [min_grade] level, the override-off run
    admits exactly the same candidates as the override-off run did before this
    field existed. Probed by running both LOW (grade C) and HIGH (grade B+)
    under [min_grade = C] — both are admitted. *)
let test_min_score_override_default_preserves_min_grade _ =
  let stocks = _two_breakouts () in
  let result =
    screen ~config:cfg ~macro_trend:Bullish ~sector_map:(empty_sector_map ())
      ~stocks ~held_tickers:[]
  in
  assert_that (List.length result.buy_candidates) (equal_to 2)

(** When [min_score_override] is set, {!min_grade} is ignored — a configuration
    that would block both candidates under [min_grade = A_plus] still admits the
    HIGH candidate when the numeric override is at-or-below HIGH's score. *)
let test_min_score_override_supersedes_min_grade _ =
  let stocks = _two_breakouts () in
  let scores = _scores_by_ticker stocks in
  let low_score = Map.find_exn scores "LOW" in
  let cfg_override =
    { cfg with min_grade = A_plus; min_score_override = Some (low_score + 1) }
  in
  let result =
    screen ~config:cfg_override ~macro_trend:Bullish
      ~sector_map:(empty_sector_map ()) ~stocks ~held_tickers:[]
  in
  assert_that result.buy_candidates
    (elements_are
       [ field (fun (c : scored_candidate) -> c.ticker) (equal_to "HIGH") ])

(** [max_score_override = Some n] excludes candidates with [score >= n]. With
    the cap set strictly between LOW and HIGH, only LOW survives — the inverse
    of the [min_score_override] test. *)
let test_max_score_override_excludes_at_or_above_threshold _ =
  let stocks = _two_breakouts () in
  let scores = _scores_by_ticker stocks in
  let low_score = Map.find_exn scores "LOW" in
  let high_score = Map.find_exn scores "HIGH" in
  assert_that high_score (gt (module Int_ord) low_score);
  let cap = low_score + 1 in
  let cfg_cap = { cfg with max_score_override = Some cap } in
  let result =
    screen ~config:cfg_cap ~macro_trend:Bullish
      ~sector_map:(empty_sector_map ()) ~stocks ~held_tickers:[]
  in
  assert_that result.buy_candidates
    (elements_are
       [ field (fun (c : scored_candidate) -> c.ticker) (equal_to "LOW") ])

(** [max_score_override = Some n] equal to HIGH's exact score still excludes
    HIGH — the gate is strict [<], symmetric with {!min_score_override}'s
    inclusive [>=]. *)
let test_max_score_override_exclusive_at_boundary _ =
  let stocks = _two_breakouts () in
  let scores = _scores_by_ticker stocks in
  let high_score = Map.find_exn scores "HIGH" in
  let cfg_cap = { cfg with max_score_override = Some high_score } in
  let result =
    screen ~config:cfg_cap ~macro_trend:Bullish
      ~sector_map:(empty_sector_map ()) ~stocks ~held_tickers:[]
  in
  assert_that result.buy_candidates
    (all_of
       [
         size_is 1;
         elements_are
           [ field (fun (c : scored_candidate) -> c.ticker) (equal_to "LOW") ];
       ])

(** [max_score_override = None] (default) admits both candidates — bit-equal to
    the legacy ceiling-free behaviour. *)
let test_max_score_override_default_admits_all _ =
  let stocks = _two_breakouts () in
  let result =
    screen ~config:cfg ~macro_trend:Bullish ~sector_map:(empty_sector_map ())
      ~stocks ~held_tickers:[]
  in
  assert_that (List.length result.buy_candidates) (equal_to 2)

(** [max_score_override] strictly above HIGH's score admits both — confirms the
    ceiling is a strict [<] (no candidate at-or-above the cap passes). *)
let test_max_score_override_above_high_admits_all _ =
  let stocks = _two_breakouts () in
  let scores = _scores_by_ticker stocks in
  let high_score = Map.find_exn scores "HIGH" in
  let cfg_cap = { cfg with max_score_override = Some (high_score + 1) } in
  let result =
    screen ~config:cfg_cap ~macro_trend:Bullish
      ~sector_map:(empty_sector_map ()) ~stocks ~held_tickers:[]
  in
  assert_that (List.length result.buy_candidates) (equal_to 2)

(** [min_score_override] + [max_score_override] compose: window
    [low <= score < high] admits only candidates inside the band. With LOW's
    score as the floor and HIGH's score as the ceiling, only LOW survives. *)
let test_min_and_max_score_override_compose _ =
  let stocks = _two_breakouts () in
  let scores = _scores_by_ticker stocks in
  let low_score = Map.find_exn scores "LOW" in
  let high_score = Map.find_exn scores "HIGH" in
  let cfg_window =
    {
      cfg with
      min_score_override = Some low_score;
      max_score_override = Some high_score;
    }
  in
  let result =
    screen ~config:cfg_window ~macro_trend:Bullish
      ~sector_map:(empty_sector_map ()) ~stocks ~held_tickers:[]
  in
  assert_that result.buy_candidates
    (elements_are
       [ field (fun (c : scored_candidate) -> c.ticker) (equal_to "LOW") ])

(* ------------------------------------------------------------------ *)
(* volume_ratio_exclude_range: per-Friday volume-band exclusion         *)
(* ------------------------------------------------------------------ *)

(** Helper: read each candidate's volume_ratio so tests can choose exclusion
    bands relative to live values without hard-pinning them. *)
let _volume_ratios stocks =
  String.Map.of_alist_reduce
    (List.filter_map stocks ~f:(fun (a : Stock_analysis.t) ->
         Option.map a.volume ~f:(fun v -> (a.ticker, v.Volume.volume_ratio))))
    ~f:(fun a _ -> a)

(** Default ([None]) is bit-equal to legacy behaviour: both LOW (ratio 1.5) and
    HIGH (ratio 3.0) survive. *)
let test_volume_ratio_exclude_range_default_admits_all _ =
  let stocks = _two_breakouts () in
  let result =
    screen ~config:cfg ~macro_trend:Bullish ~sector_map:(empty_sector_map ())
      ~stocks ~held_tickers:[]
  in
  assert_that (List.length result.buy_candidates) (equal_to 2)

(** A band that brackets LOW's volume_ratio drops LOW; HIGH (outside band)
    survives. Pins the [low <= r < high] half-open semantics. *)
let test_volume_ratio_exclude_range_drops_in_band _ =
  let stocks = _two_breakouts () in
  let ratios = _volume_ratios stocks in
  let low_ratio = Map.find_exn ratios "LOW" in
  let cfg_excl =
    {
      cfg with
      volume_ratio_exclude_range =
        Some { low = low_ratio -. 0.1; high = low_ratio +. 0.1 };
    }
  in
  let result =
    screen ~config:cfg_excl ~macro_trend:Bullish
      ~sector_map:(empty_sector_map ()) ~stocks ~held_tickers:[]
  in
  assert_that result.buy_candidates
    (elements_are
       [ field (fun (c : scored_candidate) -> c.ticker) (equal_to "HIGH") ])

(** Upper boundary is exclusive: a band ending exactly at HIGH's volume_ratio
    does NOT drop HIGH. Pins the half-open shape: low inclusive, high exclusive.
*)
let test_volume_ratio_exclude_range_upper_bound_exclusive _ =
  let stocks = _two_breakouts () in
  let ratios = _volume_ratios stocks in
  let high_ratio = Map.find_exn ratios "HIGH" in
  let low_ratio = Map.find_exn ratios "LOW" in
  let cfg_excl =
    {
      cfg with
      volume_ratio_exclude_range =
        Some { low = low_ratio +. 0.01; high = high_ratio };
    }
  in
  let result =
    screen ~config:cfg_excl ~macro_trend:Bullish
      ~sector_map:(empty_sector_map ()) ~stocks ~held_tickers:[]
  in
  let surviving_tickers =
    List.map result.buy_candidates ~f:(fun (c : scored_candidate) -> c.ticker)
    |> List.sort ~compare:String.compare
  in
  assert_that surviving_tickers
    (elements_are [ equal_to "HIGH"; equal_to "LOW" ])

(** Composes with [min_score_override]: a candidate must pass BOTH the volume
    band and the score gate. With a min_score_override set at HIGH's score (so
    only HIGH would survive on score alone) AND a volume band that brackets
    HIGH's ratio (so HIGH would be dropped on volume alone), the result is
    empty. *)
let test_volume_ratio_exclude_range_composes_with_score _ =
  let stocks = _two_breakouts () in
  let scores = _scores_by_ticker stocks in
  let ratios = _volume_ratios stocks in
  let high_score = Map.find_exn scores "HIGH" in
  let high_ratio = Map.find_exn ratios "HIGH" in
  let cfg_compose =
    {
      cfg with
      min_score_override = Some high_score;
      volume_ratio_exclude_range =
        Some { low = high_ratio -. 0.1; high = high_ratio +. 0.1 };
    }
  in
  let result =
    screen ~config:cfg_compose ~macro_trend:Bullish
      ~sector_map:(empty_sector_map ()) ~stocks ~held_tickers:[]
  in
  assert_that result.buy_candidates is_empty

(** Diagnostics fold: a candidate excluded by the volume band is counted as NOT
    passing the breakout phase, even though [is_breakout_candidate] returns
    true. Pins the docstring claim "the cascade-diagnostics phase counters treat
    exclusion as part of the breakout phase". *)
let test_volume_ratio_exclude_range_counts_as_breakout_drop _ =
  let stocks = _two_breakouts () in
  let ratios = _volume_ratios stocks in
  let low_ratio = Map.find_exn ratios "LOW" in
  let cfg_excl =
    {
      cfg with
      volume_ratio_exclude_range =
        Some { low = low_ratio -. 0.1; high = low_ratio +. 0.1 };
    }
  in
  let baseline =
    screen ~config:cfg ~macro_trend:Bullish ~sector_map:(empty_sector_map ())
      ~stocks ~held_tickers:[]
  in
  let with_excl =
    screen ~config:cfg_excl ~macro_trend:Bullish
      ~sector_map:(empty_sector_map ()) ~stocks ~held_tickers:[]
  in
  assert_that baseline.cascade_diagnostics.long_breakout_admitted (equal_to 2);
  assert_that with_excl.cascade_diagnostics.long_breakout_admitted (equal_to 1)

(* ------------------------------------------------------------------ *)
(* Short candidates in Neutral market                                  *)
(* ------------------------------------------------------------------ *)

let test_neutral_macro_produces_shorts _ =
  (* Stage4 stock in a Weak sector: stage score (30) + weak-sector bonus (10)
     = 40 → grade C, which meets the default min_grade=C threshold. *)
  let bars = declining_bars_with_spike ~n:60 100.0 30.0 ~spike_idx:55 in
  let prior = Some (Stage3 { weeks_topping = 8 }) in
  let stocks = [ make_analysis "SHORT" prior bars ] in
  let sector_map =
    sector_map_of [ ("SHORT", make_sector ~rating:Weak "Energy") ]
  in
  let result =
    screen ~config:cfg ~macro_trend:Neutral ~sector_map ~stocks ~held_tickers:[]
  in
  assert_bool "expected short candidate"
    (not (List.is_empty result.short_candidates))

(* A Stage4 short candidate in a Weak sector — same setup as
   {!test_neutral_macro_produces_shorts}, reused by the faithful-short gate
   tests below. *)
let short_setup () =
  let bars = declining_bars_with_spike ~n:60 100.0 30.0 ~spike_idx:55 in
  let prior = Some (Stage3 { weeks_topping = 8 }) in
  let stocks = [ make_analysis "SHORT" prior bars ] in
  let sector_map =
    sector_map_of [ ("SHORT", make_sector ~rating:Weak "Energy") ]
  in
  (stocks, sector_map)

let screen_short ?(decline_is_slow_grind = true) ~config ~macro_trend () =
  let stocks, sector_map = short_setup () in
  Screener.screen_with_cooldown ~decline_is_slow_grind ~config ~macro_trend
    ~sector_map ~stocks ~held_tickers:[] ~as_of ~last_stop_out_dates:[] ()

(* ------------------------------------------------------------------ *)
(* neutral_blocks_shorts: Neutral tape blocks shorts when set          *)
(* ------------------------------------------------------------------ *)

(* Default ([neutral_blocks_shorts=false]) admits shorts in a Neutral tape. *)
let test_neutral_blocks_shorts_default_admits _ =
  let result = screen_short ~config:cfg ~macro_trend:Neutral () in
  assert_that
    (List.count result.short_candidates ~f:(fun _ -> true))
    (equal_to 1)

(* With the flag set, a Neutral tape produces zero shorts — symmetric to the
   [neutral_blocks_longs] gate. *)
let test_neutral_blocks_shorts_neutral_zero _ =
  let gated_cfg = { cfg with neutral_blocks_shorts = true } in
  let result = screen_short ~config:gated_cfg ~macro_trend:Neutral () in
  assert_that
    (List.count result.short_candidates ~f:(fun _ -> true))
    (equal_to 0)

(* The flag does not affect the Bearish tape — shorts still admitted. *)
let test_neutral_blocks_shorts_bearish_unaffected _ =
  let gated_cfg = { cfg with neutral_blocks_shorts = true } in
  let result = screen_short ~config:gated_cfg ~macro_trend:Bearish () in
  assert_that
    (List.count result.short_candidates ~f:(fun _ -> true))
    (equal_to 1)

(* ------------------------------------------------------------------ *)
(* enable_slow_grind_short_gate: gate short admission on slow-grind     *)
(* ------------------------------------------------------------------ *)

(* Gate off (default): [decline_is_slow_grind] is ignored — shorts admitted in
   a Bearish tape even when the decline is not a slow grind. *)
let test_slow_grind_gate_off_ignores_flag _ =
  let result =
    screen_short ~decline_is_slow_grind:false ~config:cfg ~macro_trend:Bearish
      ()
  in
  assert_that
    (List.count result.short_candidates ~f:(fun _ -> true))
    (equal_to 1)

(* Gate on + not a slow grind: zero shorts even in a Bearish tape. *)
let test_slow_grind_gate_on_blocks_fast_v _ =
  let gated_cfg = { cfg with enable_slow_grind_short_gate = true } in
  let result =
    screen_short ~decline_is_slow_grind:false ~config:gated_cfg
      ~macro_trend:Bearish ()
  in
  assert_that
    (List.count result.short_candidates ~f:(fun _ -> true))
    (equal_to 0)

(* Gate on + slow grind: shorts present in a Bearish tape. *)
let test_slow_grind_gate_on_admits_slow_grind _ =
  let gated_cfg = { cfg with enable_slow_grind_short_gate = true } in
  let result =
    screen_short ~decline_is_slow_grind:true ~config:gated_cfg
      ~macro_trend:Bearish ()
  in
  assert_that
    (List.count result.short_candidates ~f:(fun _ -> true))
    (equal_to 1)

(* ------------------------------------------------------------------ *)
(* Short candidate fields: stop above entry                            *)
(* ------------------------------------------------------------------ *)

let test_short_candidate_stop_above_entry _ =
  let bars = declining_bars_with_spike ~n:60 100.0 30.0 ~spike_idx:55 in
  let prior = Some (Stage3 { weeks_topping = 8 }) in
  let stocks = [ make_analysis "SHT" prior bars ] in
  let sector_map =
    sector_map_of [ ("SHT", make_sector ~rating:Weak "Energy") ]
  in
  let result =
    screen ~config:cfg ~macro_trend:Bearish ~sector_map ~stocks ~held_tickers:[]
  in
  assert_that result.short_candidates
    (all_of
       [
         size_is 1;
         elements_are
           [
             all_of
               [
                 field
                   (fun c -> c.suggested_stop -. c.suggested_entry)
                   (gt (module Float_ord) 0.0);
                 field (fun c -> c.risk_pct) (gt (module Float_ord) 0.0);
               ];
           ];
       ])

(* ------------------------------------------------------------------ *)
(* Candidate grade field matches score                                 *)
(* ------------------------------------------------------------------ *)

let test_candidate_grade_matches_score _ =
  let bars = rising_bars_with_spike ~n:35 50.0 100.0 ~spike_idx:31 in
  let prior = Some (Stage1 { weeks_in_base = 10 }) in
  let stocks = [ make_analysis "G" prior bars ] in
  let grade_for_score score : grade =
    if score >= 85 then A_plus
    else if score >= 70 then A
    else if score >= 55 then B
    else if score >= 40 then C
    else if score >= 25 then D
    else F
  in
  let result =
    screen ~config:cfg ~macro_trend:Bullish ~sector_map:(empty_sector_map ())
      ~stocks ~held_tickers:[]
  in
  assert_that result.buy_candidates
    (all_of
       [
         size_is 1;
         elements_are
           [
             matching ~msg:"grade matches score-derived grade"
               (fun c ->
                 if Poly.equal c.grade (grade_for_score c.score) then Some ()
                 else None)
               (equal_to ());
           ];
       ])

(* ------------------------------------------------------------------ *)
(* Candidate side: buy_candidates are Long, short_candidates are Short *)
(* ------------------------------------------------------------------ *)

let test_buy_candidates_are_long _ =
  let bars = rising_bars_with_spike ~n:35 50.0 100.0 ~spike_idx:31 in
  let prior = Some (Stage1 { weeks_in_base = 10 }) in
  let stocks = [ make_analysis "G" prior bars ] in
  let result =
    screen ~config:cfg ~macro_trend:Bullish ~sector_map:(empty_sector_map ())
      ~stocks ~held_tickers:[]
  in
  assert_that result.buy_candidates
    (all_of
       [
         size_is 1;
         elements_are
           [ field (fun c -> c.side) (equal_to Trading_base.Types.Long) ];
       ])

let test_short_candidates_are_short _ =
  let bars = declining_bars_with_spike ~n:60 100.0 30.0 ~spike_idx:55 in
  let prior = Some (Stage3 { weeks_topping = 8 }) in
  let stocks = [ make_analysis "SHT" prior bars ] in
  let sector_map =
    sector_map_of [ ("SHT", make_sector ~rating:Weak "Energy") ]
  in
  let result =
    screen ~config:cfg ~macro_trend:Bearish ~sector_map ~stocks ~held_tickers:[]
  in
  assert_that result.short_candidates
    (all_of
       [
         size_is 1;
         elements_are
           [ field (fun c -> c.side) (equal_to Trading_base.Types.Short) ];
       ])

(* ------------------------------------------------------------------ *)
(* Short-side volume confirmation (mirror of long-side)                *)
(* ------------------------------------------------------------------ *)

(** Short-side cascade weights breakdown volume the same way the long-side
    cascade weights breakout volume: Strong adds [w_strong_volume], Adequate
    adds [w_adequate_volume], Weak adds 0. Mirrors the test patterns in
    {!test_candidate_grade_matches_score} but on the short path. The
    declining-bars-with-spike helper places a 3000-volume bar at offset 55,
    surrounded by 1000-volume bars; the peak-volume scanner picks it up and
    {!Volume.analyze_breakout} classifies the spike vs the prior 4-bar average
    (1000) as Strong (ratio = 3.0).

    The synthetic Support analysis on the same declining bars yields Clean
    support below (the bars between [breakdown_price] and the most recent bar
    are spread across multiple congestion bands, so no single band hits the
    moderate-resistance threshold of 3). Clean adds [w_clean_resistance = 15].
    The score tallies stage (30) + Strong breakdown volume (20) + bearish RS
    [Negative_declining] (20) + Clean support below (15) = 85 → A+. The test
    pins both the score and the presence of the breakdown-volume rationale
    label. *)
let test_short_side_volume_confirmation_strong _ =
  let bars = declining_bars_with_spike ~n:60 100.0 30.0 ~spike_idx:55 in
  let prior = Some (Stage3 { weeks_topping = 8 }) in
  let base = make_analysis "VOL_STRONG" prior bars in
  let neg_rs : Rs.result =
    {
      current_rs = 0.8;
      current_normalized = -10.0;
      trend = Negative_declining;
      history = [];
    }
  in
  let with_neg_rs = { base with rs = Some neg_rs } in
  let result =
    screen ~config:cfg ~macro_trend:Bearish ~sector_map:(empty_sector_map ())
      ~stocks:[ with_neg_rs ] ~held_tickers:[]
  in
  assert_that result.short_candidates
    (all_of
       [
         size_is 1;
         elements_are
           [
             all_of
               [
                 field (fun c -> c.ticker) (equal_to "VOL_STRONG");
                 field (fun c -> c.score) (equal_to 85);
                 field (fun c -> c.grade) (equal_to (A_plus : grade));
                 field
                   (fun c -> c.rationale)
                   (matching ~msg:"rationale contains breakdown-volume label"
                      (fun rs ->
                        if
                          List.exists rs ~f:(fun r ->
                              String.is_substring r
                                ~substring:"breakdown volume")
                        then Some ()
                        else None)
                      (equal_to ()));
               ];
           ];
       ])

(** Adequate breakdown volume (1.5x average) adds [w_adequate_volume = 10]
    points, lifting a Stage-4 candidate that would otherwise score 30 + 0 + 0
    (Negative_improving = half of w_positive_rs = 10) = 40 to 50, but the
    important assertion is that the rationale labels reflect the short-side
    breakdown context, not generic "volume". *)
let test_short_side_volume_adequate_label _ =
  let bars =
    let step = (100.0 -. 30.0) /. Float.of_int (60 - 1) in
    List.init 60 ~f:(fun i ->
        let p = 100.0 -. (Float.of_int i *. step) in
        let v = if i = 55 then 1500 else 1000 in
        (p, v))
    |> weekly_bars_with_volumes
  in
  let prior = Some (Stage3 { weeks_topping = 8 }) in
  let base = make_analysis "VOL_ADQ" prior bars in
  let neg_rs : Rs.result =
    {
      current_rs = 0.8;
      current_normalized = -10.0;
      trend = Negative_declining;
      history = [];
    }
  in
  let with_neg_rs = { base with rs = Some neg_rs } in
  let result =
    screen ~config:cfg ~macro_trend:Bearish ~sector_map:(empty_sector_map ())
      ~stocks:[ with_neg_rs ] ~held_tickers:[]
  in
  assert_that result.short_candidates
    (all_of
       [
         size_is 1;
         elements_are
           [
             field
               (fun c -> c.rationale)
               (matching ~msg:"contains 'Adequate breakdown volume'"
                  (fun rs ->
                    List.find rs ~f:(fun r ->
                        String.equal r "Adequate breakdown volume"))
                  (equal_to "Adequate breakdown volume"));
           ];
       ])

(** Inject a [Support.result] directly onto an otherwise-identical candidate and
    assert the screener's [_support_signal] picks it up as a clean-space-below
    bonus. Pins the {b strict} short-side ordering Virgin > Clean > Moderate >
    Heavy: Virgin → [w_virgin_support] (default 20), Clean →
    [w_clean_resistance] (15), Moderate → halved (7), Heavy / None → 0. The
    candidate's other signals contribute a fixed baseline so the support delta
    is the only thing varying across cases. Mirrors
    {!test_negative_rs_scoring_order}'s injection-and- compare shape.

    This is the regression pin for the 2026-06-12 ranking-collapse defect: every
    Stage-4 / Strong-volume short candidate scored an identical 50 because
    Virgin and Clean support previously both weighted [w_clean_resistance], so
    the most explosive setups (Virgin support below) could not rank above merely
    clean ones. The fix differentiates them — Virgin now scores strictly above
    Clean. See [Support] module doc ("Virgin_territory … Most explosive downside
    potential"). *)
let test_support_below_scoring_order _ =
  let bars = declining_bars_with_spike ~n:60 100.0 30.0 ~spike_idx:55 in
  let prior = Some (Stage3 { weeks_topping = 8 }) in
  let neg_rs : Rs.result =
    {
      current_rs = 0.8;
      current_normalized = -10.0;
      trend = Negative_declining;
      history = [];
    }
  in
  let make_with_support ticker quality =
    let base = make_analysis ticker prior bars in
    let support : Support.result = { quality; breakdown_price = 50.0 } in
    { base with rs = Some neg_rs; support = Some support }
  in
  let stocks =
    [
      make_with_support "VIRGIN" Virgin_territory;
      make_with_support "CLEAN" Clean;
      make_with_support "MOD" Moderate_resistance;
      make_with_support "HEAVY" Heavy_resistance;
    ]
  in
  let result =
    screen ~config:cfg ~macro_trend:Bearish ~sector_map:(empty_sector_map ())
      ~stocks ~held_tickers:[]
  in
  let by_ticker t =
    List.find_exn result.short_candidates ~f:(fun c -> String.(c.ticker = t))
  in
  let virgin = by_ticker "VIRGIN" in
  let clean = by_ticker "CLEAN" in
  let mod_ = by_ticker "MOD" in
  let heavy = by_ticker "HEAVY" in
  assert_that virgin.score (gt (module Int_ord) clean.score);
  assert_that clean.score (gt (module Int_ord) mod_.score);
  assert_that mod_.score (gt (module Int_ord) heavy.score)

(** Reproduce the 2026-06-12 weekly-picks ranking collapse: with RS absent
    ([rs = None], the freshly-built weekly-picks universe lacked the 52 aligned
    weekly bars the RS MA needs), two Stage-4 short candidates that share the
    same stage signal (Early Stage4) and the same Strong breakdown volume but
    differ only on below-support cleanliness (Virgin vs Clean) previously both
    scored an identical 50. After differentiating the Virgin-support weight, the
    Virgin candidate ranks strictly above the Clean one — the ranking spreads
    using a signal that already exists. This is the end-to-end (screen) pin of
    the live defect, distinct from {!test_support_below_scoring_order} which
    holds RS fixed (negative) — here RS is [None] exactly as in production. *)
let test_short_ranking_spreads_with_rs_absent _ =
  let bars = declining_bars_with_spike ~n:60 100.0 30.0 ~spike_idx:55 in
  let prior = Some (Stage3 { weeks_topping = 8 }) in
  let make ticker quality =
    let base = make_analysis ticker prior bars in
    let support : Support.result = { quality; breakdown_price = 50.0 } in
    (* RS deliberately None — mirrors the live weekly-picks universe. *)
    { base with rs = None; support = Some support }
  in
  let result =
    screen ~config:cfg ~macro_trend:Bearish ~sector_map:(empty_sector_map ())
      ~stocks:[ make "VIRGIN" Virgin_territory; make "CLEAN" Clean ]
      ~held_tickers:[]
  in
  let by_ticker t =
    List.find_exn result.short_candidates ~f:(fun c -> String.(c.ticker = t))
  in
  let virgin = (by_ticker "VIRGIN").score in
  let clean = (by_ticker "CLEAN").score in
  (* Both previously collapsed to the same score; now strictly ordered. The
     screen sorts by score DESC, so the higher-scoring Virgin candidate must
     also be ranked first. *)
  assert_that
    (virgin > clean, (List.hd_exn result.short_candidates).ticker)
    (equal_to (true, "VIRGIN"))

(** Exact-composition pin: the short cascade sums its per-signal weights into
    the final score the same way the long cascade does (additive [_tally] over
    stage
    + volume + RS + support + sector signals). Inject a single candidate whose
      every short signal is known and assert the exact integer score equals the
      sum of the configured weights — Stage3→Stage4 breakdown
      ([w_stage2_breakout = 30], the [prior_stage = Stage3] + declining bars
      give the full transition, not the early-Stage4 half) + Strong breakdown
      volume ([w_strong_volume = 20])
    + RS negative & declining ([w_positive_rs = 20]) + Virgin support below
      ([w_virgin_support = 20]) = 90. Guards against a regression where the
      short path silently short-circuits to a default instead of composing the
      weights. Mirrors {!test_short_side_volume_confirmation_strong}'s
      composition pin (which fixed the same bars to score 85 with Clean
      support); the only delta here is Virgin support (20) vs Clean (15). *)
let test_short_score_composition_is_additive _ =
  let bars = declining_bars_with_spike ~n:60 100.0 30.0 ~spike_idx:55 in
  let prior = Some (Stage3 { weeks_topping = 8 }) in
  let base = make_analysis "COMPOSE" prior bars in
  let neg_rs : Rs.result =
    {
      current_rs = 0.8;
      current_normalized = -10.0;
      trend = Negative_declining;
      history = [];
    }
  in
  let support : Support.result =
    { quality = Virgin_territory; breakdown_price = 50.0 }
  in
  let candidate = { base with rs = Some neg_rs; support = Some support } in
  let result =
    screen ~config:cfg ~macro_trend:Bearish ~sector_map:(empty_sector_map ())
      ~stocks:[ candidate ] ~held_tickers:[]
  in
  let w = default_scoring_weights in
  let expected =
    w.w_stage2_breakout + w.w_strong_volume + w.w_positive_rs
    + Option.value_exn w.w_virgin_support
  in
  assert_that result.short_candidates
    (elements_are
       [ field (fun (c : scored_candidate) -> c.score) (equal_to expected) ])

(** Negative-RS scoring (already wired prior to this PR) is a positive signal
    for shorts: [Bearish_crossover] adds
    [w_positive_rs + w_bullish_rs_crossover = 30], [Negative_declining] adds
    [w_positive_rs = 20], and [Negative_improving] adds
    [w_positive_rs / 2 = 10]. This regression test pins the relative ordering by
    injecting three otherwise-identical Stage-4 candidates differing only on RS
    trend and asserting the bearish-crossover score > negative-declining score >
    negative-improving score. *)
let test_negative_rs_scoring_order _ =
  let bars = declining_bars_with_spike ~n:60 100.0 30.0 ~spike_idx:55 in
  let prior = Some (Stage3 { weeks_topping = 8 }) in
  let make_with_rs ticker trend =
    let base = make_analysis ticker prior bars in
    let rs : Rs.result =
      { current_rs = 0.8; current_normalized = -10.0; trend; history = [] }
    in
    { base with rs = Some rs }
  in
  let stocks =
    [
      make_with_rs "BX" Bearish_crossover;
      make_with_rs "ND" Negative_declining;
      make_with_rs "NI" Negative_improving;
    ]
  in
  let result =
    screen ~config:cfg ~macro_trend:Bearish ~sector_map:(empty_sector_map ())
      ~stocks ~held_tickers:[]
  in
  let by_ticker t =
    List.find_exn result.short_candidates ~f:(fun c -> String.(c.ticker = t))
  in
  let bx = by_ticker "BX" in
  let nd = by_ticker "ND" in
  let ni = by_ticker "NI" in
  assert_that bx.score (gt (module Int_ord) nd.score);
  assert_that nd.score (gt (module Int_ord) ni.score)

(* ------------------------------------------------------------------ *)
(* Ch. 11 rule: positive RS blocks short candidates                   *)
(* ------------------------------------------------------------------ *)

let test_positive_rs_blocks_short _ =
  (* Weinstein Ch. 11: "NEVER short a stock with strong RS, even if it breaks
     down." The existing short-candidate test sees a None RS result (empty
     benchmark_bars). Here we manually inject a positive RS onto an otherwise
     eligible Stage-4 breakdown candidate and assert the screener now rejects
     it entirely. *)
  let bars = declining_bars_with_spike ~n:60 100.0 30.0 ~spike_idx:55 in
  let prior = Some (Stage3 { weeks_topping = 8 }) in
  let base = make_analysis "STRONG" prior bars in
  let positive_rs : Rs.result =
    {
      current_rs = 1.2;
      current_normalized = 10.0;
      trend = Positive_rising;
      history = [];
    }
  in
  let with_positive_rs = { base with rs = Some positive_rs } in
  let sector_map =
    sector_map_of [ ("STRONG", make_sector ~rating:Weak "Energy") ]
  in
  let result =
    screen ~config:cfg ~macro_trend:Bearish ~sector_map
      ~stocks:[ with_positive_rs ] ~held_tickers:[]
  in
  assert_that result.short_candidates is_empty

(* ------------------------------------------------------------------ *)
(* Cascade diagnostics                                                 *)
(* ------------------------------------------------------------------ *)

(** Bullish-macro Stage-2 setup: rising bars across a 35-week window from $50 to
    $100 with a Strong volume spike late in the run. The same fixture used by
    several existing buy-side tests; reused here so the diagnostic-count
    expectations stay aligned with the rest of the suite. *)
let _stage2_breakout_setup ticker =
  let bars = rising_bars_with_spike ~n:35 50.0 100.0 ~spike_idx:30 in
  make_analysis ticker (Some (Stage1 { weeks_in_base = 12 })) bars

let test_diagnostics_empty_universe _ =
  let result =
    screen ~config:cfg ~macro_trend:Neutral ~sector_map:(empty_sector_map ())
      ~stocks:[] ~held_tickers:[]
  in
  assert_that result.cascade_diagnostics
    (all_of
       [
         field (fun (d : cascade_diagnostics) -> d.total_stocks) (equal_to 0);
         field
           (fun (d : cascade_diagnostics) -> d.candidates_after_held)
           (equal_to 0);
         field
           (fun (d : cascade_diagnostics) -> d.long_macro_admitted)
           (equal_to 0);
         field
           (fun (d : cascade_diagnostics) -> d.short_macro_admitted)
           (equal_to 0);
         field
           (fun (d : cascade_diagnostics) -> d.long_top_n_admitted)
           (equal_to 0);
         field
           (fun (d : cascade_diagnostics) -> d.short_top_n_admitted)
           (equal_to 0);
       ])

let test_diagnostics_total_stocks_and_held _ =
  let stocks =
    [
      _stage2_breakout_setup "AAPL";
      _stage2_breakout_setup "MSFT";
      _stage2_breakout_setup "NVDA";
    ]
  in
  let result =
    screen ~config:cfg ~macro_trend:Bullish ~sector_map:(empty_sector_map ())
      ~stocks ~held_tickers:[ "MSFT" ]
  in
  (* total_stocks counts the input list; candidates_after_held drops the held
     ticker. *)
  assert_that result.cascade_diagnostics
    (all_of
       [
         field (fun (d : cascade_diagnostics) -> d.total_stocks) (equal_to 3);
         field
           (fun (d : cascade_diagnostics) -> d.candidates_after_held)
           (equal_to 2);
         field
           (fun (d : cascade_diagnostics) -> d.macro_trend)
           (equal_to Bullish);
       ])

let test_diagnostics_bearish_macro_blocks_longs _ =
  let result =
    screen ~config:cfg ~macro_trend:Bearish ~sector_map:(empty_sector_map ())
      ~stocks:[ _stage2_breakout_setup "AAPL" ]
      ~held_tickers:[]
  in
  (* Macro=Bearish closes the long side: every long-side phase must read 0. *)
  assert_that result.cascade_diagnostics
    (all_of
       [
         field
           (fun (d : cascade_diagnostics) -> d.long_macro_admitted)
           (equal_to 0);
         field
           (fun (d : cascade_diagnostics) -> d.long_breakout_admitted)
           (equal_to 0);
         field
           (fun (d : cascade_diagnostics) -> d.long_sector_admitted)
           (equal_to 0);
         field
           (fun (d : cascade_diagnostics) -> d.long_grade_admitted)
           (equal_to 0);
         field
           (fun (d : cascade_diagnostics) -> d.long_failed_breakout_dropped)
           (equal_to 0);
         field
           (fun (d : cascade_diagnostics) -> d.long_top_n_admitted)
           (equal_to 0);
       ])

let test_diagnostics_bullish_macro_blocks_shorts _ =
  let result =
    screen ~config:cfg ~macro_trend:Bullish ~sector_map:(empty_sector_map ())
      ~stocks:[ _stage2_breakout_setup "AAPL" ]
      ~held_tickers:[]
  in
  assert_that result.cascade_diagnostics
    (all_of
       [
         field
           (fun (d : cascade_diagnostics) -> d.short_macro_admitted)
           (equal_to 0);
         field
           (fun (d : cascade_diagnostics) -> d.short_breakdown_admitted)
           (equal_to 0);
         field
           (fun (d : cascade_diagnostics) -> d.short_sector_admitted)
           (equal_to 0);
         field
           (fun (d : cascade_diagnostics) -> d.short_rs_hard_gate_admitted)
           (equal_to 0);
         field
           (fun (d : cascade_diagnostics) -> d.short_grade_admitted)
           (equal_to 0);
         field
           (fun (d : cascade_diagnostics) -> d.short_top_n_admitted)
           (equal_to 0);
       ])

let test_diagnostics_long_top_n_matches_buy_candidates _ =
  let stocks =
    List.init 5 ~f:(fun i -> _stage2_breakout_setup (sprintf "T%d" i))
  in
  let result =
    screen ~config:cfg ~macro_trend:Bullish ~sector_map:(empty_sector_map ())
      ~stocks ~held_tickers:[]
  in
  (* long_top_n_admitted is by definition [List.length buy_candidates]. *)
  assert_that result.cascade_diagnostics.long_top_n_admitted
    (equal_to (List.length result.buy_candidates))

(* ------------------------------------------------------------------ *)
(* Cascade post-stop-out cooldown gate                                 *)
(* ------------------------------------------------------------------ *)

(** Stage1→Stage2 breakout fixture used across the cooldown tests so each test
    pins one independent variable (cooldown_weeks, recency, per-symbol scope).
*)
let _breakout_stocks tickers =
  let bars = rising_bars_with_spike ~n:35 50.0 100.0 ~spike_idx:31 in
  let prior = Some (Stage1 { weeks_in_base = 10 }) in
  List.map tickers ~f:(fun t -> make_analysis t prior bars)

(** Cooldown disabled (default 0 weeks): even a stop-out from yesterday must not
    exclude the symbol — pins bit-equality with [screen]. *)
let test_cooldown_disabled_no_exclusion _ =
  let stocks = _breakout_stocks [ "AAPL" ] in
  let result =
    screen_with_cooldown ~config:cfg ~macro_trend:Bullish
      ~sector_map:(empty_sector_map ()) ~stocks ~held_tickers:[] ~as_of
      ~last_stop_out_dates:[ ("AAPL", Date.add_days as_of (-1)) ]
      ()
  in
  assert_that result.buy_candidates
    (elements_are [ field (fun c -> c.ticker) (equal_to "AAPL") ])

(** Cooldown 4 weeks, stop-out 14 days ago (< 28d): symbol excluded. *)
let test_cooldown_recent_stop_excludes _ =
  let stocks = _breakout_stocks [ "AAPL" ] in
  let cooldown_cfg = { cfg with cascade_post_stop_cooldown_weeks = 4 } in
  let result =
    screen_with_cooldown ~config:cooldown_cfg ~macro_trend:Bullish
      ~sector_map:(empty_sector_map ()) ~stocks ~held_tickers:[] ~as_of
      ~last_stop_out_dates:[ ("AAPL", Date.add_days as_of (-14)) ]
      ()
  in
  assert_that result.buy_candidates is_empty

(** Cooldown 4 weeks, stop-out 35 days ago (>= 28d): symbol eligible again. *)
let test_cooldown_elapsed_stop_eligible _ =
  let stocks = _breakout_stocks [ "AAPL" ] in
  let cooldown_cfg = { cfg with cascade_post_stop_cooldown_weeks = 4 } in
  let result =
    screen_with_cooldown ~config:cooldown_cfg ~macro_trend:Bullish
      ~sector_map:(empty_sector_map ()) ~stocks ~held_tickers:[] ~as_of
      ~last_stop_out_dates:[ ("AAPL", Date.add_days as_of (-35)) ]
      ()
  in
  assert_that result.buy_candidates
    (elements_are [ field (fun c -> c.ticker) (equal_to "AAPL") ])

(** Cooldown applies per-symbol: a recent stop-out on AAPL must not block HD. *)
let test_cooldown_per_symbol_scope _ =
  let stocks = _breakout_stocks [ "AAPL"; "HD" ] in
  let cooldown_cfg = { cfg with cascade_post_stop_cooldown_weeks = 4 } in
  let result =
    screen_with_cooldown ~config:cooldown_cfg ~macro_trend:Bullish
      ~sector_map:(empty_sector_map ()) ~stocks ~held_tickers:[] ~as_of
      ~last_stop_out_dates:[ ("AAPL", Date.add_days as_of (-7)) ]
      ()
  in
  assert_that result.buy_candidates
    (all_of
       [ size_is 1; elements_are [ field (fun c -> c.ticker) (equal_to "HD") ] ])

(* ------------------------------------------------------------------ *)
(* Point-in-time membership filter                                    *)
(* ------------------------------------------------------------------ *)

(** PI filter unsupplied (default): every symbol is admitted — pins bit-equality
    with the pre-feature [screen_with_cooldown]. *)
let test_pi_filter_default_admits_all _ =
  let stocks = _breakout_stocks [ "AAPL"; "HD" ] in
  let result =
    screen_with_cooldown ~config:cfg ~macro_trend:Bullish
      ~sector_map:(empty_sector_map ()) ~stocks ~held_tickers:[] ~as_of
      ~last_stop_out_dates:[] ()
  in
  assert_that result.buy_candidates (size_is 2)

(** PI filter explicitly admits both symbols: same result as the default. *)
let test_pi_filter_admits_both _ =
  let stocks = _breakout_stocks [ "AAPL"; "HD" ] in
  let always_member _ _ = true in
  let result =
    screen_with_cooldown ~membership_at:always_member ~config:cfg
      ~macro_trend:Bullish ~sector_map:(empty_sector_map ()) ~stocks
      ~held_tickers:[] ~as_of ~last_stop_out_dates:[] ()
  in
  assert_that result.buy_candidates (size_is 2)

(** PI filter rejects AAPL (delisted) but keeps HD. Models a 16y backtest where
    a symbol was active for years before [as_of] but is no longer in the
    eligible universe. *)
let test_pi_filter_excludes_delisted _ =
  let stocks = _breakout_stocks [ "AAPL"; "HD" ] in
  let membership_at ticker _date = not (String.equal ticker "AAPL") in
  let result =
    screen_with_cooldown ~membership_at ~config:cfg ~macro_trend:Bullish
      ~sector_map:(empty_sector_map ()) ~stocks ~held_tickers:[] ~as_of
      ~last_stop_out_dates:[] ()
  in
  assert_that result.buy_candidates
    (all_of
       [ size_is 1; elements_are [ field (fun c -> c.ticker) (equal_to "HD") ] ])

(** PI filter is consulted with [as_of]: a callback that depends on the date can
    admit or reject the same ticker on different days. *)
let test_pi_filter_consults_as_of _ =
  let stocks = _breakout_stocks [ "AAPL" ] in
  let cutoff = Date.add_days as_of (-1) in
  (* AAPL is a member only on or before [cutoff]; here as_of > cutoff. *)
  let membership_at _ticker date = Date.( <= ) date cutoff in
  let result =
    screen_with_cooldown ~membership_at ~config:cfg ~macro_trend:Bullish
      ~sector_map:(empty_sector_map ()) ~stocks ~held_tickers:[] ~as_of
      ~last_stop_out_dates:[] ()
  in
  assert_that result.buy_candidates is_empty

(** PI filter composes with the cooldown gate: a symbol that would survive the
    cooldown gate but fail the PI filter is still rejected. *)
let test_pi_filter_composes_with_cooldown _ =
  let stocks = _breakout_stocks [ "AAPL"; "HD" ] in
  let cooldown_cfg = { cfg with cascade_post_stop_cooldown_weeks = 4 } in
  (* HD blocked by PI filter; AAPL blocked by cooldown (recent stop). *)
  let membership_at ticker _date = not (String.equal ticker "HD") in
  let result =
    screen_with_cooldown ~membership_at ~config:cooldown_cfg
      ~macro_trend:Bullish ~sector_map:(empty_sector_map ()) ~stocks
      ~held_tickers:[] ~as_of
      ~last_stop_out_dates:[ ("AAPL", Date.add_days as_of (-7)) ]
      ()
  in
  assert_that result.buy_candidates is_empty

(* ------------------------------------------------------------------ *)
(* min_price: liquidity floor                                          *)
(* ------------------------------------------------------------------ *)

let _tickers cs = List.map cs ~f:(fun (c : scored_candidate) -> c.ticker)

(** A low-priced (~$2.70 breakout) Stage1→Stage2 breakout candidate. *)
let _cheap_long ticker =
  let bars = rising_bars_with_spike ~n:35 1.5 3.0 ~spike_idx:31 in
  make_analysis ticker (Some (Stage1 { weeks_in_base = 10 })) bars

(** A higher-priced (~$9.00 breakout) Stage1→Stage2 breakout candidate. *)
let _rich_long ticker =
  let bars = rising_bars_with_spike ~n:35 5.0 10.0 ~spike_idx:31 in
  make_analysis ticker (Some (Stage1 { weeks_in_base = 10 })) bars

(** A low-priced (~$3.34 breakdown) Stage3→Stage4 short candidate. *)
let _cheap_short ticker =
  let bars = declining_bars_with_spike ~n:60 6.0 3.0 ~spike_idx:55 in
  make_analysis ticker (Some (Stage3 { weeks_topping = 8 })) bars

(** No-op proof: [min_price = 0.0] (the default) admits a low-priced (~$2.70)
    Stage-2 breakout exactly as today. *)
let test_min_price_zero_admits_low_priced _ =
  let result =
    screen ~config:cfg ~macro_trend:Bullish ~sector_map:(empty_sector_map ())
      ~stocks:[ _cheap_long "CHEAP" ]
      ~held_tickers:[]
  in
  assert_that
    (_tickers result.buy_candidates)
    (elements_are [ equal_to "CHEAP" ])

(** Floor rejects: [min_price = 5.0] drops the ~$2.70 candidate but admits the
    ~$9.00 one. *)
let test_min_price_floor_rejects_below _ =
  let floor_cfg = { cfg with min_price = 5.0 } in
  let result =
    screen ~config:floor_cfg ~macro_trend:Bullish
      ~sector_map:(empty_sector_map ())
      ~stocks:[ _cheap_long "CHEAP"; _rich_long "RICH" ]
      ~held_tickers:[]
  in
  assert_that
    (_tickers result.buy_candidates)
    (elements_are [ equal_to "RICH" ])

(** Short side: the floor also gates short candidates — a ~$3.34 breakdown short
    is rejected at [min_price = 5.0]. *)
let test_min_price_floor_rejects_short _ =
  let floor_cfg = { cfg with min_price = 5.0 } in
  let sector_map =
    sector_map_of [ ("SHT", make_sector ~rating:Weak "Energy") ]
  in
  let result =
    screen ~config:floor_cfg ~macro_trend:Bearish ~sector_map
      ~stocks:[ _cheap_short "SHT" ]
      ~held_tickers:[]
  in
  assert_that result.short_candidates is_empty

(** The same ~$3.34 breakdown short is admitted when the floor is disabled
    ([min_price = 0.0]) — confirms the short-side gate is the floor, not an
    unrelated rejection. *)
let test_min_price_zero_admits_short _ =
  let sector_map =
    sector_map_of [ ("SHT", make_sector ~rating:Weak "Energy") ]
  in
  let result =
    screen ~config:cfg ~macro_trend:Bearish ~sector_map
      ~stocks:[ _cheap_short "SHT" ]
      ~held_tickers:[]
  in
  assert_that
    (_tickers result.short_candidates)
    (elements_are [ equal_to "SHT" ])

(** Missing price under a positive floor is rejected — liquidity can't be
    verified. *)
let test_passes_price_floor_missing_price_rejected _ =
  assert_that (passes_price_floor ~min_price:5.0 ~price:None) (equal_to false)

(** Missing price with the floor disabled ([min_price = 0.0]) is admitted — the
    no-op short-circuits before the price is examined. *)
let test_passes_price_floor_missing_price_noop _ =
  assert_that (passes_price_floor ~min_price:0.0 ~price:None) (equal_to true)

(* ------------------------------------------------------------------ *)
(* w_early_stage2 — decoupled early-Stage2 weight                       *)
(* ------------------------------------------------------------------ *)

(** Synthetic early-Stage2 analysis: in Stage2 with [weeks_advancing <= 4] and
    no observed Stage1 predecessor, so [score_long] takes the Early-Stage2 arm,
    not the Stage1→2 breakout arm. *)
let _early_stage2_analysis () =
  let bars = rising_bars ~n:35 50.0 100.0 in
  let base = make_analysis "EARLY" None bars in
  {
    base with
    stage =
      { base.stage with stage = Stage2 { weeks_advancing = 2; late = false } };
    prior_stage = None;
  }

(** A confirmed Stage1→2 breakout analysis (prior_stage = Stage1) — the arm
    [w_early_stage2] must NOT touch. *)
let _breakout_analysis () =
  let bars = rising_bars ~n:35 50.0 100.0 in
  let base =
    make_analysis "BREAKOUT" (Some (Stage1 { weeks_in_base = 12 })) bars
  in
  {
    base with
    stage =
      { base.stage with stage = Stage2 { weeks_advancing = 2; late = false } };
  }

(** [w_early_stage2 = None] (default) reproduces the historical
    [w_stage2_breakout / 2 = 15] coupling, and [Some v] decouples it: [Some 15]
    is bit-identical to the default, while [Some 30] adds exactly 15 to the
    early-Stage2 score (all other signals held constant). *)
let test_w_early_stage2_none_preserves_half _ =
  let a = _early_stage2_analysis () in
  let sector = make_sector "Tech" in
  let score weights = fst (score_long ~weights ~sector a) in
  let s_none = score default_scoring_weights in
  let s_some15 =
    score { default_scoring_weights with w_early_stage2 = Some 15 }
  in
  let s_some30 =
    score { default_scoring_weights with w_early_stage2 = Some 30 }
  in
  (* Some 15 reproduces the default (w_stage2_breakout/2 = 15); Some 30 adds 15. *)
  assert_that (s_some15, s_some30 - s_none) (equal_to (s_none, 15))

(* ------------------------------------------------------------------ *)
(* Insufficient_history scores zero in both scoring catch-alls          *)
(* ------------------------------------------------------------------ *)

(** [Insufficient_history] must contribute 0 to the long-side resistance signal
    — identical to having no resistance data, and strictly below a
    Virgin_territory grade. Pins the [_resistance_signal] catch-all so a future
    explicit handler cannot silently score starved history as virgin territory
    (weinstein_types.mli: "Consumers must NOT treat this as virgin territory").
*)
let test_insufficient_history_scores_zero_long _ =
  let sector = make_sector "Tech" in
  let with_resistance quality =
    let base = _breakout_analysis () in
    {
      base with
      resistance =
        Some
          {
            Resistance.quality;
            breakout_price = 100.0;
            zones_above = [];
            nearest_zone = None;
          };
    }
  in
  let score a = fst (score_long ~weights:default_scoring_weights ~sector a) in
  let insuf = score (with_resistance Insufficient_history) in
  assert_that insuf
    (equal_to (score { (_breakout_analysis ()) with resistance = None }));
  assert_that
    (score (with_resistance Virgin_territory))
    (gt (module Int_ord) insuf)

(* ------------------------------------------------------------------ *)
(* Continuous overhead-supply scoring weight (resistance-v2 PR-D)       *)
(* ------------------------------------------------------------------ *)

(** Build a [Resistance_supply.result] carrying a chosen [score]; the other
    fields are benign (only [score] drives [_resistance_signal]). *)
let make_supply score : Resistance_supply.result =
  { score; recent_weighted_bars = 0.0; quality = Clean }

(** An analysis with NO binary resistance signal (so its long score isolates the
    continuous-supply contribution) and a chosen continuous [supply]. *)
let _supply_analysis supply =
  { (_breakout_analysis ()) with resistance = None; supply }

(** [w_overhead_supply] semantics: with the binary resistance signal zeroed
    ([resistance = None]), the long score gains exactly
    [round (weight * (1 - score))] when BOTH the weight is [Some] AND a
    continuous supply score is present. Either being absent leaves the score at
    the binary baseline. Cases: (weight None) unchanged; (weight Some, supply
    None) binary fallback; (weight Some, supply Some score 0) = full weight;
    (score 1) = 0; (score 0.5, w 15) = 8 (round-nearest). *)
let test_w_overhead_supply_scoring_branch _ =
  let sector = make_sector "Tech" in
  let score ?(w = None) supply =
    fst
      (score_long
         ~weights:{ default_scoring_weights with w_overhead_supply = w }
         ~sector (_supply_analysis supply))
  in
  let base = score None in
  assert_that
    ( score ~w:None (Some (make_supply 0.5)) - base,
      score ~w:(Some 15) None - base,
      score ~w:(Some 15) (Some (make_supply 0.0)) - base,
      score ~w:(Some 15) (Some (make_supply 1.0)) - base,
      score ~w:(Some 15) (Some (make_supply 0.5)) - base )
    (equal_to (0, 0, 15, 0, 8))

(** A Virgin_territory binary grade (the binary path scores
    [w_clean_resistance = 15]). *)
let _virgin_resistance : Resistance.result =
  {
    quality = Virgin_territory;
    breakout_price = 100.0;
    zones_above = [];
    nearest_zone = None;
  }

(** Replace-not-add on the PRODUCTION armed shape. [analyze_with_callbacks]
    populates BOTH [resistance] (binary grade) AND [supply] (continuous score),
    so the armed branch of [_resistance_signal] must REPLACE the binary grade
    points, never sum them (docstring: "not additive — that would double-count
    overhead"). With a Virgin_territory grade present (binary path earns
    [w_clean_resistance = 15]) AND a continuous supply score under
    [w_overhead_supply = w], the long overhead contribution must be
    [round (w * (1 - score))] ONLY: an additive regression would show [15 + w]
    (55 here) for [score 0] instead of [w] (40) — exactly the virgin-preference
    double-count the resistance-v2 dial guards against. The scoring_branch test
    forces [resistance = None], so it cannot distinguish REPLACE from ADD; this
    test carries a populated binary grade to pin the replace semantics. *)
let test_w_overhead_supply_replaces_not_adds _ =
  let sector = make_sector "Tech" in
  let score ?(w = None) ?(resistance = None) ?(supply = None) () =
    fst
      (score_long
         ~weights:{ default_scoring_weights with w_overhead_supply = w }
         ~sector
         { (_breakout_analysis ()) with resistance; supply })
  in
  (* Baseline: no overhead signal at all (resistance None, supply None). *)
  let baseline = score () in
  (* Binary-only Virgin (weight unset): the binary path scores 15. *)
  let binary_virgin = score ~resistance:(Some _virgin_resistance) () in
  (* Armed with the SAME Virgin grade present PLUS a continuous supply score:
     the binary 15 is dropped; only round(w*(1-score)) remains. score 0 -> full
     w = 40 (an additive bug would show 55); score 1 -> 0. *)
  let armed_full =
    score ~w:(Some 40) ~resistance:(Some _virgin_resistance)
      ~supply:(Some (make_supply 0.0))
      ()
  in
  let armed_heavy =
    score ~w:(Some 40) ~resistance:(Some _virgin_resistance)
      ~supply:(Some (make_supply 1.0))
      ()
  in
  assert_that
    (binary_virgin - baseline, armed_full - baseline, armed_heavy - baseline)
    (equal_to (15, 40, 0))

(** [w_overhead_supply] must appear in the serialized default config (so
    [Overlay_validator] can target it as a [Variant_matrix] axis), a config sexp
    that omits the field parses to [None] (older sexps round-trip), and an
    explicit [Some] round-trips. Mirrors [test_w_early_stage2_sexp_...]. *)
let test_w_overhead_supply_sexp_present_and_roundtrips _ =
  let default_str =
    Sexp.to_string (sexp_of_scoring_weights default_scoring_weights)
  in
  let parsed_missing =
    scoring_weights_of_sexp
      (Sexp.of_string
         "((w_stage2_breakout 30)(w_strong_volume 20)(w_adequate_volume \
          10)(w_positive_rs 20)(w_bullish_rs_crossover 10)(w_clean_resistance \
          15)(w_sector_strong 10)(w_late_stage2_penalty -15))")
  in
  let roundtrip =
    scoring_weights_of_sexp
      (sexp_of_scoring_weights
         { default_scoring_weights with w_overhead_supply = Some 18 })
  in
  assert_that
    ( String.is_substring default_str ~substring:"w_overhead_supply",
      parsed_missing.w_overhead_supply,
      roundtrip.w_overhead_supply )
    (equal_to (true, None, Some 18))

(** Short-side twin: [Insufficient_history] on [support] contributes 0 —
    identical to no support data, strictly below Clean support below. Pins the
    [_support_signal] catch-all. *)
let test_insufficient_history_scores_zero_short _ =
  let sector = make_sector "Tech" in
  let bars = declining_bars_with_spike ~n:60 100.0 30.0 ~spike_idx:55 in
  let base = make_analysis "INSUF" (Some (Stage3 { weeks_topping = 8 })) bars in
  let with_support quality =
    { base with support = Some { Support.quality; breakdown_price = 50.0 } }
  in
  let score a = fst (score_short ~weights:default_scoring_weights ~sector a) in
  let insuf = score (with_support Insufficient_history) in
  assert_that insuf (equal_to (score { base with support = None }));
  assert_that (score (with_support Clean)) (gt (module Int_ord) insuf)

(** [w_early_stage2] only touches the Early-Stage2 arm: on a confirmed Stage1→2
    breakout, changing it from [None] to [Some 30] leaves the score unchanged.
*)
let test_w_early_stage2_no_effect_on_breakout _ =
  let a = _breakout_analysis () in
  let sector = make_sector "Tech" in
  let score weights = fst (score_long ~weights ~sector a) in
  assert_that
    (score { default_scoring_weights with w_early_stage2 = Some 30 })
    (equal_to (score default_scoring_weights))

(** Override-resolution contract: with [@sexp.default None] the field is PRESENT
    in the serialized [scoring_weights] sexp even when [None] — required so
    [Backtest.Overlay_validator] (which derives valid override key-paths from
    the serialized base config) can resolve a
    [screening_config.weights.w_early_stage2] override. A sexp {e missing} the
    field still parses to [None] (older configs round-trip); a sexp carrying
    [(w_early_stage2 (v))] round-trips to [Some v]. *)
let test_w_early_stage2_sexp_present_and_roundtrips _ =
  let default_str =
    Sexp.to_string (sexp_of_scoring_weights default_scoring_weights)
  in
  let parsed_missing =
    scoring_weights_of_sexp
      (Sexp.of_string
         "((w_stage2_breakout 30)(w_strong_volume 20)(w_adequate_volume \
          10)(w_positive_rs 20)(w_bullish_rs_crossover 10)(w_clean_resistance \
          15)(w_sector_strong 10)(w_late_stage2_penalty -15))")
  in
  let roundtrip =
    scoring_weights_of_sexp
      (sexp_of_scoring_weights
         { default_scoring_weights with w_early_stage2 = Some 22 })
  in
  assert_that
    ( String.is_substring default_str ~substring:"w_early_stage2",
      parsed_missing.w_early_stage2,
      roundtrip.w_early_stage2 )
    (equal_to (true, None, Some 22))

(* ------------------------------------------------------------------ *)
(* candidate_ranking: tiebreak among equal-score candidates            *)
(* ------------------------------------------------------------------ *)

(** Build a {!Stock_analysis.t} carrying only the fields the [Quality] tiebreak
    reads ([rs.current_normalized], [stage.stage]'s [weeks_advancing],
    [volume.volume_ratio]); everything else is a benign stub. *)
let ranking_analysis ~ticker ~rs_norm ~weeks_advancing ~volume_ratio :
    Stock_analysis.t =
  {
    ticker;
    stage =
      {
        stage = Stage2 { weeks_advancing; late = false };
        ma_value = 100.0;
        ma_direction = Rising;
        ma_slope_pct = 0.05;
        transition = None;
        above_ma_count = 5;
      };
    rs =
      Some
        {
          current_rs = 1.0;
          current_normalized = rs_norm;
          trend = Positive_rising;
          history = [];
        };
    volume =
      Some
        {
          confirmation = Strong volume_ratio;
          event_volume = 3000;
          avg_volume = 1000.0;
          volume_ratio;
        };
    resistance = None;
    support = None;
    breakout_price = Some 100.0;
    breakdown_price = None;
    local_range_top = None;
    prior_stage = Some (Stage1 { weeks_in_base = 10 });
    continuation = None;
    supply = None;
    virgin_readmission = false;
    range_top_freshness = None;
    require_breakout_volume = true;
    current_close = None;
    current_raw_close = None;
    as_of_date = as_of;
  }

(** Build a long {!scored_candidate} with a fixed score, the controllable
    [Quality]-tiebreak keys and the ticket price [entry] read by
    [Price_band_seeded]. *)
let ranking_candidate ~ticker ?(score = 75) ?(rs_norm = 1.0)
    ?(weeks_advancing = 5) ?(volume_ratio = 2.5) ?(entry = 100.0) () :
    scored_candidate =
  {
    ticker;
    analysis = ranking_analysis ~ticker ~rs_norm ~weeks_advancing ~volume_ratio;
    sector = make_sector "Tech";
    side = Long;
    grade = A;
    score;
    suggested_entry = entry;
    suggested_stop = 92.0;
    risk_pct = 0.08;
    swing_target = None;
    rationale = [];
  }

(** [sort_tickers ranking candidates] = the ticker order [compare_for_ranking]
    produces. *)
let sort_tickers ranking candidates =
  List.sort candidates ~compare:(compare_for_ranking ranking)
  |> List.map ~f:(fun (c : scored_candidate) -> c.ticker)

(* Parity: with equal scores, [Alphabetical] reproduces the historical
   ticker-only tiebreak exactly — input order is irrelevant, output is
   alphabetical. This is the bit-identical back-compat guarantee. *)
let test_ranking_alphabetical_is_ticker_order _ =
  let candidates =
    [
      ranking_candidate ~ticker:"ZED" ~rs_norm:9.0 ();
      ranking_candidate ~ticker:"ABE" ~rs_norm:1.0 ();
      ranking_candidate ~ticker:"MID" ~rs_norm:5.0 ();
    ]
  in
  assert_that
    (sort_tickers Alphabetical candidates)
    (elements_are [ equal_to "ABE"; equal_to "MID"; equal_to "ZED" ])

(* Reorder: with equal scores, [Quality] orders by RS magnitude descending
   (then earliness), so the highest-RS ticker comes first — the opposite of the
   alphabetical order for this fixture. *)
let test_ranking_quality_orders_by_rs _ =
  let candidates =
    [
      ranking_candidate ~ticker:"ABE" ~rs_norm:1.0 ();
      ranking_candidate ~ticker:"ZED" ~rs_norm:9.0 ();
      ranking_candidate ~ticker:"MID" ~rs_norm:5.0 ();
    ]
  in
  assert_that
    (sort_tickers Quality candidates)
    (elements_are [ equal_to "ZED"; equal_to "MID"; equal_to "ABE" ])

(* Earliness is the second [Quality] key: among equal-score, equal-RS
   candidates, the smaller [weeks_advancing] (earlier Stage 2) ranks first. *)
let test_ranking_quality_breaks_rs_ties_by_earliness _ =
  let candidates =
    [
      ranking_candidate ~ticker:"LATE" ~rs_norm:3.0 ~weeks_advancing:12 ();
      ranking_candidate ~ticker:"EARLY" ~rs_norm:3.0 ~weeks_advancing:2 ();
    ]
  in
  assert_that
    (sort_tickers Quality candidates)
    (elements_are [ equal_to "EARLY"; equal_to "LATE" ])

(* Primary key is unchanged: a higher score outranks a stronger RS in either
   mode — [Quality] only reorders *equal* scores. *)
let test_ranking_quality_respects_score_primary _ =
  let candidates =
    [
      ranking_candidate ~ticker:"HISCORE" ~score:80 ~rs_norm:1.0 ();
      ranking_candidate ~ticker:"LOSCORE" ~score:70 ~rs_norm:9.0 ();
    ]
  in
  assert_that
    (sort_tickers Quality candidates)
    (elements_are [ equal_to "HISCORE"; equal_to "LOSCORE" ])

(* [Quality_earliness] leads with earliness: among equal scores, the freshest
   Stage 2 (smallest [weeks_advancing]) ranks first EVEN when its RS is lower —
   the distinguishing behaviour vs [Quality], where the same fixture orders by
   RS. FRESH has the lowest RS but the smallest [weeks_advancing]. *)
let test_ranking_earliness_leads_with_earliness _ =
  let candidates =
    [
      ranking_candidate ~ticker:"EXT" ~rs_norm:9.0 ~weeks_advancing:12 ();
      ranking_candidate ~ticker:"FRESH" ~rs_norm:1.0 ~weeks_advancing:2 ();
      ranking_candidate ~ticker:"MID" ~rs_norm:5.0 ~weeks_advancing:6 ();
    ]
  in
  assert_that
    (sort_tickers Quality_earliness candidates)
    (elements_are [ equal_to "FRESH"; equal_to "MID"; equal_to "EXT" ])

(* The same fixture under [Quality] (RS-primary) orders the OPPOSITE way — pins
   that the two modes are genuinely distinct, not aliases. *)
let test_ranking_earliness_inverts_quality_on_rs_extended_fixture _ =
  let candidates =
    [
      ranking_candidate ~ticker:"EXT" ~rs_norm:9.0 ~weeks_advancing:12 ();
      ranking_candidate ~ticker:"FRESH" ~rs_norm:1.0 ~weeks_advancing:2 ();
      ranking_candidate ~ticker:"MID" ~rs_norm:5.0 ~weeks_advancing:6 ();
    ]
  in
  assert_that
    (sort_tickers Quality candidates)
    (elements_are [ equal_to "EXT"; equal_to "MID"; equal_to "FRESH" ])

(* RS is the second [Quality_earliness] key: among equal-score, equal-earliness
   candidates, the higher RS magnitude ranks first. *)
let test_ranking_earliness_breaks_earliness_ties_by_rs _ =
  let candidates =
    [
      ranking_candidate ~ticker:"LORS" ~rs_norm:1.0 ~weeks_advancing:3 ();
      ranking_candidate ~ticker:"HIRS" ~rs_norm:9.0 ~weeks_advancing:3 ();
    ]
  in
  assert_that
    (sort_tickers Quality_earliness candidates)
    (elements_are [ equal_to "HIRS"; equal_to "LORS" ])

(* Primary key unchanged: a higher score outranks a fresher setup —
   [Quality_earliness] only reorders *equal* scores. *)
let test_ranking_earliness_respects_score_primary _ =
  let candidates =
    [
      ranking_candidate ~ticker:"HISCORE" ~score:80 ~weeks_advancing:20 ();
      ranking_candidate ~ticker:"LOSCORE" ~score:70 ~weeks_advancing:1 ();
    ]
  in
  assert_that
    (sort_tickers Quality_earliness candidates)
    (elements_are [ equal_to "HISCORE"; equal_to "LOSCORE" ])

(* [Quality_earliness] round-trips through the config sexp — so it is a real
   [Overlay_validator] axis value (experiment-flag-discipline R2). *)
let test_ranking_earliness_round_trips _ =
  let earliness_cfg =
    config_of_sexp
      (Sexp.of_string
         (String.substr_replace_first
            (Sexp.to_string (sexp_of_config default_config))
            ~pattern:"(candidate_ranking Seeded)"
            ~with_:"(candidate_ranking Quality_earliness)"))
  in
  assert_that earliness_cfg.candidate_ranking (equal_to Quality_earliness)

(* Control mode [Reverse_alphabetical]: ties order Z->A (mirror of Alphabetical). *)
let test_ranking_reverse_alphabetical _ =
  let candidates =
    [
      ranking_candidate ~ticker:"ABE" ();
      ranking_candidate ~ticker:"ZED" ();
      ranking_candidate ~ticker:"MID" ();
    ]
  in
  assert_that
    (sort_tickers Reverse_alphabetical candidates)
    (elements_are [ equal_to "ZED"; equal_to "MID"; equal_to "ABE" ])

(* Control mode [Symbol_length]: shorter ticker first, then alphabetical. *)
let test_ranking_symbol_length _ =
  let candidates =
    [
      ranking_candidate ~ticker:"AAAA" ();
      ranking_candidate ~ticker:"BB" ();
      ranking_candidate ~ticker:"C" ();
    ]
  in
  assert_that
    (sort_tickers Symbol_length candidates)
    (elements_are [ equal_to "C"; equal_to "BB"; equal_to "AAAA" ])

(* Control mode [Hash_order]: deterministic FNV-1a pseudo-random order. For these
   tickers the 32-bit FNV-1a hashes are ZZ=924325685 < AAA=3061902210 <
   M=3356228888, so the order is [ZZ; AAA; M] — distinct from BOTH alphabetical
   [AAA; M; ZZ] AND symbol-length [M; ZZ; AAA], confirming it is a genuine
   pseudo-random (but reproducible) permutation, not secretly length- or
   alpha-ordered. *)
let test_ranking_hash_order_is_deterministic_permutation _ =
  let candidates =
    [
      ranking_candidate ~ticker:"AAA" ();
      ranking_candidate ~ticker:"M" ();
      ranking_candidate ~ticker:"ZZ" ();
    ]
  in
  assert_that
    (sort_tickers Hash_order candidates)
    (elements_are [ equal_to "ZZ"; equal_to "AAA"; equal_to "M" ])

(* [Alphabetical] (the pre-#3404 default) and all control modes round-trip
   through the config sexp (real [Overlay_validator] axis values). *)
let test_ranking_control_modes_round_trip _ =
  let cfg_with mode =
    config_of_sexp
      (Sexp.of_string
         (String.substr_replace_first
            (Sexp.to_string (sexp_of_config default_config))
            ~pattern:"(candidate_ranking Seeded)"
            ~with_:("(candidate_ranking " ^ mode ^ ")")))
  in
  assert_that
    [
      (cfg_with "Alphabetical").candidate_ranking;
      (cfg_with "Reverse_alphabetical").candidate_ranking;
      (cfg_with "Symbol_length").candidate_ranking;
      (cfg_with "Hash_order").candidate_ranking;
    ]
    (elements_are
       [
         equal_to Alphabetical;
         equal_to Reverse_alphabetical;
         equal_to Symbol_length;
         equal_to Hash_order;
       ])

(* Axis-ability (experiment-flag-discipline R2): the field is present in the
   serialized config (so [Overlay_validator] resolves the
   [screening_config.candidate_ranking] override path) and a [Quality] overlay
   round-trips. An omitted field deserialises to the [Seeded] default (issue #3404). *)
let test_ranking_field_serializes_and_round_trips _ =
  let default_str = Sexp.to_string (sexp_of_config default_config) in
  let quality_cfg =
    config_of_sexp
      (Sexp.of_string
         (String.substr_replace_first default_str
            ~pattern:"(candidate_ranking Seeded)"
            ~with_:"(candidate_ranking Quality)"))
  in
  assert_that
    ( String.is_substring default_str ~substring:"candidate_ranking",
      quality_cfg.candidate_ranking )
    (equal_to (true, Quality))

let test_ranking_omitted_field_defaults_seeded _ =
  let no_ranking =
    config_of_sexp
      (Sexp.of_string
         (String.substr_replace_first
            (Sexp.to_string (sexp_of_config default_config))
            ~pattern:"(candidate_ranking Seeded)" ~with_:""))
  in
  assert_that no_ranking.candidate_ranking (equal_to Seeded)

(* ------------------------------------------------------------------ *)
(* Seeded tiebreak (issue #3404, path-stability plan Step 1)            *)
(* ------------------------------------------------------------------ *)

let _seeded_tie_tickers = [ "AAA"; "BBB"; "CCC"; "DDD"; "EEE"; "FFF"; "GGG" ]

let _seeded_tie_group () =
  List.map _seeded_tie_tickers ~f:(fun ticker -> ranking_candidate ~ticker ())

(** Ticker order of [candidates] under [ranking] (default [Seeded]) at [seed] /
    [date]. *)
let _seeded_sort ?(ranking = Seeded) ~seed ~date candidates =
  List.sort candidates
    ~compare:(compare_for_ranking ~tiebreak_seed:seed ~as_of:date ranking)
  |> List.map ~f:(fun (c : scored_candidate) -> c.ticker)

(* Same seed and date → the same order, whatever the input order (a pure
   function of the tie group, not of the caller's list). *)
let test_seeded_same_seed_same_order _ =
  let group = _seeded_tie_group () in
  assert_that
    (_seeded_sort ~seed:7 ~date:as_of (List.rev group))
    (equal_to (_seeded_sort ~seed:7 ~date:as_of group))

(* A different seed re-draws the order of a tie group, and so does a different
   screen date (the date term stops one name always winning its ties). Each draw
   is a permutation of the group, never a drop. *)
let test_seeded_seed_and_date_redraw_order _ =
  let group = _seeded_tie_group () in
  let base = _seeded_sort ~seed:0 ~date:as_of group in
  let other_seed = _seeded_sort ~seed:1 ~date:as_of group in
  let other_date = _seeded_sort ~seed:0 ~date:(Date.add_days as_of 7) group in
  let sorted l = List.sort l ~compare:String.compare in
  assert_that
    ( List.equal String.equal base other_seed,
      List.equal String.equal base other_date,
      sorted other_seed,
      sorted other_date )
    (equal_to (false, false, _seeded_tie_tickers, _seeded_tie_tickers))

(* Score stays the primary key: with no ties the order is score descending at
   every seed — the seed only reorders inside an equal-score group. *)
let test_seeded_keeps_score_order_without_ties _ =
  let candidates =
    [
      ranking_candidate ~ticker:"ZZZ" ~score:60 ();
      ranking_candidate ~ticker:"AAA" ~score:90 ();
      ranking_candidate ~ticker:"MMM" ~score:75 ();
    ]
  in
  assert_that
    (List.map [ 0; 1; 2; 3; 4; 5 ] ~f:(fun seed ->
         _seeded_sort ~seed ~date:as_of candidates))
    (each (equal_to [ "AAA"; "MMM"; "ZZZ" ]))

(* [Alphabetical] ignores [tiebreak_seed] and [as_of]: ticker order at any seed
   — the default path is bit-identical to before #3404. *)
let test_seeded_alphabetical_ignores_seed _ =
  let group = List.rev (_seeded_tie_group ()) in
  assert_that
    (List.map [ 0; 3; 42 ] ~f:(fun seed ->
         _seeded_sort ~ranking:Alphabetical ~seed ~date:as_of group))
    (each (equal_to _seeded_tie_tickers))

(* Cascade wiring: [screen_with_cooldown] sorts by [config.tiebreak_seed] and its
   own [~as_of]. With the cap inside a 7-name tie group, the admitted names are
   the comparator's first three at that seed and date, and two seeds admit
   different sets. *)
let test_seeded_cascade_reads_config_seed _ =
  let admitted seed =
    let config =
      {
        cfg with
        candidate_ranking = Seeded;
        tiebreak_seed = seed;
        max_buy_candidates = 3;
      }
    in
    (screen_with_cooldown ~config ~macro_trend:Bullish
       ~sector_map:(empty_sector_map ())
       ~stocks:(_breakout_stocks _seeded_tie_tickers)
       ~held_tickers:[] ~as_of ~last_stop_out_dates:[] ())
      .buy_candidates
    |> List.map ~f:(fun (c : scored_candidate) -> c.ticker)
  in
  let expected seed =
    List.take (_seeded_sort ~seed ~date:as_of (_seeded_tie_group ())) 3
  in
  assert_that
    (admitted 0, admitted 1, List.equal String.equal (admitted 0) (admitted 1))
    (equal_to (expected 0, expected 1, false))

(* [screen] has no screen date: it draws ties without one, so its order is the
   undated draw and not the draw [screen_with_cooldown] makes at [as_of]. *)
let test_seeded_screen_draws_undated _ =
  let admitted =
    (screen ~config:cfg ~macro_trend:Bullish ~sector_map:(empty_sector_map ())
       ~stocks:(_breakout_stocks _seeded_tie_tickers)
       ~held_tickers:[])
      .buy_candidates
    |> List.map ~f:(fun (c : scored_candidate) -> c.ticker)
  in
  let undated =
    List.sort (_seeded_tie_group ()) ~compare:(compare_for_ranking Seeded)
    |> List.map ~f:(fun (c : scored_candidate) -> c.ticker)
  in
  let dated = _seeded_sort ~seed:0 ~date:as_of (_seeded_tie_group ()) in
  assert_that
    (admitted, List.equal String.equal undated dated)
    (equal_to (undated, false))

(* Both fields round-trip through the config sexp, and an omitted
   [tiebreak_seed] deserialises to 0 (the [@sexp.default]). *)
let test_seeded_fields_round_trip _ =
  let default_str = Sexp.to_string (sexp_of_config default_config) in
  let seeded =
    config_of_sexp
      (Sexp.of_string
         (String.substr_replace_first default_str
            ~pattern:"(candidate_ranking Seeded)(tiebreak_seed 0)"
            ~with_:"(candidate_ranking Seeded)(tiebreak_seed 4)"))
  in
  let omitted =
    config_of_sexp
      (Sexp.of_string
         (String.substr_replace_first default_str ~pattern:"(tiebreak_seed 0)"
            ~with_:""))
  in
  assert_that
    (seeded.candidate_ranking, seeded.tiebreak_seed, omitted.tiebreak_seed)
    (equal_to (Seeded, 4, 0))

(* ------------------------------------------------------------------ *)
(* Price_band_seeded: cheaper band first, the Seeded draw inside a band *)
(* ------------------------------------------------------------------ *)

(** Equal-score candidates built from [(ticker, entry)] pairs. *)
let _priced_group priced =
  List.map priced ~f:(fun (ticker, entry) ->
      ranking_candidate ~ticker ~entry ())

(** Ticker order of [candidates] under [Price_band_seeded] at [seed] / [date]
    with the default band edges. *)
let _band_sort ~seed ~date candidates =
  List.sort candidates
    ~compare:
      (compare_for_ranking ~tiebreak_seed:seed ~as_of:date Price_band_seeded)
  |> List.map ~f:(fun (c : scored_candidate) -> c.ticker)

(* A price's band is the number of edges at or below it: a price on an edge is
   in the band above, the edge order does not matter, and no edges is one
   band. *)
let test_price_band_counts_edges_at_or_below _ =
  let prices = [ 5.0; 8.0; 10.0; 14.0; 20.0; 33.0; 50.0 ] in
  let bands edges = List.map prices ~f:(price_band ~edges) in
  assert_that
    (bands default_price_band_edges, bands [ 33.0; 8.0; 14.0 ], bands [])
    (equal_to
       ( [ 0; 1; 1; 2; 2; 3; 3 ],
         [ 0; 1; 1; 2; 2; 3; 3 ],
         [ 0; 0; 0; 0; 0; 0; 0 ] ))

(* Ties are ordered by band, cheapest first, at every seed: one name per band,
   given most expensive first. *)
let test_price_band_ties_ordered_by_band _ =
  let group =
    _priced_group [ ("AAA", 50.0); ("BBB", 20.0); ("CCC", 10.0); ("DDD", 5.0) ]
  in
  assert_that
    (List.map [ 0; 1; 2; 3; 4 ] ~f:(fun seed ->
         _band_sort ~seed ~date:as_of group))
    (each (equal_to [ "DDD"; "CCC"; "BBB"; "AAA" ]))

(* Inside a band the order is the [Seeded] draw: a tie group split across two
   bands sorts as the Seeded order of the cheap names, then the Seeded order of
   the dear ones, at every seed. *)
let test_price_band_keeps_seeded_order_within_band _ =
  let cheap = [ "AAA"; "CCC"; "EEE"; "GGG" ] in
  let dear = [ "BBB"; "DDD"; "FFF" ] in
  let at entry tickers = List.map tickers ~f:(fun t -> (t, entry)) in
  let group = _priced_group (at 6.0 cheap @ at 40.0 dear) in
  let seeded seed tickers =
    _seeded_sort ~seed ~date:as_of (_priced_group (at 100.0 tickers))
  in
  let seeds = [ 0; 1; 2; 3; 4 ] in
  assert_that
    (List.map seeds ~f:(fun seed -> _band_sort ~seed ~date:as_of group))
    (equal_to
       (List.map seeds ~f:(fun seed -> seeded seed cheap @ seeded seed dear)))

(* With every tied name in one band the mode is exactly [Seeded], at any seed and
   date, although the prices differ inside the band. *)
let test_price_band_one_band_is_seeded _ =
  let group =
    _priced_group
      (List.mapi _seeded_tie_tickers ~f:(fun i t -> (t, 15.0 +. Float.of_int i)))
  in
  let draws = [ (0, as_of); (1, as_of); (7, Date.add_days as_of 7) ] in
  assert_that
    (List.map draws ~f:(fun (seed, date) -> _band_sort ~seed ~date group))
    (equal_to
       (List.map draws ~f:(fun (seed, date) -> _seeded_sort ~seed ~date group)))

(* Score stays primary: a cheap name with a lower score never passes a dear name
   with a higher one. *)
let test_price_band_keeps_score_order _ =
  let candidates =
    [
      ranking_candidate ~ticker:"CHEAP" ~score:60 ~entry:5.0 ();
      ranking_candidate ~ticker:"DEAR" ~score:90 ~entry:50.0 ();
    ]
  in
  assert_that
    (List.map [ 0; 1; 2 ] ~f:(fun seed ->
         _band_sort ~seed ~date:as_of candidates))
    (each (equal_to [ "DEAR"; "CHEAP" ]))

(** [default_config] with the fields named in [drop] removed and the [add]
    fields (sexp text) appended, parsed back through [config_of_sexp]. *)
let _config_with_fields ~drop ~add =
  let is_dropped = function
    | Sexp.List (Sexp.Atom name :: _) -> List.mem drop name ~equal:String.equal
    | _ -> false
  in
  match sexp_of_config default_config with
  | Sexp.List fields ->
      config_of_sexp
        (Sexp.List
           (List.filter fields ~f:(Fn.non is_dropped)
           @ List.map add ~f:Sexp.of_string))
  | atom -> config_of_sexp atom

(* The mode and the edges parse from the config sexp (so both are overlay and
   [Variant_matrix] axes), and the edges default to [8; 14; 33] in
   [default_config] and when the field is omitted. *)
let test_price_band_fields_parse_and_default _ =
  let custom =
    _config_with_fields
      ~drop:[ "candidate_ranking"; "ranking_price_band_edges" ]
      ~add:
        [
          "(candidate_ranking Price_band_seeded)";
          "(ranking_price_band_edges (5 10 20))";
        ]
  in
  let omitted =
    _config_with_fields ~drop:[ "ranking_price_band_edges" ] ~add:[]
  in
  assert_that
    ( default_config.ranking_price_band_edges,
      omitted.ranking_price_band_edges,
      custom.candidate_ranking,
      custom.ranking_price_band_edges )
    (equal_to
       ( [ 8.0; 14.0; 33.0 ],
         [ 8.0; 14.0; 33.0 ],
         Price_band_seeded,
         [ 5.0; 10.0; 20.0 ] ))

(* Cascade wiring: [screen_with_cooldown] bands by the ticket price and reads
   [config.ranking_price_band_edges]. Seven tied breakouts are all dear except
   the one [Seeded] ranks last. With a cap of one, the default edges admit that
   cheap name; with no edges every price shares a band and the [Seeded] winner
   is admitted instead. *)
let test_price_band_cascade_reads_config_edges _ =
  let seeded = _seeded_sort ~seed:0 ~date:as_of (_seeded_tie_group ()) in
  let cheap = List.last_exn seeded in
  let stocks =
    List.map (_breakout_stocks _seeded_tie_tickers)
      ~f:(fun (a : Stock_analysis.t) ->
        let price = if String.equal a.ticker cheap then 5.0 else 50.0 in
        { a with breakout_price = Some price; local_range_top = None })
  in
  let admitted edges =
    let config =
      {
        cfg with
        candidate_ranking = Price_band_seeded;
        ranking_price_band_edges = edges;
        max_buy_candidates = 1;
      }
    in
    (screen_with_cooldown ~config ~macro_trend:Bullish
       ~sector_map:(empty_sector_map ()) ~stocks ~held_tickers:[] ~as_of
       ~last_stop_out_dates:[] ())
      .buy_candidates
    |> List.map ~f:(fun (c : scored_candidate) -> c.ticker)
  in
  assert_that
    (admitted default_price_band_edges, admitted [])
    (equal_to ([ cheap ], [ List.hd_exn seeded ]))

(* ------------------------------------------------------------------ *)
(* score_tier_edges: coarse score tiers as the ranking key (plan B4)    *)
(* ------------------------------------------------------------------ *)

let _all_rankings =
  [
    Alphabetical;
    Quality;
    Quality_earliness;
    Reverse_alphabetical;
    Symbol_length;
    Hash_order;
    Seeded;
    Price_band_seeded;
  ]

let _e2_edges = [ 85; 95; 105 ]

(** Ticker order of [candidates] under [ranking] at seed [0] on [as_of], with
    [score_tier_edges] passed only when given. *)
let _tier_sort ?score_tier_edges ranking candidates =
  List.sort candidates
    ~compare:
      (compare_for_ranking ~tiebreak_seed:0 ~as_of ?score_tier_edges ranking)
  |> List.map ~f:(fun (c : scored_candidate) -> c.ticker)

(* A score equal to an edge is in the tier above it; below every edge is tier 0
   and at or above the last is [List.length edges]; no edges is tier 0. *)
let test_score_tier_counts_edges_at_or_below _ =
  assert_that
    ( List.map
        [ 0; 84; 85; 94; 95; 104; 105; 200 ]
        ~f:(score_tier ~edges:_e2_edges),
      score_tier ~edges:[] 90 )
    (equal_to ([ 0; 0; 1; 1; 2; 2; 3; 3 ], 0))

(* [[]] leaves the order byte-identical to the comparator without the argument,
   under every ranking mode, on a list mixing distinct scores and ties. *)
let test_score_tier_empty_edges_identical_order _ =
  let candidates =
    [
      ranking_candidate ~ticker:"MMM" ~score:90 ~rs_norm:2.0 ~entry:6.0 ();
      ranking_candidate ~ticker:"AB" ~score:75 ~rs_norm:9.0 ();
      ranking_candidate ~ticker:"ZZZZ" ~score:90 ~weeks_advancing:2 ();
      ranking_candidate ~ticker:"CCC" ~score:96 ();
      ranking_candidate ~ticker:"BBB" ~score:75 ~entry:20.0 ();
      ranking_candidate ~ticker:"Q" ~score:40 ();
    ]
  in
  assert_that
    (List.map _all_rankings ~f:(fun ranking ->
         _tier_sort ~score_tier_edges:[] ranking candidates))
    (equal_to
       (List.map _all_rankings ~f:(fun ranking -> _tier_sort ranking candidates)))

(* Tier boundaries: 95 outranks 94 and 85 outranks 84 (different tiers) even
   when the tiebreak prefers the other name, while 94 vs 86 (one tier) goes to
   the tiebreak. Alphabetical is the tiebreak so the expectation is readable. *)
let test_score_tier_boundaries_order_tiers _ =
  let candidates =
    [
      ranking_candidate ~ticker:"A84" ~score:84 ();
      ranking_candidate ~ticker:"B85" ~score:85 ();
      ranking_candidate ~ticker:"C94" ~score:94 ();
      ranking_candidate ~ticker:"D95" ~score:95 ();
      ranking_candidate ~ticker:"E86" ~score:86 ();
    ]
  in
  assert_that
    ( _tier_sort ~score_tier_edges:_e2_edges Alphabetical candidates,
      _tier_sort Alphabetical candidates )
    (equal_to
       ( [ "D95"; "B85"; "C94"; "E86"; "A84" ],
         [ "D95"; "C94"; "E86"; "B85"; "A84" ] ))

(* Inside one tier the scores no longer order the names: the [Seeded] draw does,
   exactly as it orders the same tickers when their scores are equal. The tier
   above still leads and the tier below still trails. *)
let test_score_tier_ties_inside_tier_go_to_seeded _ =
  let in_tier =
    List.mapi _seeded_tie_tickers ~f:(fun i ticker ->
        ranking_candidate ~ticker ~score:(86 + i) ())
  in
  let candidates =
    (ranking_candidate ~ticker:"TOP" ~score:99 () :: in_tier)
    @ [ ranking_candidate ~ticker:"LOW" ~score:70 () ]
  in
  let draw = _seeded_sort ~seed:0 ~date:as_of (_seeded_tie_group ()) in
  assert_that
    (_tier_sort ~score_tier_edges:_e2_edges Seeded candidates)
    (equal_to (("TOP" :: draw) @ [ "LOW" ]))

(* Edges must be strictly ascending: the empty list, one edge and an ascending
   list pass; a descending or repeated edge raises [Invalid_argument]. *)
let test_score_tier_edges_validation _ =
  let accepted edges =
    Result.is_ok (Result.try_with (fun () -> check_score_tier_edges edges))
  in
  assert_that
    (List.map [ []; [ 95 ]; _e2_edges; [ 95; 85 ]; [ 85; 85; 95 ] ] ~f:accepted)
    (equal_to [ true; true; true; false; false ])

(* The field parses from the config sexp (an overlay axis) and defaults to
   [[]] in [default_config] and when omitted. *)
let test_score_tier_field_parses_and_defaults _ =
  let custom =
    _config_with_fields ~drop:[ "score_tier_edges" ]
      ~add:[ "(score_tier_edges (85 95 105))" ]
  in
  let omitted = _config_with_fields ~drop:[ "score_tier_edges" ] ~add:[] in
  assert_that
    ( default_config.score_tier_edges,
      omitted.score_tier_edges,
      custom.score_tier_edges )
    (equal_to ([], [], _e2_edges))

(* Cascade wiring: the screen reads [config.score_tier_edges], the cap admits
   the same number of names with or without tiers, and mis-ordered edges fail
   the screen instead of merging tiers silently. *)
let test_score_tier_cascade_reads_config _ =
  let stocks = _breakout_stocks _seeded_tie_tickers in
  let admitted edges =
    let config =
      { cfg with score_tier_edges = edges; max_buy_candidates = 3 }
    in
    (screen_with_cooldown ~config ~macro_trend:Bullish
       ~sector_map:(empty_sector_map ()) ~stocks ~held_tickers:[] ~as_of
       ~last_stop_out_dates:[] ())
      .buy_candidates |> List.length
  in
  assert_that
    ( admitted [],
      admitted _e2_edges,
      Result.is_error (Result.try_with (fun () -> admitted [ 95; 85 ])) )
    (equal_to (3, 3, true))

(* ------------------------------------------------------------------ *)
(* early_stage2_max_weeks: early-Stage2 window knob                     *)
(* ------------------------------------------------------------------ *)

(** A fresh Stage2 analysis with no observed Stage1→Stage2 predecessor, so the
    early-Stage2 scoring arm (not the Stage1→Stage2 breakout arm) is the one
    that fires, gated by [early_stage2_max_weeks]. *)
let early_stage2_analysis ~weeks_advancing : Stock_analysis.t =
  {
    (ranking_analysis ~ticker:"X" ~rs_norm:1.0 ~weeks_advancing
       ~volume_ratio:3.0)
    with
    prior_stage = None;
  }

(** Count of "Early Stage2" labels in a scoring rationale (0 or 1). *)
let early_stage2_labels rationale =
  List.count rationale ~f:(String.equal "Early Stage2")

(* Widened window earns the Early-Stage2 signal for a weeks_advancing = 5
   candidate that the default window (4) does not — one knob drives the scoring
   bonus, matching the admission gate window. *)
let test_score_long_window_controls_early_stage2_signal _ =
  let sector = make_sector "Tech" in
  let a = early_stage2_analysis ~weeks_advancing:5 in
  let default_rationale = snd (score_long ~weights:cfg.weights ~sector a) in
  let widened_rationale =
    snd (score_long ~early_stage2_max_weeks:8 ~weights:cfg.weights ~sector a)
  in
  assert_that
    ( early_stage2_labels default_rationale,
      early_stage2_labels widened_rationale )
    (equal_to (0, 1))

(* Axis-ability (experiment-flag-discipline R2): the field is present in the
   serialized config (so [Overlay_validator] resolves the
   [screening_config.early_stage2_max_weeks] override path) and an overlay value
   round-trips. *)
let test_early_stage2_max_weeks_serializes_and_round_trips _ =
  let default_str = Sexp.to_string (sexp_of_config default_config) in
  let widened_cfg =
    config_of_sexp
      (Sexp.of_string
         (String.substr_replace_first default_str
            ~pattern:"(early_stage2_max_weeks 4)"
            ~with_:"(early_stage2_max_weeks 8)"))
  in
  assert_that
    ( String.is_substring default_str ~substring:"early_stage2_max_weeks",
      widened_cfg.early_stage2_max_weeks )
    (equal_to (true, 8))

(* An omitted field deserialises to the default 4 — older config sexps that
   predate this knob round-trip to the historical hardcoded window. *)
let test_early_stage2_max_weeks_omitted_defaults_4 _ =
  let no_field =
    config_of_sexp
      (Sexp.of_string
         (String.substr_replace_first
            (Sexp.to_string (sexp_of_config default_config))
            ~pattern:"(early_stage2_max_weeks 4)" ~with_:""))
  in
  assert_that no_field.early_stage2_max_weeks (equal_to 4)

(* ------------------------------------------------------------------ *)
(* Failed-breakout invalidation (#2084 Finding 1)                       *)
(* ------------------------------------------------------------------ *)

(** A clean Stage-2 breakout candidate whose breakout price and current close
    are both controllable. Everything else is the minimal setup that clears
    {!Stock_analysis.is_breakout_candidate}: Stage2 fresh off Stage1, Strong
    volume, non-declining RS. A split-free name, so [current_close] sets both
    the adjusted and the raw close. The basis split itself is pinned through
    real bars by {!test_failed_breakout_later_split_raw_close_passes}. *)
let breakout_analysis ~ticker ~breakout_price ~current_close : Stock_analysis.t
    =
  {
    ticker;
    stage =
      {
        stage = Stage2 { weeks_advancing = 2; late = false };
        ma_value = 90.0;
        ma_direction = Rising;
        ma_slope_pct = 0.05;
        transition = None;
        above_ma_count = 5;
      };
    rs =
      Some
        {
          current_rs = 1.0;
          current_normalized = 1.0;
          trend = Positive_rising;
          history = [];
        };
    volume =
      Some
        {
          confirmation = Strong 2.5;
          event_volume = 3000;
          avg_volume = 1000.0;
          volume_ratio = 2.5;
        };
    resistance = None;
    support = None;
    breakout_price;
    breakdown_price = None;
    local_range_top = None;
    prior_stage = Some (Stage1 { weeks_in_base = 10 });
    continuation = None;
    supply = None;
    virgin_readmission = false;
    range_top_freshness = None;
    require_breakout_volume = true;
    current_close;
    current_raw_close = current_close;
    as_of_date = as_of;
  }

(** Screen a single long candidate under a given tolerance. *)
let screen_one ~failed_breakout_tolerance_pct analysis =
  screen
    ~config:{ cfg with failed_breakout_tolerance_pct }
    ~macro_trend:Bullish ~sector_map:(empty_sector_map ()) ~stocks:[ analysis ]
    ~held_tickers:[]

(* The FTH specimen from #2084: breakout at 36.93, collapse back to 28 inside
   the base. Armed at k = 5%, the candidate is invalidated: dropped from the buy
   list, demoted onto the watchlist with its drop reason, and counted in the
   cascade diagnostics. *)
let test_failed_breakout_armed_drops_candidate _ =
  let result =
    screen_one ~failed_breakout_tolerance_pct:0.05
      (breakout_analysis ~ticker:"FTH" ~breakout_price:(Some 36.93)
         ~current_close:(Some 28.0))
  in
  assert_that result
    (all_of
       [
         field (fun (r : result) -> r.buy_candidates) is_empty;
         field
           (fun (r : result) ->
             r.cascade_diagnostics.long_failed_breakout_dropped)
           (equal_to 1);
         field
           (fun (r : result) -> r.cascade_diagnostics.long_breakout_admitted)
           (equal_to 0);
         field
           (fun (r : result) -> List.map r.watchlist ~f:fst)
           (elements_are [ equal_to "FTH" ]);
         field
           (fun (r : result) ->
             List.exists r.watchlist ~f:(fun (_, reason) ->
                 String.is_substring reason ~substring:"Failed breakout"))
           (equal_to true);
       ])

(* A close that has pulled back but still sits at/above the k-threshold is
   untouched: the breakout still stands. 36.93 * 0.95 = 35.08; 35.5 clears it. *)
let test_failed_breakout_armed_keeps_holding_candidate _ =
  let result =
    screen_one ~failed_breakout_tolerance_pct:0.05
      (breakout_analysis ~ticker:"OK" ~breakout_price:(Some 36.93)
         ~current_close:(Some 35.5))
  in
  assert_that result
    (all_of
       [
         field
           (fun (r : result) ->
             List.map r.buy_candidates ~f:(fun c -> c.ticker))
           (elements_are [ equal_to "OK" ]);
         field
           (fun (r : result) ->
             r.cascade_diagnostics.long_failed_breakout_dropped)
           (equal_to 0);
       ])

(* Data absence is NOT evidence of a failed breakout: an unknown current close
   must never invalidate a candidate. *)
let test_failed_breakout_none_close_not_invalidated _ =
  let result =
    screen_one ~failed_breakout_tolerance_pct:0.05
      (breakout_analysis ~ticker:"NOCLOSE" ~breakout_price:(Some 36.93)
         ~current_close:None)
  in
  assert_that result
    (all_of
       [
         field
           (fun (r : result) ->
             List.map r.buy_candidates ~f:(fun c -> c.ticker))
           (elements_are [ equal_to "NOCLOSE" ]);
         field
           (fun (r : result) ->
             r.cascade_diagnostics.long_failed_breakout_dropped)
           (equal_to 0);
       ])

(* Same for an unknown breakout price — there is no level to have fallen below. *)
let test_failed_breakout_none_breakout_price_not_invalidated _ =
  let result =
    screen_one ~failed_breakout_tolerance_pct:0.05
      (breakout_analysis ~ticker:"NOBO" ~breakout_price:None
         ~current_close:(Some 1.0))
  in
  assert_that result
    (field
       (fun (r : result) -> List.map r.buy_candidates ~f:(fun c -> c.ticker))
       (elements_are [ equal_to "NOBO" ]))

(* R1: at the default (0.0) the gate is inert. The very candidate that IS
   invalidated when armed still emits, the watchlist is unchanged, and the drop
   counter stays 0. *)
let test_failed_breakout_default_is_inert _ =
  let collapsed =
    breakout_analysis ~ticker:"FTH" ~breakout_price:(Some 36.93)
      ~current_close:(Some 28.0)
  in
  let result = screen_one ~failed_breakout_tolerance_pct:0.0 collapsed in
  assert_that result
    (all_of
       [
         field
           (fun (r : result) ->
             List.map r.buy_candidates ~f:(fun c -> c.ticker))
           (elements_are [ equal_to "FTH" ]);
         field
           (fun (r : result) ->
             r.cascade_diagnostics.long_failed_breakout_dropped)
           (equal_to 0);
         field (fun (r : result) -> r.watchlist) is_empty;
       ])

(* The default config really is the no-op value, and a negative value is treated
   as disabled too (same convention as [min_price]). *)
let test_failed_breakout_default_config_is_zero _ =
  assert_that default_config.failed_breakout_tolerance_pct (float_equal 0.0)

(* Both halves of the [<= 0.0] branch are pinned: the 0.0 default AND a negative
   value. Without the negative case a regression to [Float.equal tolerance_pct
   0.0] would arm the gate for every negative k with the suite still green. *)
let test_failed_breakout_reason_disabled_at_or_below_zero _ =
  assert_that
    (failed_breakout_reason ~tolerance_pct:0.0 ~breakout_price:(Some 100.0)
       ~current_raw_close:(Some 1.0))
    is_none

let test_failed_breakout_reason_disabled_at_negative_tolerance _ =
  assert_that
    (failed_breakout_reason ~tolerance_pct:(-1.0) ~breakout_price:(Some 100.0)
       ~current_raw_close:(Some 1.0))
    is_none

(* The [zero_if long_macro_admitted] wrapper on [long_failed_breakout_dropped]
   is load-bearing here, not incidentally satisfied: k is ARMED and the FTH
   specimen WOULD be counted (the raw count runs over the macro-independent
   candidate list), so only the wrapper forces the reported 0. Deleting the
   wrapper turns this red. *)
let test_failed_breakout_dropped_is_zero_when_macro_closes_longs _ =
  let result =
    screen
      ~config:{ cfg with failed_breakout_tolerance_pct = 0.05 }
      ~macro_trend:Bearish ~sector_map:(empty_sector_map ())
      ~stocks:
        [
          breakout_analysis ~ticker:"FTH" ~breakout_price:(Some 36.93)
            ~current_close:(Some 28.0);
        ]
      ~held_tickers:[]
  in
  assert_that result.cascade_diagnostics
    (all_of
       [
         field
           (fun (d : cascade_diagnostics) -> d.long_macro_admitted)
           (equal_to 0);
         field
           (fun (d : cascade_diagnostics) -> d.long_failed_breakout_dropped)
           (equal_to 0);
       ])

(* End-to-end: a negative k leaves the whole cascade inert, exactly like 0.0. *)
let test_failed_breakout_negative_tolerance_is_inert _ =
  let result =
    screen_one ~failed_breakout_tolerance_pct:(-0.05)
      (breakout_analysis ~ticker:"FTH" ~breakout_price:(Some 36.93)
         ~current_close:(Some 28.0))
  in
  assert_that result
    (all_of
       [
         field
           (fun (r : result) ->
             List.map r.buy_candidates ~f:(fun c -> c.ticker))
           (elements_are [ equal_to "FTH" ]);
         field
           (fun (r : result) ->
             r.cascade_diagnostics.long_failed_breakout_dropped)
           (equal_to 0);
         field (fun (r : result) -> r.watchlist) is_empty;
       ])

(* The reason string names the level the close fell below, so the report row is
   self-explanatory. *)
let test_failed_breakout_reason_mentions_prices _ =
  assert_that
    (failed_breakout_reason ~tolerance_pct:0.05 ~breakout_price:(Some 36.93)
       ~current_raw_close:(Some 28.0))
    (is_some_and
       (matching ~msg:"reason names close and breakout"
          (fun r ->
            if
              String.is_substring r ~substring:"28.00"
              && String.is_substring r ~substring:"36.93"
            then Some ()
            else None)
          (equal_to ())))

(* The boolean gate is exactly the negation of "a reason exists" — they cannot
   drift. *)
let test_failed_breakout_boolean_agrees_with_reason _ =
  let cases =
    [ (Some 100.0, Some 90.0); (Some 100.0, Some 99.0); (None, Some 1.0) ]
  in
  assert_that
    (List.map cases ~f:(fun (breakout_price, current_raw_close) ->
         Bool.equal
           (passes_failed_breakout ~tolerance_pct:0.05 ~breakout_price
              ~current_raw_close)
           (Option.is_none
              (failed_breakout_reason ~tolerance_pct:0.05 ~breakout_price
                 ~current_raw_close))))
    (elements_are [ equal_to true; equal_to true; equal_to true ])

(** The admitted Stage1 -> Stage2 tape of {!test_candidate_has_suggested_entry},
    stored the way the bar store keeps a name that splits AFTER the as-of date:
    raw OHLC as traded, [adjusted_close] back-adjusted to the end of the data —
    so every bar's adjusted close is its raw close times [factor]. *)
let _later_split_bars ~factor =
  rising_bars_with_spike ~n:35 50.0 100.0 ~spike_idx:31
  |> List.map ~f:(fun (b : Daily_price.t) ->
      { b with adjusted_close = b.close_price *. factor })

(* #3659, through the real bar -> [Stock_analysis.analyze] path (the tests above
   hand-build [Stock_analysis.t], which is why nothing caught the basis mix). A
   2-for-1 split after the as-of date halves every stored adjusted close. Raw
   close 100.0 sits above the raw breakout (the base high, 90.0); the adjusted
   close 50.0 sits below the k = 5% floor, 90.0 * 0.95 = 85.5. One basis means
   the breakout stands, at each of the gate's three call sites: bought
   ([Screener_candidate_eval]), not counted as a failed breakout
   ([Screener_admission]), and not demoted to the watchlist
   ([Screener_watchlist], called directly because a bought name never reaches
   its gate). Red when any site compares the adjusted close. *)
let test_failed_breakout_later_split_raw_close_passes _ =
  let a =
    make_analysis "SPLITS"
      (Some (Stage1 { weeks_in_base = 10 }))
      (_later_split_bars ~factor:0.5)
  in
  let result = screen_one ~failed_breakout_tolerance_pct:0.05 a in
  let watchlist_row =
    Screener_watchlist.entry ~weights:cfg.weights
      ~thresholds:cfg.grade_thresholds
      ~early_stage2_max_weeks:cfg.early_stage2_max_weeks
      ~failed_breakout_tolerance_pct:0.05 ~buy_tickers:String.Set.empty
      (a, make_sector "Tech")
  in
  assert_that (a, result, watchlist_row)
    (all_of
       [
         field
           (fun (a, _, _) -> a.Stock_analysis.breakout_price)
           (is_some_and (float_equal 90.0));
         field
           (fun (a, _, _) -> a.Stock_analysis.current_close)
           (is_some_and (float_equal 50.0));
         field
           (fun (a, _, _) -> a.Stock_analysis.current_raw_close)
           (is_some_and (float_equal 100.0));
         field
           (fun (_, (r : result), _) ->
             List.map r.buy_candidates ~f:(fun c -> c.ticker))
           (elements_are [ equal_to "SPLITS" ]);
         field
           (fun (_, (r : result), _) ->
             r.cascade_diagnostics.long_failed_breakout_dropped)
           (equal_to 0);
         field
           (fun (_, _, row) ->
             Option.exists row ~f:(fun (_, reason) ->
                 String.is_substring reason ~substring:"Failed breakout"))
           (equal_to false);
       ])

(* The knob round-trips through the config sexp, and an omitted field
   deserialises to the 0.0 no-op — older config sexps that predate this knob
   keep their behaviour. *)
(* ------------------------------------------------------------------ *)
(* W1 — book §4.4 rule 2: long-side RS admission floor (#2381)          *)
(* ------------------------------------------------------------------ *)

(** A long candidate that is admitted on every gate except RS, with
    [current_normalized] injected. [rising_bars_with_spike ~spike_idx:31] is the
    same admitted shape {!test_candidate_has_suggested_entry} uses, so any
    rejection below is attributable to the RS gate alone. [benchmark_bars] is
    empty in {!make_analysis}, so the analyzer leaves [rs = None] and the
    injected value is the only RS in play. *)
let _long_stock_with_rs ?(trend = (Positive_rising : Weinstein_types.rs_trend))
    normalized =
  let bars = rising_bars_with_spike ~n:35 50.0 100.0 ~spike_idx:31 in
  let base =
    make_analysis "RSGATE" (Some (Stage1 { weeks_in_base = 10 })) bars
  in
  match normalized with
  | None -> { base with rs = None }
  | Some current_normalized ->
      let rs : Rs.result =
        { current_rs = 1.0; current_normalized; trend; history = [] }
      in
      { base with rs = Some rs }

let _screen_long ~min_rs_normalized ~stock =
  screen
    ~config:{ cfg with min_rs_normalized }
    ~macro_trend:Bullish ~sector_map:(empty_sector_map ()) ~stocks:[ stock ]
    ~held_tickers:[]

(* 0.90 is inside the measured admitted population — ladder-v4 cell 00 puts p10
   at 0.910 — so this is the real cohort the gate would remove, not a synthetic
   extreme. *)
let test_rs_gate_default_admits_negative_territory _ =
  let result =
    _screen_long ~min_rs_normalized:default_config.min_rs_normalized
      ~stock:(_long_stock_with_rs (Some 0.90))
  in
  assert_that result.buy_candidates (size_is 1)

let test_rs_gate_armed_rejects_negative_territory _ =
  let result =
    _screen_long ~min_rs_normalized:1.0 ~stock:(_long_stock_with_rs (Some 0.90))
  in
  assert_that result.buy_candidates is_empty

let test_rs_gate_armed_admits_positive_territory _ =
  let result =
    _screen_long ~min_rs_normalized:1.0 ~stock:(_long_stock_with_rs (Some 1.05))
  in
  assert_that result.buy_candidates (size_is 1)

(* The comparison is strict, so the zero line itself is positive territory. This
   is what makes [min_rs_normalized = 0.0] an exact no-op rather than one that
   depends on no candidate ever landing on 0.0. *)
let test_rs_gate_zero_line_is_admitted _ =
  let result =
    _screen_long ~min_rs_normalized:1.0 ~stock:(_long_stock_with_rs (Some 1.0))
  in
  assert_that result.buy_candidates (size_is 1)

(* Mirrors [rs_blocks_short], which treats absent RS as not-strong. The book
   prohibits buying on established negative RS; a missing series does not
   establish it. *)
let test_rs_gate_absent_rs_does_not_block _ =
  let result =
    _screen_long ~min_rs_normalized:1.0 ~stock:(_long_stock_with_rs None)
  in
  assert_that result.buy_candidates (size_is 1)

(* The cascade diagnostics run a second, independently-written admission path
   ([Screener_admission.count_long_phases]). If the gate were wired into only
   one of them the counts would silently disagree with the live cascade. The
   long triple carries no RS phase of its own, so an RS rejection must show up
   as sector-admitted-but-not-grade-admitted. *)
let test_rs_gate_diagnostics_track_live_rejection _ =
  let result =
    _screen_long ~min_rs_normalized:1.0 ~stock:(_long_stock_with_rs (Some 0.90))
  in
  assert_that result.cascade_diagnostics
    (all_of
       [
         field (fun d -> d.long_sector_admitted) (equal_to 1);
         field (fun d -> d.long_grade_admitted) (equal_to 0);
       ])

(* The trends that can actually co-occur with a sub-1.0 level are
   Negative_declining, Negative_improving, Bearish_crossover, and (degenerately,
   per #2380) Positive_flat. Bullish_crossover CANNOT: Rs._classify_trend emits
   it only when cur > 1.0, and that same float is current_normalized — pinned by
   test_bullish_crossover_implies_positive_territory in the Rs suite. An earlier
   revision of this file tested a hand-built {0.90, Bullish_crossover} fixture
   that the module cannot construct; it was removed with the exemption it
   guarded. *)
(* The canonical rule 2 case: below the zero line and declining. *)
let test_rs_gate_declining_below_the_line_is_blocked _ =
  let result =
    _screen_long ~min_rs_normalized:1.0
      ~stock:(_long_stock_with_rs ~trend:Negative_declining (Some 0.90))
  in
  assert_that result.buy_candidates is_empty

(* Improving but still below the line is STILL blocked — Negative_improving's
   own type docstring reads "RS still negative but improving — watch, not yet a
   buy". This is the test that would fail if anyone re-introduced a trend
   exemption wide enough to admit it. *)
let test_rs_gate_improving_but_still_negative_is_blocked _ =
  let result =
    _screen_long ~min_rs_normalized:1.0
      ~stock:(_long_stock_with_rs ~trend:Negative_improving (Some 0.90))
  in
  assert_that result.buy_candidates is_empty

(* ------------------------------------------------------------------ *)
(* Positive_declining consumers (issue #2556)                           *)
(*                                                                      *)
(* The state itself is produced by [Rs] behind                          *)
(* [Rs.config.enable_positive_declining] and pinned there; these three  *)
(* pin what the SCREENER does with it once produced. Fixtures inject    *)
(* the trend directly (the same construction the surrounding RS-gate    *)
(* tests use), so each consumer is exercised independently of the       *)
(* classifier's arming.                                                 *)
(*                                                                      *)
(* Every case is asserted as a PAIR against [Positive_flat] — the state *)
(* this cohort used to be reported as — so a failure names the          *)
(* divergence rather than an absolute value that could drift with a     *)
(* weight change.                                                       *)
(* ------------------------------------------------------------------ *)

(* Long admission: [Positive_declining] is rejected while [Positive_flat] at the
   same (comfortably positive) level is admitted. The RS LEVEL is identical
   across the pair, so the rejection is attributable to the trend alone and not
   to [min_rs_normalized]. Book §4.4 Ch. 4: "don't ever buy that stock". *)
let test_positive_declining_blocks_long_admission _ =
  let admitted_count trend =
    List.length
      (_screen_long ~min_rs_normalized:default_config.min_rs_normalized
         ~stock:(_long_stock_with_rs ~trend (Some 1.05)))
        .buy_candidates
  in
  assert_that
    (admitted_count Positive_flat, admitted_count Positive_declining)
    (equal_to (1, 0))

(* Scoring: the long-side RS signal contributes nothing for
   [Positive_declining], against [w_positive_rs / 2] for [Positive_flat]. Zero
   rather than a negative penalty because the book dictates no magnitude — a
   graded penalty would be a scoring axis, not part of arming the state. *)
let test_positive_declining_scores_no_rs_points _ =
  let sector = make_sector "Tech" in
  let rs_points trend =
    long_score_components ~weights:default_scoring_weights ~sector
      (_long_stock_with_rs ~trend (Some 1.05))
    |> List.filter ~f:(fun (label, _) -> String.is_prefix label ~prefix:"RS ")
    |> List.sum (module Int) ~f:snd
  in
  assert_that
    (rs_points Positive_flat, rs_points Positive_declining)
    (equal_to (default_scoring_weights.w_positive_rs / 2, 0))

(* ------------------------------------------------------------------ *)
(* w_positive_rs_flat — configurable RS-flat points (B2)                *)
(* ------------------------------------------------------------------ *)

(* The five long-side RS states every B2 pin walks, in a fixed order so a
   failure names the state by position. *)
let _rs_states : Weinstein_types.rs_trend list =
  [
    Bullish_crossover;
    Positive_rising;
    Positive_flat;
    Positive_declining;
    Negative_improving;
  ]

(* The long-side RS [(label, points)] components for each of [_rs_states] under
   [weights]; the RS level (1.05) is identical across states, so any difference
   is attributable to the trend alone. *)
let _rs_long_components weights =
  let sector = make_sector "Tech" in
  List.map _rs_states ~f:(fun trend ->
      long_score_components ~weights ~sector
        (_long_stock_with_rs ~trend (Some 1.05))
      |> List.filter ~f:(fun (label, _) -> String.is_prefix label ~prefix:"RS "))

(* [None] (the default) reproduces today's points for all five states: 30
   crossover, 20 rising, 10 flat ([w_positive_rs / 2]), 0 declining, 0
   negative. Absolute literals, so a drift of the fallback is caught here. *)
let test_w_positive_rs_flat_none_preserves_points _ =
  assert_that
    (_rs_long_components default_scoring_weights)
    (equal_to
       [
         [ ("RS bullish crossover", 30) ];
         [ ("RS positive & rising", 20) ];
         [ ("RS positive", 10) ];
         [];
         [];
       ])

(* [Some 20] scores flat the same as rising and touches nothing else: the other
   four states and the flat arm's label are unchanged. *)
let test_w_positive_rs_flat_some_equalises_rising_and_flat _ =
  assert_that
    (_rs_long_components
       { default_scoring_weights with w_positive_rs_flat = Some 20 })
    (equal_to
       [
         [ ("RS bullish crossover", 30) ];
         [ ("RS positive & rising", 20) ];
         [ ("RS positive", 20) ];
         [];
         [];
       ])

(* The field is long-only: the short side's [Negative_improving] arm keeps
   [w_positive_rs / 2] whatever [w_positive_rs_flat] says. *)
let test_w_positive_rs_flat_leaves_short_side _ =
  let sector = make_sector "Tech" in
  let short_rs weights =
    short_score_components ~weights ~sector
      (_long_stock_with_rs ~trend:Negative_improving (Some 0.9))
    |> List.filter ~f:(fun (label, _) -> String.is_prefix label ~prefix:"RS ")
  in
  assert_that
    ( short_rs default_scoring_weights,
      short_rs { default_scoring_weights with w_positive_rs_flat = Some 20 } )
    (equal_to ([ ("RS negative", 10) ], [ ("RS negative", 10) ]))

(* Override-resolution contract, as for [w_early_stage2]: the field is present
   in the serialized default (so an overlay spec can target
   [screening_config.weights.w_positive_rs_flat]), a sexp missing it parses to
   [None], and [Some v] round-trips. *)
let test_w_positive_rs_flat_sexp_present_and_roundtrips _ =
  let default_str =
    Sexp.to_string (sexp_of_scoring_weights default_scoring_weights)
  in
  let parsed_missing =
    scoring_weights_of_sexp
      (Sexp.of_string
         "((w_stage2_breakout 30)(w_strong_volume 20)(w_adequate_volume \
          10)(w_positive_rs 20)(w_bullish_rs_crossover 10)(w_clean_resistance \
          15)(w_sector_strong 10)(w_late_stage2_penalty -15))")
  in
  let roundtrip =
    scoring_weights_of_sexp
      (sexp_of_scoring_weights
         { default_scoring_weights with w_positive_rs_flat = Some 20 })
  in
  assert_that
    ( String.is_substring default_str ~substring:"w_positive_rs_flat",
      parsed_missing.w_positive_rs_flat,
      roundtrip.w_positive_rs_flat )
    (equal_to (true, None, Some 20))

(* Short admission: [Positive_declining] does NOT block, though [Positive_flat]
   at the same level does. Ch. 7's short-selling criterion 4 draws exactly that
   line: "While it's OK if the relative strength is above the zero line on the
   Mansfield chart, it must have clearly topped out and started trending
   lower." [Positive_declining] satisfies the permission clause; [Positive_flat]
   has not "clearly topped out", so it stays blocked. This is the one consumer
   where the new state sides with the negative group. *)
let test_positive_declining_does_not_block_shorts _ =
  let blocks trend =
    Screener_admission.rs_blocks_short
      (Some
         ({ current_rs = 1.05; current_normalized = 1.05; trend; history = [] }
           : Rs.result))
  in
  assert_that
    (blocks Positive_flat, blocks Positive_declining)
    (equal_to (true, false))

let test_rs_gate_sexp_round_trips _ =
  let armed = { default_config with min_rs_normalized = 1.0 } in
  let omitted =
    config_of_sexp
      (Sexp.of_string
         (String.substr_replace_first
            (Sexp.to_string (sexp_of_config default_config))
            ~pattern:"(min_rs_normalized 0)" ~with_:""))
  in
  assert_that
    ( (config_of_sexp (sexp_of_config armed)).min_rs_normalized,
      omitted.min_rs_normalized )
    (equal_to (1.0, 0.0))

let test_failed_breakout_tolerance_sexp_round_trips _ =
  let armed = { default_config with failed_breakout_tolerance_pct = 0.05 } in
  let omitted =
    config_of_sexp
      (Sexp.of_string
         (String.substr_replace_first
            (Sexp.to_string (sexp_of_config default_config))
            ~pattern:"(failed_breakout_tolerance_pct 0)" ~with_:""))
  in
  assert_that
    ( (config_of_sexp (sexp_of_config armed)).failed_breakout_tolerance_pct,
      omitted.failed_breakout_tolerance_pct )
    (equal_to (0.05, 0.0))

(* The published [(label, points)] decomposition is exactly the signals the
   total score sums: the labels, in scoring order, equal the rationale, and the
   points sum to the score. This is the contract the weekly report relies on to
   show "70 = 30 + 20 + 20" without re-deriving any weight. *)
let test_long_score_components_decompose_the_score _ =
  let sector = make_sector "Tech" in
  let a = _breakout_analysis () in
  let score, rationale =
    score_long ~weights:default_scoring_weights ~sector a
  in
  let components =
    long_score_components ~weights:default_scoring_weights ~sector a
  in
  assert_that (List.map components ~f:fst) (equal_to rationale);
  assert_that (List.sum (module Int) components ~f:snd) (equal_to score)

(* ------------------------------------------------------------------ *)
(* entry_anchor_local_range_weeks: ticket-level entry anchor            *)
(* ------------------------------------------------------------------ *)

(** An admitting Stage-2 long whose graded breakout top is [breakout_price] and
    whose (optional) local-range top is [local_range_top]. Built on
    {!ranking_analysis} (fresh Stage-2, strong volume, positive RS) so [screen]
    admits it as a buy candidate. *)
let anchor_analysis ~ticker ~breakout_price ~local_range_top : Stock_analysis.t
    =
  {
    (ranking_analysis ~ticker ~rs_norm:1.0 ~weeks_advancing:2 ~volume_ratio:2.5) with
    breakout_price;
    local_range_top;
  }

let _screen_buys analysis =
  (screen ~config:cfg ~macro_trend:Bullish ~sector_map:(empty_sector_map ())
     ~stocks:[ analysis ] ~held_tickers:[])
    .buy_candidates

(** Knob off ([local_range_top = None]): the entry ticket anchors at the graded
    breakout top ([100.0]) → [suggested_entry = 100.0 *. 1.005 = 100.5] (default
    [entry_buffer_pct]), bit-identical to pre-feature behaviour. *)
let test_entry_anchor_graded_top_when_off _ =
  let a =
    anchor_analysis ~ticker:"AAA" ~breakout_price:(Some 100.0)
      ~local_range_top:None
  in
  assert_that (_screen_buys a)
    (elements_are
       [
         field
           (fun (c : scored_candidate) -> c.suggested_entry)
           (float_equal 100.5);
       ])

(** Knob armed ([local_range_top = Some 90.0], below the graded top): the entry
    ticket re-anchors at the local range top ([90.0 *. 1.005 = 90.45]) and the
    stop follows it ([90.45 *. 0.92]). The candidate is still admitted with the
    SAME grade / score / side as with the knob off — admission and grading read
    [breakout_price] (unchanged); only the entry / stop / risk ticket moves. *)
let test_entry_anchor_local_top_when_armed _ =
  let off =
    anchor_analysis ~ticker:"AAA" ~breakout_price:(Some 100.0)
      ~local_range_top:None
  in
  let on =
    anchor_analysis ~ticker:"AAA" ~breakout_price:(Some 100.0)
      ~local_range_top:(Some 90.0)
  in
  let c_off = List.hd_exn (_screen_buys off) in
  assert_that (_screen_buys on)
    (elements_are
       [
         all_of
           [
             field
               (fun (c : scored_candidate) -> c.suggested_entry)
               (float_equal 90.45);
             field (fun c -> c.suggested_stop) (float_equal (90.45 *. 0.92));
             field (fun c -> c.grade) (equal_to c_off.grade);
             field (fun c -> c.score) (equal_to c_off.score);
             field (fun c -> c.side) (equal_to c_off.side);
           ];
       ])

(* ------------------------------------------------------------------ *)
(* entry_cap_local_range_weeks: stale-entry cap (H2′, #3594)           *)
(* ------------------------------------------------------------------ *)

(** A graded top of [100.0] carrying the ticket level {!Stock_analysis} stores
    when the cap is armed over a current range topping at [range_top] (replace
    anchor off): {!Stale_entry_cap.ticket_anchor}. *)
let capped_analysis ~range_top =
  anchor_analysis ~ticker:"AAA" ~breakout_price:(Some 100.0)
    ~local_range_top:
      (Stale_entry_cap.ticket_anchor ~range_top:None ~cap_top:(Some range_top)
         ~breakout_price:(Some 100.0))

(** E above T: the graded top [100] sits above the current range [90], so the
    ticket rests at [90 *. 1.005 = 90.45] (the screener's own
    [entry_buffer_pct]); the stop and risk follow it; the audit arm is
    [Local_range_top]. Grade / score / side equal the uncapped candidate's —
    admission and grading never see the cap. *)
let test_stale_cap_lowers_entry_stop_and_risk _ =
  let c_off =
    List.hd_exn
      (_screen_buys
         (anchor_analysis ~ticker:"AAA" ~breakout_price:(Some 100.0)
            ~local_range_top:None))
  in
  assert_that
    (_screen_buys (capped_analysis ~range_top:90.0))
    (elements_are
       [
         all_of
           [
             field
               (fun (c : scored_candidate) -> c.suggested_entry)
               (float_equal 90.45);
             field (fun c -> c.suggested_stop) (float_equal (90.45 *. 0.92));
             field (fun c -> c.risk_pct) (float_equal 0.08);
             field entry_anchor_kind (equal_to Local_range_top);
             field (fun c -> c.grade) (equal_to c_off.grade);
             field (fun c -> c.score) (equal_to c_off.score);
             field (fun c -> c.side) (equal_to c_off.side);
           ];
       ])

(** E at or below T: a current range topping at [100] (equal) or [110] (above)
    leaves the ticket exactly as with the cap off — graded top [100 *. 1.005],
    arm [Breakout]. *)
let test_stale_cap_leaves_entry_at_or_below_range _ =
  let unchanged =
    all_of
      [
        field
          (fun (c : scored_candidate) -> c.suggested_entry)
          (float_equal 100.5);
        field entry_anchor_kind (equal_to Breakout);
      ]
  in
  assert_that
    (List.concat_map [ 100.0; 110.0 ] ~f:(fun range_top ->
         _screen_buys (capped_analysis ~range_top)))
    (elements_are [ unchanged; unchanged ])

(* ------------------------------------------------------------------ *)
(* #3056: continuation-buy entry anchor (consolidation_high)           *)
(* ------------------------------------------------------------------ *)

(** A continuation-detector result. [hit] is [is_continuation]; [high] is the
    detector's [consolidation_high]. *)
let continuation_result ~hit ~high : Continuation.result =
  {
    is_continuation = hit;
    pullback_low = Some 110.0;
    consolidation_high = Some high;
    ma_slope_observed = 0.05;
  }

(** A Stage-2 long on a continuation tape: graded (old) base top [100.0], close
    [125.0], MA [100.0]. [~mature:true] makes it a week-20 Stage 2 with no
    Stage1 prior, so only the continuation arm can admit it; [~mature:false]
    keeps the fresh Stage1→Stage2 prior so the freshness arm admits it. *)
let continuation_tape ?(local_range_top = None) ~mature ~continuation () :
    Stock_analysis.t =
  let weeks_advancing = if mature then 20 else 2 in
  {
    (ranking_analysis ~ticker:"CONT" ~rs_norm:1.0 ~weeks_advancing
       ~volume_ratio:2.5)
    with
    breakout_price = Some 100.0;
    current_close = Some 125.0;
    current_raw_close = Some 125.0;
    prior_stage =
      (if mature then Some (Stage2 { weeks_advancing = 19; late = false })
       else Some (Stage1 { weeks_in_base = 10 }));
    continuation;
    local_range_top;
  }

(** Flag on, detector hit, mature Stage 2 (continuation-only admission): the
    ticket anchors at [consolidation_high = 120.0] → entry
    [120.0 *. 1.005 = 120.6], stop [120.6 *. 0.92], risk 8%. [swing_target]
    still comes from the graded [breakout = 100.0] and the base-low proxy [85.0]
    → [115.0]. *)
let test_continuation_anchor_at_consolidation_high _ =
  let a =
    continuation_tape ~mature:true
      ~continuation:(Some (continuation_result ~hit:true ~high:120.0))
      ()
  in
  assert_that (_screen_buys a)
    (elements_are
       [
         all_of
           [
             field
               (fun (c : scored_candidate) -> c.suggested_entry)
               (float_equal 120.6);
             field (fun c -> c.suggested_stop) (float_equal (120.6 *. 0.92));
             field (fun c -> c.risk_pct) (float_equal 0.08);
             field (fun c -> c.swing_target) (is_some_and (float_equal 115.0));
           ];
       ])

(** Flag off ([continuation = None]), same tapes: the fresh name keeps the
    graded-top ticket [100.0 *. 1.005 = 100.5] and the mature name is not
    admitted at all — admission and ticket are both pre-#3056. *)
let test_continuation_anchor_flag_off_same_tape _ =
  let fresh = continuation_tape ~mature:false ~continuation:None () in
  let mature = continuation_tape ~mature:true ~continuation:None () in
  assert_that
    (_screen_buys fresh, _screen_buys mature)
    (all_of
       [
         field fst
           (elements_are
              [
                field
                  (fun (c : scored_candidate) -> c.suggested_entry)
                  (float_equal 100.5);
              ]);
         field snd is_empty;
       ])

(** Flag on, detector ran but MISSED ([is_continuation = false]) on a fresh
    breakout: the consolidation high is ignored and the ticket stays at the
    graded top [100.5] — a non-continuation candidate is unchanged. *)
let test_continuation_anchor_ignored_on_detector_miss _ =
  let a =
    continuation_tape ~mature:false
      ~continuation:(Some (continuation_result ~hit:false ~high:120.0))
      ()
  in
  assert_that (_screen_buys a)
    (elements_are
       [
         field
           (fun (c : scored_candidate) -> c.suggested_entry)
           (float_equal 100.5);
       ])

(** Precedence: with both the continuation hit ([120.0]) and the local-range
    knob ([126.0]) populated, the continuation anchor wins → [120.6]; when the
    detector misses, the local-range top applies → [126.0 *. 1.005 = 126.63]. *)
let test_continuation_anchor_outranks_local_range_top _ =
  let tape ~hit =
    continuation_tape ~mature:false ~local_range_top:(Some 126.0)
      ~continuation:(Some (continuation_result ~hit ~high:120.0))
      ()
  in
  let entries a =
    List.map (_screen_buys a) ~f:(fun (c : scored_candidate) ->
        c.suggested_entry)
  in
  assert_that
    (entries (tape ~hit:true), entries (tape ~hit:false))
    (all_of
       [
         field fst (elements_are [ float_equal 120.6 ]);
         field snd (elements_are [ float_equal 126.63 ]);
       ])

(** Shorts never take the continuation anchor: a short candidate carrying a
    (synthetic) continuation hit keeps exactly the entry it has without one. *)
let test_continuation_anchor_not_applied_to_shorts _ =
  let stocks, sector_map = short_setup () in
  let with_hit =
    List.map stocks ~f:(fun (a : Stock_analysis.t) ->
        {
          a with
          continuation = Some (continuation_result ~hit:true ~high:500.0);
        })
  in
  let short_entries stocks =
    (screen ~config:cfg ~macro_trend:Bearish ~sector_map ~stocks
       ~held_tickers:[])
      .short_candidates
    |> List.map ~f:(fun (c : scored_candidate) -> c.suggested_entry)
  in
  let baseline = short_entries stocks in
  assert_that (short_entries with_hit) (all_of [ size_is 1; equal_to baseline ])

(* ------------------------------------------------------------------ *)
(* #3074: entry_anchor_kind names the arm that anchored the ticket     *)
(* ------------------------------------------------------------------ *)

(** The screened candidate's [(entry_anchor_kind, suggested_entry)]: the kind is
    pinned together with the level it claims to describe. *)
let _kind_and_entry (c : scored_candidate) =
  (entry_anchor_kind c, c.suggested_entry)

let _anchor_specimen ~kind ~entry =
  elements_are
    [
      all_of
        [
          field (fun c -> fst (_kind_and_entry c)) (equal_to kind);
          field (fun c -> snd (_kind_and_entry c)) (float_equal entry);
        ];
    ]

let test_entry_anchor_kind_breakout _ =
  assert_that
    (_screen_buys
       (anchor_analysis ~ticker:"AAA" ~breakout_price:(Some 100.0)
          ~local_range_top:None))
    (_anchor_specimen ~kind:Breakout ~entry:100.5)

let test_entry_anchor_kind_local_range_top _ =
  assert_that
    (_screen_buys
       (anchor_analysis ~ticker:"AAA" ~breakout_price:(Some 100.0)
          ~local_range_top:(Some 90.0)))
    (_anchor_specimen ~kind:Local_range_top ~entry:90.45)

let test_entry_anchor_kind_continuation _ =
  assert_that
    (_screen_buys
       (continuation_tape ~mature:true
          ~continuation:(Some (continuation_result ~hit:true ~high:120.0))
          ()))
    (_anchor_specimen ~kind:Continuation ~entry:120.6)

(** No [breakout_price]: the ticket anchors at the MA fallback
    [ma_value *. (1 + breakout_fallback_pct)], and the kind says so. The kind is
    read off the candidate's own analysis, so the specimen rewrites the admitted
    candidate's analysis rather than relying on [screen] admitting a name with
    no graded top. *)
let test_entry_anchor_kind_ma_fallback _ =
  let c =
    List.hd_exn
      (_screen_buys
         (anchor_analysis ~ticker:"AAA" ~breakout_price:(Some 100.0)
            ~local_range_top:None))
  in
  assert_that
    (entry_anchor_kind
       { c with analysis = { c.analysis with breakout_price = None } })
    (equal_to Ma_fallback)

(** A short carrying a continuation hit never reports [Continuation]: the arm is
    long-only, matching the anchored level (see
    [test_continuation_anchor_not_applied_to_shorts]). *)
let test_entry_anchor_kind_short_never_continuation _ =
  let stocks, sector_map = short_setup () in
  let with_hit =
    List.map stocks ~f:(fun (a : Stock_analysis.t) ->
        {
          a with
          continuation = Some (continuation_result ~hit:true ~high:500.0);
        })
  in
  assert_that
    (screen ~config:cfg ~macro_trend:Bearish ~sector_map ~stocks:with_hit
       ~held_tickers:[])
      .short_candidates
    (elements_are [ field entry_anchor_kind (not_ (equal_to Continuation)) ])

(* ------------------------------------------------------------------ *)
(* #3131: a short ticket rests at the breakdown, not the base top      *)
(* ------------------------------------------------------------------ *)

(** RMD 2008-02-22 shape: base top 54.58 (the old [suggested_entry] 54.85 is
    that plus the 0.5 % buffer), support floor 44.00 well below it, a
    [local_range_top] above the top (an arm a short must not take either). The
    close at decision was 41.07, so a top-anchored sell-stop sat 34 % above the
    market and never filled. *)
let _rmd_short_candidates ~breakdown_price =
  let stocks, sector_map = short_setup () in
  let rmd =
    List.map stocks ~f:(fun (a : Stock_analysis.t) ->
        {
          a with
          breakout_price = Some 54.58;
          breakdown_price;
          local_range_top = Some 55.0;
        })
  in
  (screen ~config:cfg ~macro_trend:Bearish ~sector_map ~stocks:rmd
     ~held_tickers:[])
    .short_candidates

(* The sell-stop rests at the breakdown with the buffer mirrored downward:
   44.00 * (1 - 0.005) = 43.78, and the short's stop sits above it. *)
let test_short_ticket_anchors_at_breakdown _ =
  assert_that
    (_rmd_short_candidates ~breakdown_price:(Some 44.0))
    (elements_are
       [
         all_of
           [
             field entry_anchor_kind (equal_to Breakdown);
             field (fun c -> c.suggested_entry) (float_equal 43.78);
             field
               (fun c -> c.suggested_stop)
               (float_equal
                  (43.78 *. (1.0 +. cfg.candidate_params.short_stop_pct)));
           ];
       ])

(* No support floor: the short falls back to the MA mirrored below it,
   [ma_value * (1 - breakout_fallback_pct)] less the buffer, never the top. *)
let test_short_ticket_ma_fallback_below_ma _ =
  let expected (c : scored_candidate) =
    let p = cfg.candidate_params in
    let raw =
      c.analysis.stage.ma_value
      *. (1.0 -. p.breakout_fallback_pct)
      *. (1.0 -. p.entry_buffer_pct)
    in
    Float.round_nearest (raw *. 100.0) /. 100.0
  in
  assert_that
    (_rmd_short_candidates ~breakdown_price:None)
    (elements_are
       [
         all_of
           [
             field entry_anchor_kind (equal_to Ma_fallback);
             field (fun c -> c.suggested_entry -. expected c) (float_equal 0.0);
           ];
       ])

(* ------------------------------------------------------------------ *)
(* #3069: w_continuation ranks continuation hits                       *)
(* ------------------------------------------------------------------ *)

let _cont_score ~w_continuation a =
  score_long
    ~weights:{ default_scoring_weights with w_continuation }
    ~sector:(make_sector "Tech") a

let _mature_hit () =
  continuation_tape ~mature:true
    ~continuation:(Some (continuation_result ~hit:true ~high:120.0))
    ()

let _mature_plain () = continuation_tape ~mature:true ~continuation:None ()

(* Default (0): a mature continuation hit scores exactly as the same tape with
   no continuation result, rationale included, so flag-off is bit-identical. *)
let test_w_continuation_default_is_a_no_op _ =
  assert_that
    (_cont_score ~w_continuation:0 (_mature_hit ()))
    (equal_to (_cont_score ~w_continuation:0 (_mature_plain ())))

(* Armed at the fresh-breakout weight (30): the mature hit gains exactly 30 and
   a "Continuation buy" reason, so it outranks the plain mature Stage 2. *)
let test_w_continuation_armed_outranks_plain_mature _ =
  let plain_score, _ = _cont_score ~w_continuation:30 (_mature_plain ()) in
  assert_that
    (_cont_score ~w_continuation:30 (_mature_hit ()))
    (all_of
       [
         field fst (equal_to (plain_score + 30));
         field
           (fun (_, reasons) ->
             List.count reasons ~f:(String.equal "Continuation buy"))
           (equal_to 1);
       ])

(* No double count: a fresh Stage1→Stage2 breakout that also carries a
   continuation hit scores the breakout arm only, the same as without it. *)
let test_w_continuation_not_added_to_fresh_breakout _ =
  let fresh continuation = continuation_tape ~mature:false ~continuation () in
  assert_that
    (_cont_score ~w_continuation:30
       (fresh (Some (continuation_result ~hit:true ~high:120.0))))
    (equal_to (_cont_score ~w_continuation:30 (fresh None)))

(* A detector miss earns nothing even when armed. *)
let test_w_continuation_ignores_detector_miss _ =
  let miss =
    continuation_tape ~mature:true
      ~continuation:(Some (continuation_result ~hit:false ~high:120.0))
      ()
  in
  assert_that
    (_cont_score ~w_continuation:30 miss)
    (equal_to (_cont_score ~w_continuation:30 (_mature_plain ())))

(* ------------------------------------------------------------------ *)
(* G2 (#2490): named cascade trace                                      *)
(* ------------------------------------------------------------------ *)

(* A mixed set: two clean breakout candidates and two decliners that cannot
   pass the breakout phase, so the phase counts below are non-trivial and a
   trace that collapsed every candidate to one phase would fail. *)
let _mixed_stocks () =
  let up t =
    make_analysis t
      (Some (Stage1 { weeks_in_base = 10 }))
      (rising_bars_with_spike ~n:35 50.0 100.0 ~spike_idx:31)
  in
  let down t =
    make_analysis t
      (Some (Stage2 { weeks_advancing = 6; late = false }))
      (declining_bars_with_spike ~n:35 100.0 50.0 ~spike_idx:31)
  in
  [ up "AAAA"; up "BBBB"; down "CCCC"; down "DDDD" ]

(** Run one screen and hand back both the result and the candidate list the
    cascade actually evaluated, via the G2 [?on_candidates] callback. *)
let _screen_capturing_candidates ?(config = cfg) ?sector_map ~macro_trend
    ~stocks () =
  let captured = ref [] in
  let result =
    screen_with_cooldown
      ~on_candidates:(fun cs -> captured := cs)
      ~config ~macro_trend
      ~sector_map:(Option.value sector_map ~default:(empty_sector_map ()))
      ~stocks ~held_tickers:[] ~as_of ~last_stop_out_dates:[] ()
  in
  (result, !captured)

let _long_trace ?(config = cfg) ~macro_trend ~candidates
    ~(result : Screener.result) () =
  Screener.long_outcomes ~weights:config.weights
    ~thresholds:config.grade_thresholds ~min_grade:config.min_grade
    ~min_score_override:config.min_score_override
    ~max_score_override:config.max_score_override
    ~volume_ratio_exclude_range:config.volume_ratio_exclude_range
    ~min_price:config.min_price
    ~failed_breakout_tolerance_pct:config.failed_breakout_tolerance_pct
    ~early_stage2_max_weeks:config.early_stage2_max_weeks
    ~min_rs_normalized:config.min_rs_normalized
    ~macro_admits:(not (equal_market_trend macro_trend Bearish))
    ~top_n_tickers:
      (String.Set.of_list
         (List.map result.buy_candidates ~f:(fun c -> c.ticker)))
    ~candidates

(** Short-side mirror of {!_long_trace}. [macro_admits] is the diagnostics'
    short gate ([macro_trend <> Bullish]), not the live [neutral_blocks_shorts]
    variant — the same rule {!_long_trace} follows on its side. *)
let _short_trace ?(config = cfg) ~macro_trend ~candidates
    ~(result : Screener.result) () =
  Screener.short_outcomes ~weights:config.weights
    ~thresholds:config.grade_thresholds ~min_grade:config.min_grade
    ~min_score_override:config.min_score_override
    ~max_score_override:config.max_score_override
    ~volume_ratio_exclude_range:config.volume_ratio_exclude_range
    ~min_price:config.min_price
    ~macro_admits:(not (equal_market_trend macro_trend Bullish))
    ~top_n_tickers:
      (String.Set.of_list
         (List.map result.short_candidates ~f:(fun c -> c.ticker)))
    ~candidates

(* Survivors at or past a phase: the trace is ordered breakout -> sector ->
   grade -> top_n, so "reached phase P" is "was not dropped before P". *)
let _reached_breakout (o : Screener.candidate_outcome) =
  match o.phase with
  | Dropped_at_macro | Dropped_at_breakout _ -> false
  | _ -> true

let _reached_sector (o : Screener.candidate_outcome) =
  _reached_breakout o
  && match o.phase with Dropped_at_sector -> false | _ -> true

let _reached_grade (o : Screener.candidate_outcome) =
  _reached_sector o
  && match o.phase with Dropped_at_grade | Dropped_at_rs -> false | _ -> true

let _is_admitted (o : Screener.candidate_outcome) =
  match o.phase with Screener.Admitted -> true | _ -> false

(** The anti-drift pin. The named trace and the counted [cascade_diagnostics]
    run the same admission predicates, so for any candidate set the trace's
    per-phase survivor counts must reproduce the diagnostics exactly. If they
    ever disagree, one of the two paths has been changed without the other —
    which is the failure mode that made a count-only diagnostic untrustworthy as
    a description of named candidates. *)
let test_trace_survivor_counts_match_cascade_diagnostics _ =
  let macro_trend = Bullish in
  let result, candidates =
    _screen_capturing_candidates ~macro_trend ~stocks:(_mixed_stocks ()) ()
  in
  let trace = _long_trace ~macro_trend ~candidates ~result () in
  let d = result.cascade_diagnostics in
  assert_that
    ( List.count trace ~f:_reached_breakout,
      List.count trace ~f:_reached_sector,
      List.count trace ~f:_reached_grade,
      List.count trace ~f:_is_admitted )
    (equal_to
       ( d.long_breakout_admitted,
         d.long_sector_admitted,
         d.long_grade_admitted,
         d.long_top_n_admitted ))

(** The trace must be a description of a real screen, not of an empty one — a
    version of the pin above that passed on all-zero counts would be vacuous.
    Pins that this fixture genuinely exercises both a survivor and a drop. *)
let test_trace_fixture_exercises_both_outcomes _ =
  let result, candidates =
    _screen_capturing_candidates ~macro_trend:Bullish ~stocks:(_mixed_stocks ())
      ()
  in
  let trace = _long_trace ~macro_trend:Bullish ~candidates ~result () in
  assert_that
    (List.count trace ~f:_is_admitted, List.count trace ~f:_reached_breakout)
    (all_of
       [
         field (fun (admitted, _) -> admitted) (gt (module Int_ord) 0);
         field
           (fun (_, reached) -> List.length trace - reached)
           (gt (module Int_ord) 0);
       ])

(** A bearish tape zeroes the long side's downstream counts
    ([Screener_cascade_diagnostics.build]); the trace must agree by reporting
    every candidate as [Dropped_at_macro] rather than silently tracing gates the
    live cascade never reached. *)
let test_trace_macro_blocked_side_matches_zeroed_counts _ =
  let macro_trend = Bearish in
  let result, candidates =
    _screen_capturing_candidates ~macro_trend ~stocks:(_mixed_stocks ()) ()
  in
  let trace = _long_trace ~macro_trend ~candidates ~result () in
  assert_that
    ( List.count trace ~f:(fun o ->
          match o.Screener.phase with Dropped_at_macro -> true | _ -> false),
      List.count trace ~f:_reached_breakout,
      result.cascade_diagnostics.long_breakout_admitted )
    (equal_to (List.length candidates, 0, 0))

(** [?on_candidates] is opt-in: omitting it must not perturb the screen. The
    default path is what every existing caller and golden runs. *)
let test_on_candidates_absent_is_a_no_op _ =
  let stocks = _mixed_stocks () in
  let with_cb, _ =
    _screen_capturing_candidates ~macro_trend:Bullish ~stocks ()
  in
  let without_cb =
    screen_with_cooldown ~config:cfg ~macro_trend:Bullish
      ~sector_map:(empty_sector_map ()) ~stocks ~held_tickers:[] ~as_of
      ~last_stop_out_dates:[] ()
  in
  assert_that
    (List.map without_cb.buy_candidates ~f:(fun c -> c.ticker))
    (equal_to (List.map with_cb.buy_candidates ~f:(fun c -> c.ticker)))

(* ------------------------------------------------------------------ *)
(* G2 trace: the Neutral tape — the drift hazard the docstring names    *)
(* ------------------------------------------------------------------ *)

let _dropped_at_top_n (o : Screener.candidate_outcome) =
  match o.phase with Dropped_at_top_n -> true | _ -> false

(** The scenario [long_outcomes]' docstring warns about: a Neutral tape with
    [neutral_blocks_longs] armed, where the {b live} evaluation emits zero
    [buy_candidates] but [Screener_cascade_diagnostics] still applies its own
    gate ([macro_trend <> Bearish]) and counts every downstream phase. The trace
    must follow the diagnostics' gate, not the live one, or the two disagree
    exactly here. *)
let _neutral_blocked_longs_screen () =
  let config = { cfg with neutral_blocks_longs = true } in
  let result, candidates =
    _screen_capturing_candidates ~config ~macro_trend:Neutral
      ~stocks:(_mixed_stocks ()) ()
  in
  (result, _long_trace ~config ~macro_trend:Neutral ~candidates ~result ())

let test_trace_neutral_tape_matches_cascade_diagnostics _ =
  let result, trace = _neutral_blocked_longs_screen () in
  let d = result.cascade_diagnostics in
  assert_that
    ( List.count trace ~f:_reached_breakout,
      List.count trace ~f:_reached_sector,
      List.count trace ~f:_reached_grade,
      List.count trace ~f:_is_admitted )
    (equal_to
       ( d.long_breakout_admitted,
         d.long_sector_admitted,
         d.long_grade_admitted,
         d.long_top_n_admitted ))

(** With longs blocked live, the screener emits no [buy_candidates], so
    [top_n_tickers] is empty and every gate-passing candidate must surface as
    [Dropped_at_top_n] — not as [Admitted] (which would claim entries that never
    happened) and not as [Dropped_at_macro] (which the diagnostics' gate did not
    apply). The final component keeps the pin non-vacuous: the fixture really
    does put candidates through the grade phase. *)
let test_trace_neutral_tape_gate_survivors_become_top_n_drops _ =
  let result, trace = _neutral_blocked_longs_screen () in
  let survivors = result.cascade_diagnostics.long_grade_admitted in
  assert_that
    ( List.length result.buy_candidates,
      List.count trace ~f:_dropped_at_top_n - survivors,
      survivors )
    (all_of
       [
         field (fun (buys, _, _) -> buys) (equal_to 0);
         field (fun (_, delta, _) -> delta) (equal_to 0);
         field (fun (_, _, n) -> n) (gt (module Int_ord) 0);
       ])

(* ------------------------------------------------------------------ *)
(* G2 trace: the short side — the only one with its own RS phase        *)
(* ------------------------------------------------------------------ *)

let _short_bars () = declining_bars_with_spike ~n:60 100.0 30.0 ~spike_idx:55

(* Book §11 hard gate: positive RS blocks a short outright, between the sector
   and grade phases. [make_analysis] passes empty [benchmark_bars], so the
   analyzer leaves [rs = None] and this injection is the only RS in play. *)
let _short_stock_with_positive_rs ticker =
  let base =
    make_analysis ticker (Some (Stage3 { weeks_topping = 8 })) (_short_bars ())
  in
  let rs : Rs.result =
    {
      current_rs = 1.0;
      current_normalized = 1.05;
      trend = Positive_rising;
      history = [];
    }
  in
  { base with rs = Some rs }

(* Four shapes, one per short-side outcome the phase ordering can produce below
   top-N: an admitted breakdown, one stopped by the RS hard gate, one that
   clears RS but misses the grade floor, and a riser that is not a breakdown
   candidate at all.

   The grade case is what makes the RS phase separable. RS and grade are
   monotone — a candidate blocked at RS necessarily fails grade too — so a
   fixture with only [SRSB] cannot tell the two phases apart: transposing them
   in [short_outcomes] leaves every outcome unchanged. Only a candidate with
   [rs = true, grade = false] distinguishes them. *)
let _mixed_short_stocks () =
  [
    make_analysis "SADM" (Some (Stage3 { weeks_topping = 8 })) (_short_bars ());
    _short_stock_with_positive_rs "SRSB";
    make_analysis "SGRD" (Some (Stage3 { weeks_topping = 8 })) (_short_bars ());
    make_analysis "SUPP"
      (Some (Stage1 { weeks_in_base = 10 }))
      (rising_bars_with_spike ~n:35 50.0 100.0 ~spike_idx:31);
  ]

(* [SGRD] sits in a Neutral sector; every other name is in a Weak one. The short
   sector gate blocks only [Strong], so [SGRD] clears sector and RS, but it
   forgoes the weak-sector scoring bonus and so scores strictly below [SADM] on
   otherwise identical bars. *)
let _short_sector_map () =
  sector_map_of
    (("SGRD", make_sector ~rating:Neutral "Utilities")
    :: List.map [ "SADM"; "SRSB"; "SUPP" ] ~f:(fun t ->
        (t, make_sector ~rating:Weak "Energy")))

(* The grade floor is pinned to [SADM]'s own score, so the weak-sector bonus —
   the only thing separating the two — is exactly what decides the grade phase:
   [SADM] clears the floor, [SGRD] (identical bars, no bonus) falls below it.
   Deriving the floor rather than writing a literal keeps the fixture correct if
   the scoring weights move. The same config drives the counted diagnostics, so
   the anti-drift comparison is unaffected. *)
let _short_cfg =
  let admitted_score =
    fst
      (score_short ~weights:cfg.weights
         ~sector:(make_sector ~rating:Weak "Energy")
         (make_analysis "SADM"
            (Some (Stage3 { weeks_topping = 8 }))
            (_short_bars ())))
  in
  { cfg with min_score_override = Some admitted_score }

let _short_screen () =
  let macro_trend = Bearish in
  let result, candidates =
    _screen_capturing_candidates ~config:_short_cfg ~macro_trend
      ~sector_map:(_short_sector_map ()) ~stocks:(_mixed_short_stocks ()) ()
  in
  (result, _short_trace ~config:_short_cfg ~macro_trend ~candidates ~result ())

let _reached_rs (o : Screener.candidate_outcome) =
  _reached_sector o && match o.phase with Dropped_at_rs -> false | _ -> true

(** The short-side mirror of
    {!test_trace_survivor_counts_match_cascade_diagnostics}. The short cascade
    is the only one with a standalone RS phase, so a phase-index slip between
    [short_outcomes] and [count_short_phases] is both most likely and least
    visible here — this pins all five phases against the counted diagnostics for
    the same candidate set. *)
let test_short_trace_survivor_counts_match_cascade_diagnostics _ =
  let result, trace = _short_screen () in
  let d = result.cascade_diagnostics in
  assert_that
    ( List.count trace ~f:_reached_breakout,
      List.count trace ~f:_reached_sector,
      List.count trace ~f:_reached_rs,
      List.count trace ~f:_reached_grade,
      List.count trace ~f:_is_admitted )
    (equal_to
       ( d.short_breakdown_admitted,
         d.short_sector_admitted,
         d.short_rs_hard_gate_admitted,
         d.short_grade_admitted,
         d.short_top_n_admitted ))

(** [Dropped_at_rs] is short-side-only, so nothing on the long side can produce
    it — without this the constructor exists in the schema but is never emitted
    by any test. Pinning [SRSB] and [SGRD] side by side is what separates the RS
    phase from the grade phase: they are adjacent in the enum and destructured
    positionally, so a transposition typechecks, and only a fixture holding both
    an RS-blocked and an RS-cleared-grade-failed name can see it. *)
let test_short_trace_names_every_phase_it_reaches _ =
  let _, trace = _short_screen () in
  assert_that
    (List.map trace ~f:(fun (o : Screener.candidate_outcome) ->
         (o.ticker, o.phase)))
    (elements_are
       [
         equal_to ("SADM", (Screener.Admitted : Screener.cascade_phase));
         equal_to ("SRSB", (Screener.Dropped_at_rs : Screener.cascade_phase));
         equal_to ("SGRD", (Screener.Dropped_at_grade : Screener.cascade_phase));
         equal_to
           ( "SUPP",
             (Screener.Dropped_at_breakout Stage_setup : Screener.cascade_phase)
           );
       ])

(* ------------------------------------------------------------------ *)
(* Breakout sub-reason (#2533)                                          *)
(* ------------------------------------------------------------------ *)

(* A clean Stage1 -> Stage2 breakout on rising bars with a volume spike: the
   name every sub-gate case below perturbs by exactly one dial. *)
let _gate_stock ticker =
  make_analysis ticker
    (Some (Stage1 { weeks_in_base = 10 }))
    (rising_bars_with_spike ~n:35 50.0 100.0 ~spike_idx:31)

let _gate_trace ?config ~candidates () =
  let macro_trend = Bullish in
  let result, screened =
    _screen_capturing_candidates ?config ~macro_trend
      ~sector_map:
        (sector_map_of
           (List.map candidates ~f:(fun (a : Stock_analysis.t) ->
                (a.ticker, make_sector ~rating:Neutral "Technology"))))
      ~stocks:candidates ()
  in
  _long_trace ?config ~macro_trend ~candidates:screened ~result ()

let _phases_of trace =
  List.map trace ~f:(fun (o : Screener.candidate_outcome) ->
      (o.ticker, o.phase))

(** The admitted control for the sub-gate cases: with every dial at its default
    no-op, the fixture reaches the top-N. Without it, a fixture that failed for
    an unrelated reason would still "pass" each sub-gate assertion below. *)
let test_breakout_gate_control_is_admitted _ =
  assert_that
    (_phases_of (_gate_trace ~candidates:[ _gate_stock "GATE" ] ()))
    (elements_are
       [ equal_to ("GATE", (Screener.Admitted : Screener.cascade_phase)) ])

(** [Price_floor] outranks every later gate: the fixture is a valid breakout, so
    only the armed liquidity floor can reject it. *)
let test_breakout_gate_names_price_floor _ =
  assert_that
    (_phases_of
       (_gate_trace
          ~config:{ cfg with min_price = 1_000_000.0 }
          ~candidates:[ _gate_stock "GATE" ]
          ()))
    (elements_are
       [
         equal_to
           ( "GATE",
             (Screener.Dropped_at_breakout Price_floor : Screener.cascade_phase)
           );
       ])

(** [Stage_setup] — the stage/entry-freshness arm, which #2490 identified as the
    funnel's dominant filter. A declining name off a prior Stage 2 fires no
    admission arm, so it is rejected before any volume or RS consideration. *)
let test_breakout_gate_names_stage_setup _ =
  assert_that
    (_phases_of
       (_gate_trace
          ~candidates:
            [
              make_analysis "GATE"
                (Some (Stage2 { weeks_advancing = 6; late = false }))
                (declining_bars_with_spike ~n:35 100.0 50.0 ~spike_idx:31);
            ]
          ()))
    (elements_are
       [
         equal_to
           ( "GATE",
             (Screener.Dropped_at_breakout Stage_setup : Screener.cascade_phase)
           );
       ])

(** [Volume_band] is the screener's own exclusion window, distinct from the
    breakout-bar volume confirmation ([Breakout_volume]). Excluding the whole
    ratio range rejects the otherwise-admitted control. *)
let test_breakout_gate_names_volume_band _ =
  assert_that
    (_phases_of
       (_gate_trace
          ~config:
            {
              cfg with
              volume_ratio_exclude_range =
                Some { low = 0.0; high = 1_000_000.0 };
            }
          ~candidates:[ _gate_stock "GATE" ]
          ()))
    (elements_are
       [
         equal_to
           ( "GATE",
             (Screener.Dropped_at_breakout Volume_band : Screener.cascade_phase)
           );
       ])

(** The control with its breakout-bar volume confirmation demoted below
    [Adequate]. This is the analysis-layer [Breakout_volume] arm reaching the
    screener through [_gate_of_rejection] — distinct from {!Volume_band} above,
    which is the screener's own exclusion window. *)
let _weak_breakout_volume (a : Stock_analysis.t) =
  {
    a with
    Stock_analysis.volume =
      Some
        {
          confirmation = Weak 0.4;
          event_volume = 400;
          avg_volume = 1000.0;
          volume_ratio = 0.4;
        };
  }

(** The control with negative-declining RS: the third [_gate_of_rejection] arm.
    [min_rs_normalized] stays at its [0.0] no-op, so the only gate this trips is
    the one {i inside} the long breakout predicate. *)
let _declining_rs (a : Stock_analysis.t) =
  {
    a with
    Stock_analysis.rs =
      Some
        {
          current_rs = 0.5;
          current_normalized = 0.5;
          trend = Negative_declining;
          history = [];
        };
  }

(** The control with its close collapsed far below the breakout level: armed at
    k = 5%, 50.0 sits well under 100.0 * 0.95. *)
let _collapsed_breakout (a : Stock_analysis.t) =
  {
    a with
    Stock_analysis.breakout_price = Some 100.0;
    current_close = Some 50.0;
    current_raw_close = Some 50.0;
  }

(** [Breakout_volume] driven end-to-end from the screener, which
    {!test_breakout_gate_names_stage_setup} could not reach: it is the second of
    [_gate_of_rejection]'s three arms. Transposing this arm with [Rs_declining]
    in that mapping typechecks and moves candidates between buckets, so only a
    fixture failing exactly one of the two can see the swap. *)
let test_breakout_gate_names_breakout_volume _ =
  assert_that
    (_phases_of
       (_gate_trace
          ~candidates:[ _weak_breakout_volume (_gate_stock "GATE") ]
          ()))
    (elements_are
       [
         equal_to
           ( "GATE",
             (Screener.Dropped_at_breakout Breakout_volume
               : Screener.cascade_phase) );
       ])

(** [Rs_declining] — the pair to the test above, and [_gate_of_rejection]'s
    third arm. Not to be confused with [Dropped_at_rs], which is the short
    side's Ch. 11 hard gate; this one lives inside the long breakout predicate.
*)
let test_breakout_gate_names_rs_declining _ =
  assert_that
    (_phases_of
       (_gate_trace ~candidates:[ _declining_rs (_gate_stock "GATE") ] ()))
    (elements_are
       [
         equal_to
           ( "GATE",
             (Screener.Dropped_at_breakout Rs_declining
               : Screener.cascade_phase) );
       ])

(** [Failed_breakout] is only reachable with
    [failed_breakout_tolerance_pct > 0.0] — the arming condition its own
    docstring names. The gate's {i admission} effect is pinned elsewhere in this
    file; this is the pin on which dial the trace {i attributes} the drop to. *)
let test_breakout_gate_names_failed_breakout _ =
  assert_that
    (_phases_of
       (_gate_trace
          ~config:{ cfg with failed_breakout_tolerance_pct = 0.05 }
          ~candidates:[ _collapsed_breakout (_gate_stock "GATE") ]
          ()))
    (elements_are
       [
         equal_to
           ( "GATE",
             (Screener.Dropped_at_breakout Failed_breakout
               : Screener.cascade_phase) );
       ])

(** The order pin. [Price_floor] and [Volume_band] are both armed and both would
    reject the control; the trace must name the {b earlier} gate. Reordering the
    two in [_long_breakout_gate] changes no admission decision, so only an
    assertion on a candidate failing both can catch it — which is what makes the
    per-constructor counts a partition rather than a multiset. *)
let test_breakout_gate_reports_first_failing_gate _ =
  assert_that
    (_phases_of
       (_gate_trace
          ~config:
            {
              cfg with
              min_price = 1_000_000.0;
              volume_ratio_exclude_range =
                Some { low = 0.0; high = 1_000_000.0 };
            }
          ~candidates:[ _gate_stock "GATE" ]
          ()))
    (elements_are
       [
         equal_to
           ( "GATE",
             (Screener.Dropped_at_breakout Price_floor : Screener.cascade_phase)
           );
       ])

(** The adjacent pair the order contract left unpinned: [Failed_breakout] and
    [Volume_band] are the two screener-config gates, evaluated in that order
    inside [_long_post_setup_gate]. Both armed, both would reject this fixture —
    the trace must name the earlier one. *)
let test_breakout_gate_failed_breakout_outranks_volume_band _ =
  assert_that
    (_phases_of
       (_gate_trace
          ~config:
            {
              cfg with
              failed_breakout_tolerance_pct = 0.05;
              volume_ratio_exclude_range =
                Some { low = 0.0; high = 1_000_000.0 };
            }
          ~candidates:[ _collapsed_breakout (_gate_stock "GATE") ]
          ()))
    (elements_are
       [
         equal_to
           ( "GATE",
             (Screener.Dropped_at_breakout Failed_breakout
               : Screener.cascade_phase) );
       ])

(** [Price_floor] outranks [Stage_setup].
    {!test_breakout_gate_names_price_floor} arms the floor over a {i valid}
    breakout, which clears the setup gate — so that assertion survives a swap of
    the two. This fixture fails both and does not. *)
let test_breakout_gate_price_floor_outranks_stage_setup _ =
  assert_that
    (_phases_of
       (_gate_trace
          ~config:{ cfg with min_price = 1_000_000.0 }
          ~candidates:
            [
              make_analysis "GATE"
                (Some (Stage2 { weeks_advancing = 6; late = false }))
                (declining_bars_with_spike ~n:35 100.0 50.0 ~spike_idx:31);
            ]
          ()))
    (elements_are
       [
         equal_to
           ( "GATE",
             (Screener.Dropped_at_breakout Price_floor : Screener.cascade_phase)
           );
       ])

(** The sub-reason must not disturb the phase counts: with a sub-gate armed, the
    named trace still reproduces [cascade_diagnostics] exactly. This is
    {!test_trace_survivor_counts_match_cascade_diagnostics}'s pin re-run inside
    the decomposed bucket. *)
let test_breakout_gate_preserves_diagnostics_agreement _ =
  let config = { cfg with min_price = 1_000_000.0 } in
  let macro_trend = Bullish in
  let result, candidates =
    _screen_capturing_candidates ~config ~macro_trend ~stocks:(_mixed_stocks ())
      ()
  in
  let trace = _long_trace ~config ~macro_trend ~candidates ~result () in
  let d = result.cascade_diagnostics in
  assert_that
    ( List.count trace ~f:_reached_breakout,
      List.count trace ~f:_reached_sector,
      List.count trace ~f:_reached_grade )
    (equal_to
       (d.long_breakout_admitted, d.long_sector_admitted, d.long_grade_admitted))

let suite =
  "screener_tests"
  >::: [
         "test_w_early_stage2_none_preserves_half"
         >:: test_w_early_stage2_none_preserves_half;
         "test_w_early_stage2_sexp_present_and_roundtrips"
         >:: test_w_early_stage2_sexp_present_and_roundtrips;
         "test_w_early_stage2_no_effect_on_breakout"
         >:: test_w_early_stage2_no_effect_on_breakout;
         "test_min_price_zero_admits_low_priced"
         >:: test_min_price_zero_admits_low_priced;
         "test_min_price_floor_rejects_below"
         >:: test_min_price_floor_rejects_below;
         "test_min_price_floor_rejects_short"
         >:: test_min_price_floor_rejects_short;
         "test_min_price_zero_admits_short" >:: test_min_price_zero_admits_short;
         "test_passes_price_floor_missing_price_rejected"
         >:: test_passes_price_floor_missing_price_rejected;
         "test_passes_price_floor_missing_price_noop"
         >:: test_passes_price_floor_missing_price_noop;
         "test_bearish_macro_no_buys" >:: test_bearish_macro_no_buys;
         "test_bullish_macro_no_shorts" >:: test_bullish_macro_no_shorts;
         "test_weak_sector_excluded_from_buys"
         >:: test_weak_sector_excluded_from_buys;
         "test_strong_sector_excluded_from_shorts"
         >:: test_strong_sector_excluded_from_shorts;
         "test_held_tickers_excluded" >:: test_held_tickers_excluded;
         "test_macro_trend_propagated" >:: test_macro_trend_propagated;
         "test_macro_trend_neutral" >:: test_macro_trend_neutral;
         "test_candidate_has_suggested_entry"
         >:: test_candidate_has_suggested_entry;
         "test_pure_same_inputs" >:: test_pure_same_inputs;
         "test_scores_drive_sort_order" >:: test_scores_drive_sort_order;
         "test_max_buy_candidates_cap" >:: test_max_buy_candidates_cap;
         "rank_survivors: prefix is the capped screen"
         >:: test_rank_survivors_prefix_is_the_capped_screen;
         "rank_survivors: ignores the macro gate"
         >:: test_rank_survivors_ignores_the_macro_gate;
         "test_watchlist_captures_low_grade"
         >:: test_watchlist_captures_low_grade;
         "test_min_score_override_filters_below_threshold"
         >:: test_min_score_override_filters_below_threshold;
         "test_min_score_override_inclusive_at_boundary"
         >:: test_min_score_override_inclusive_at_boundary;
         "test_min_score_override_strict_above_score"
         >:: test_min_score_override_strict_above_score;
         "test_min_score_override_default_preserves_min_grade"
         >:: test_min_score_override_default_preserves_min_grade;
         "test_min_score_override_supersedes_min_grade"
         >:: test_min_score_override_supersedes_min_grade;
         "test_max_score_override_excludes_at_or_above_threshold"
         >:: test_max_score_override_excludes_at_or_above_threshold;
         "test_max_score_override_exclusive_at_boundary"
         >:: test_max_score_override_exclusive_at_boundary;
         "test_max_score_override_default_admits_all"
         >:: test_max_score_override_default_admits_all;
         "test_max_score_override_above_high_admits_all"
         >:: test_max_score_override_above_high_admits_all;
         "test_volume_ratio_exclude_range_default_admits_all"
         >:: test_volume_ratio_exclude_range_default_admits_all;
         "test_volume_ratio_exclude_range_drops_in_band"
         >:: test_volume_ratio_exclude_range_drops_in_band;
         "test_volume_ratio_exclude_range_upper_bound_exclusive"
         >:: test_volume_ratio_exclude_range_upper_bound_exclusive;
         "test_volume_ratio_exclude_range_composes_with_score"
         >:: test_volume_ratio_exclude_range_composes_with_score;
         "test_volume_ratio_exclude_range_counts_as_breakout_drop"
         >:: test_volume_ratio_exclude_range_counts_as_breakout_drop;
         "test_min_and_max_score_override_compose"
         >:: test_min_and_max_score_override_compose;
         "test_neutral_macro_produces_shorts"
         >:: test_neutral_macro_produces_shorts;
         "test_neutral_blocks_shorts_default_admits"
         >:: test_neutral_blocks_shorts_default_admits;
         "test_neutral_blocks_shorts_neutral_zero"
         >:: test_neutral_blocks_shorts_neutral_zero;
         "test_neutral_blocks_shorts_bearish_unaffected"
         >:: test_neutral_blocks_shorts_bearish_unaffected;
         "test_slow_grind_gate_off_ignores_flag"
         >:: test_slow_grind_gate_off_ignores_flag;
         "test_slow_grind_gate_on_blocks_fast_v"
         >:: test_slow_grind_gate_on_blocks_fast_v;
         "test_slow_grind_gate_on_admits_slow_grind"
         >:: test_slow_grind_gate_on_admits_slow_grind;
         "test_short_candidate_stop_above_entry"
         >:: test_short_candidate_stop_above_entry;
         "test_candidate_grade_matches_score"
         >:: test_candidate_grade_matches_score;
         "test_buy_candidates_are_long" >:: test_buy_candidates_are_long;
         "test_short_candidates_are_short" >:: test_short_candidates_are_short;
         "test_positive_rs_blocks_short" >:: test_positive_rs_blocks_short;
         "test_short_side_volume_confirmation_strong"
         >:: test_short_side_volume_confirmation_strong;
         "test_short_side_volume_adequate_label"
         >:: test_short_side_volume_adequate_label;
         "test_negative_rs_scoring_order" >:: test_negative_rs_scoring_order;
         "test_support_below_scoring_order" >:: test_support_below_scoring_order;
         "test_short_ranking_spreads_with_rs_absent"
         >:: test_short_ranking_spreads_with_rs_absent;
         "test_short_score_composition_is_additive"
         >:: test_short_score_composition_is_additive;
         "test_diagnostics_empty_universe" >:: test_diagnostics_empty_universe;
         "test_diagnostics_total_stocks_and_held"
         >:: test_diagnostics_total_stocks_and_held;
         "test_diagnostics_bearish_macro_blocks_longs"
         >:: test_diagnostics_bearish_macro_blocks_longs;
         "test_diagnostics_bullish_macro_blocks_shorts"
         >:: test_diagnostics_bullish_macro_blocks_shorts;
         "test_diagnostics_long_top_n_matches_buy_candidates"
         >:: test_diagnostics_long_top_n_matches_buy_candidates;
         "test_cooldown_disabled_no_exclusion"
         >:: test_cooldown_disabled_no_exclusion;
         "test_cooldown_recent_stop_excludes"
         >:: test_cooldown_recent_stop_excludes;
         "test_cooldown_elapsed_stop_eligible"
         >:: test_cooldown_elapsed_stop_eligible;
         "test_cooldown_per_symbol_scope" >:: test_cooldown_per_symbol_scope;
         "test_pi_filter_default_admits_all"
         >:: test_pi_filter_default_admits_all;
         "test_pi_filter_admits_both" >:: test_pi_filter_admits_both;
         "test_pi_filter_excludes_delisted" >:: test_pi_filter_excludes_delisted;
         "test_pi_filter_consults_as_of" >:: test_pi_filter_consults_as_of;
         "test_pi_filter_composes_with_cooldown"
         >:: test_pi_filter_composes_with_cooldown;
         "test_ranking_alphabetical_is_ticker_order"
         >:: test_ranking_alphabetical_is_ticker_order;
         "test_ranking_quality_orders_by_rs"
         >:: test_ranking_quality_orders_by_rs;
         "test_ranking_quality_breaks_rs_ties_by_earliness"
         >:: test_ranking_quality_breaks_rs_ties_by_earliness;
         "test_ranking_quality_respects_score_primary"
         >:: test_ranking_quality_respects_score_primary;
         "test_ranking_earliness_leads_with_earliness"
         >:: test_ranking_earliness_leads_with_earliness;
         "test_ranking_earliness_inverts_quality_on_rs_extended_fixture"
         >:: test_ranking_earliness_inverts_quality_on_rs_extended_fixture;
         "test_ranking_earliness_breaks_earliness_ties_by_rs"
         >:: test_ranking_earliness_breaks_earliness_ties_by_rs;
         "test_ranking_earliness_respects_score_primary"
         >:: test_ranking_earliness_respects_score_primary;
         "test_ranking_earliness_round_trips"
         >:: test_ranking_earliness_round_trips;
         "test_ranking_reverse_alphabetical"
         >:: test_ranking_reverse_alphabetical;
         "test_ranking_symbol_length" >:: test_ranking_symbol_length;
         "test_ranking_hash_order_is_deterministic_permutation"
         >:: test_ranking_hash_order_is_deterministic_permutation;
         "test_ranking_control_modes_round_trip"
         >:: test_ranking_control_modes_round_trip;
         "test_ranking_field_serializes_and_round_trips"
         >:: test_ranking_field_serializes_and_round_trips;
         "test_ranking_omitted_field_defaults_seeded"
         >:: test_ranking_omitted_field_defaults_seeded;
         "test_seeded_same_seed_same_order" >:: test_seeded_same_seed_same_order;
         "test_seeded_seed_and_date_redraw_order"
         >:: test_seeded_seed_and_date_redraw_order;
         "test_seeded_keeps_score_order_without_ties"
         >:: test_seeded_keeps_score_order_without_ties;
         "test_seeded_alphabetical_ignores_seed"
         >:: test_seeded_alphabetical_ignores_seed;
         "test_seeded_cascade_reads_config_seed"
         >:: test_seeded_cascade_reads_config_seed;
         "test_seeded_screen_draws_undated" >:: test_seeded_screen_draws_undated;
         "test_seeded_fields_round_trip" >:: test_seeded_fields_round_trip;
         "test_price_band_counts_edges_at_or_below"
         >:: test_price_band_counts_edges_at_or_below;
         "test_price_band_ties_ordered_by_band"
         >:: test_price_band_ties_ordered_by_band;
         "test_price_band_keeps_seeded_order_within_band"
         >:: test_price_band_keeps_seeded_order_within_band;
         "test_price_band_one_band_is_seeded"
         >:: test_price_band_one_band_is_seeded;
         "test_price_band_keeps_score_order"
         >:: test_price_band_keeps_score_order;
         "test_price_band_fields_parse_and_default"
         >:: test_price_band_fields_parse_and_default;
         "test_price_band_cascade_reads_config_edges"
         >:: test_price_band_cascade_reads_config_edges;
         "test_score_tier_counts_edges_at_or_below"
         >:: test_score_tier_counts_edges_at_or_below;
         "test_score_tier_empty_edges_identical_order"
         >:: test_score_tier_empty_edges_identical_order;
         "test_score_tier_boundaries_order_tiers"
         >:: test_score_tier_boundaries_order_tiers;
         "test_score_tier_ties_inside_tier_go_to_seeded"
         >:: test_score_tier_ties_inside_tier_go_to_seeded;
         "test_score_tier_edges_validation" >:: test_score_tier_edges_validation;
         "test_score_tier_field_parses_and_defaults"
         >:: test_score_tier_field_parses_and_defaults;
         "test_score_tier_cascade_reads_config"
         >:: test_score_tier_cascade_reads_config;
         "test_score_long_window_controls_early_stage2_signal"
         >:: test_score_long_window_controls_early_stage2_signal;
         "test_long_score_components_decompose_the_score"
         >:: test_long_score_components_decompose_the_score;
         "test_insufficient_history_scores_zero_long"
         >:: test_insufficient_history_scores_zero_long;
         "test_w_overhead_supply_scoring_branch"
         >:: test_w_overhead_supply_scoring_branch;
         "test_w_overhead_supply_replaces_not_adds"
         >:: test_w_overhead_supply_replaces_not_adds;
         "test_w_overhead_supply_sexp_present_and_roundtrips"
         >:: test_w_overhead_supply_sexp_present_and_roundtrips;
         "test_insufficient_history_scores_zero_short"
         >:: test_insufficient_history_scores_zero_short;
         "test_early_stage2_max_weeks_serializes_and_round_trips"
         >:: test_early_stage2_max_weeks_serializes_and_round_trips;
         "test_early_stage2_max_weeks_omitted_defaults_4"
         >:: test_early_stage2_max_weeks_omitted_defaults_4;
         "test_failed_breakout_armed_drops_candidate"
         >:: test_failed_breakout_armed_drops_candidate;
         "test_failed_breakout_armed_keeps_holding_candidate"
         >:: test_failed_breakout_armed_keeps_holding_candidate;
         "test_failed_breakout_none_close_not_invalidated"
         >:: test_failed_breakout_none_close_not_invalidated;
         "test_failed_breakout_none_breakout_price_not_invalidated"
         >:: test_failed_breakout_none_breakout_price_not_invalidated;
         "test_failed_breakout_default_is_inert"
         >:: test_failed_breakout_default_is_inert;
         "test_failed_breakout_default_config_is_zero"
         >:: test_failed_breakout_default_config_is_zero;
         "test_failed_breakout_reason_disabled_at_or_below_zero"
         >:: test_failed_breakout_reason_disabled_at_or_below_zero;
         "test_failed_breakout_reason_disabled_at_negative_tolerance"
         >:: test_failed_breakout_reason_disabled_at_negative_tolerance;
         "test_failed_breakout_dropped_is_zero_when_macro_closes_longs"
         >:: test_failed_breakout_dropped_is_zero_when_macro_closes_longs;
         "test_failed_breakout_negative_tolerance_is_inert"
         >:: test_failed_breakout_negative_tolerance_is_inert;
         "test_failed_breakout_reason_mentions_prices"
         >:: test_failed_breakout_reason_mentions_prices;
         "test_failed_breakout_boolean_agrees_with_reason"
         >:: test_failed_breakout_boolean_agrees_with_reason;
         "test_failed_breakout_later_split_raw_close_passes"
         >:: test_failed_breakout_later_split_raw_close_passes;
         "test_failed_breakout_tolerance_sexp_round_trips"
         >:: test_failed_breakout_tolerance_sexp_round_trips;
         "entry anchor: graded top when knob off"
         >:: test_entry_anchor_graded_top_when_off;
         "entry anchor: local top when armed, admission/grading unchanged"
         >:: test_entry_anchor_local_top_when_armed;
         "stale-entry cap: lowers entry, stop and risk above the range"
         >:: test_stale_cap_lowers_entry_stop_and_risk;
         "stale-entry cap: entry unchanged at or below the range"
         >:: test_stale_cap_leaves_entry_at_or_below_range;
         "continuation anchor: entry at consolidation_high when hit"
         >:: test_continuation_anchor_at_consolidation_high;
         "continuation anchor: flag off keeps graded top, no mature admit"
         >:: test_continuation_anchor_flag_off_same_tape;
         "continuation anchor: ignored on detector miss"
         >:: test_continuation_anchor_ignored_on_detector_miss;
         "continuation anchor: outranks local_range_top"
         >:: test_continuation_anchor_outranks_local_range_top;
         "continuation anchor: never applied to shorts"
         >:: test_continuation_anchor_not_applied_to_shorts;
         "w_continuation default is a no-op (#3069)"
         >:: test_w_continuation_default_is_a_no_op;
         "w_continuation armed outranks plain mature (#3069)"
         >:: test_w_continuation_armed_outranks_plain_mature;
         "w_continuation not added to a fresh breakout (#3069)"
         >:: test_w_continuation_not_added_to_fresh_breakout;
         "w_continuation ignores a detector miss (#3069)"
         >:: test_w_continuation_ignores_detector_miss;
         "entry_anchor_kind Breakout (#3074)"
         >:: test_entry_anchor_kind_breakout;
         "entry_anchor_kind Local_range_top (#3074)"
         >:: test_entry_anchor_kind_local_range_top;
         "entry_anchor_kind Continuation (#3074)"
         >:: test_entry_anchor_kind_continuation;
         "entry_anchor_kind Ma_fallback (#3074)"
         >:: test_entry_anchor_kind_ma_fallback;
         "entry_anchor_kind short never Continuation (#3074)"
         >:: test_entry_anchor_kind_short_never_continuation;
         "#3131: short ticket anchors at the breakdown"
         >:: test_short_ticket_anchors_at_breakdown;
         "#3131: short MA fallback sits below the MA"
         >:: test_short_ticket_ma_fallback_below_ma;
         "RS gate: negative territory admitted at the 0.0 default"
         >:: test_rs_gate_default_admits_negative_territory;
         "RS gate: negative territory rejected when armed at 1.0"
         >:: test_rs_gate_armed_rejects_negative_territory;
         "RS gate: positive territory admitted when armed at 1.0"
         >:: test_rs_gate_armed_admits_positive_territory;
         "RS gate: exactly on the zero line is admitted (strict <)"
         >:: test_rs_gate_zero_line_is_admitted;
         "RS gate: absent RS does not block"
         >:: test_rs_gate_absent_rs_does_not_block;
         "RS gate: the diagnostics grade count tracks the live rejection"
         >:: test_rs_gate_diagnostics_track_live_rejection;
         "RS gate: a declining RS below the line is still blocked"
         >:: test_rs_gate_declining_below_the_line_is_blocked;
         "RS gate: improving but still negative is still blocked"
         >:: test_rs_gate_improving_but_still_negative_is_blocked;
         "RS gate: min_rs_normalized sexp round-trips"
         >:: test_rs_gate_sexp_round_trips;
         "Positive_declining: blocked from long admission"
         >:: test_positive_declining_blocks_long_admission;
         "Positive_declining: contributes no long RS score"
         >:: test_positive_declining_scores_no_rs_points;
         "Positive_declining: does not block shorts"
         >:: test_positive_declining_does_not_block_shorts;
         "w_positive_rs_flat: None preserves today's RS points"
         >:: test_w_positive_rs_flat_none_preserves_points;
         "w_positive_rs_flat: Some 20 equalises rising and flat"
         >:: test_w_positive_rs_flat_some_equalises_rising_and_flat;
         "w_positive_rs_flat: short side unchanged"
         >:: test_w_positive_rs_flat_leaves_short_side;
         "w_positive_rs_flat: sexp present and round-trips"
         >:: test_w_positive_rs_flat_sexp_present_and_roundtrips;
         "G2 trace: survivor counts match cascade_diagnostics"
         >:: test_trace_survivor_counts_match_cascade_diagnostics;
         "G2 trace: fixture exercises both a survivor and a drop"
         >:: test_trace_fixture_exercises_both_outcomes;
         "G2 trace: macro-blocked side matches the zeroed counts"
         >:: test_trace_macro_blocked_side_matches_zeroed_counts;
         "G2 trace: on_candidates absent is a no-op"
         >:: test_on_candidates_absent_is_a_no_op;
         "G2 trace: neutral tape matches cascade_diagnostics"
         >:: test_trace_neutral_tape_matches_cascade_diagnostics;
         "G2 trace: neutral tape gate survivors become top-n drops"
         >:: test_trace_neutral_tape_gate_survivors_become_top_n_drops;
         "G2 trace: short survivor counts match cascade_diagnostics"
         >:: test_short_trace_survivor_counts_match_cascade_diagnostics;
         "G2 trace: short trace names every phase it reaches"
         >:: test_short_trace_names_every_phase_it_reaches;
         "G3 breakout gate: control fixture is admitted"
         >:: test_breakout_gate_control_is_admitted;
         "G3 breakout gate: names Price_floor"
         >:: test_breakout_gate_names_price_floor;
         "G3 breakout gate: names Stage_setup"
         >:: test_breakout_gate_names_stage_setup;
         "G3 breakout gate: names Volume_band"
         >:: test_breakout_gate_names_volume_band;
         "G3 breakout gate: names Breakout_volume"
         >:: test_breakout_gate_names_breakout_volume;
         "G3 breakout gate: names Rs_declining"
         >:: test_breakout_gate_names_rs_declining;
         "G3 breakout gate: names Failed_breakout"
         >:: test_breakout_gate_names_failed_breakout;
         "G3 breakout gate: reports the first failing gate"
         >:: test_breakout_gate_reports_first_failing_gate;
         "G3 breakout gate: Failed_breakout outranks Volume_band"
         >:: test_breakout_gate_failed_breakout_outranks_volume_band;
         "G3 breakout gate: Price_floor outranks Stage_setup"
         >:: test_breakout_gate_price_floor_outranks_stage_setup;
         "G3 breakout gate: still agrees with cascade_diagnostics"
         >:: test_breakout_gate_preserves_diagnostics_agreement;
       ]

let () = run_test_tt_main suite
