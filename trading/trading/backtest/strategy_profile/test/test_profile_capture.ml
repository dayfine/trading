(** Unit tests for [Profile_capture] (aspect G) and its card section, on
    synthetic episodes and trades. Symbols are placeholders, not tickers. *)

open OUnit2
open Core
open Matchers
module T = Strategy_profile.Profile_types
module Cap = Strategy_profile.Profile_capture
module Cmp = Strategy_profile.Profile_capture_compare
module Card = Strategy_profile.Profile_card
module Card_g = Strategy_profile.Profile_card_capture
module C = Strategy_profile.Profile_compute

let _d = Date.of_string
let _cfg = Cap.default_config

let _ep symbol breakout peak run_pct : Cap.episode =
  { symbol; breakout = _d breakout; peak = _d peak; run_pct }

let _trade ?(pnl_dollars = 1.0) symbol entry exit pnl_percent : T.trade =
  {
    symbol;
    entry_date = _d entry;
    exit_date = _d exit;
    days_held = Date.diff (_d exit) (_d entry);
    entry_price = 10.0;
    quantity = 1.0;
    pnl_dollars;
    pnl_percent;
    entry_stop = None;
  }

let _cell ?(arm = "base") ?(seed = "k0") trades : T.cell =
  {
    arm;
    seed;
    equity = [];
    trades;
    macro = [];
    pain = Strategy_profile.Profile_loader.parse_summary_sexp (Sexp.List []);
  }

let _symbols eps = List.map eps ~f:(fun (e : Cap.episode) -> e.symbol)

(* ---- Episodes ---- *)

(* Columns reordered and padded; ZZZ is below the threshold. AAA 02-07 starts
   inside the kept 01-03 leg (peak 03-13) and is dropped; AAA 04-03 is inside
   the dropped leg's window only, so it is kept. *)
let _csv =
  [
    "week_date,symbol,close,fwd_run_pct,weeks_to_max";
    "2020-01-03,AAA,1,150,10";
    "2020-02-07,AAA,1,120,12";
    "2020-04-03,AAA,1,300,4";
    "2020-01-03,ZZZ,1,50,4";
    "";
  ]

let test_parse_and_dedupe _ =
  assert_that
    (Cap.parse_episodes_csv ~min_run_pct:_cfg.min_run_pct _csv)
    (elements_are
       [
         equal_to (_ep "AAA" "2020-01-03" "2020-03-13" 150.0);
         equal_to (_ep "AAA" "2020-04-03" "2020-05-01" 300.0);
       ])

let test_threshold_is_a_parameter _ =
  assert_that
    (_symbols (Cap.parse_episodes_csv ~min_run_pct:40.0 _csv))
    (elements_are [ equal_to "AAA"; equal_to "AAA"; equal_to "ZZZ" ])

let test_missing_column_raises _ =
  assert_raises (Failure "monsters CSV: missing column weeks_to_max") (fun () ->
      Cap.parse_episodes_csv ~min_run_pct:100.0
        [ "symbol,week_date,fwd_run_pct"; "AAA,2020-01-03,150" ])

let test_unparsable_value_raises _ =
  assert_that
    (Result.try_with (fun () ->
         Cap.parse_episodes_csv ~min_run_pct:100.0
           [
             "symbol,week_date,fwd_run_pct,weeks_to_max"; "AAA,2020-01-03,abc,4";
           ]))
    (field Result.is_error (equal_to true))

(* ---- Matching ---- *)

let _e1 = _ep "AAA" "2020-01-03" "2020-03-13" 150.0
let _e2 = _ep "AAA" "2020-04-03" "2020-05-01" 300.0

let test_matching_edges _ =
  let m t = Cap.matches _e1 t in
  assert_that
    [
      m (_trade "AAA" "2019-12-01" "2020-01-03" 0.0);
      m (_trade "AAA" "2020-03-13" "2020-04-01" 0.0);
      m (_trade "AAA" "2019-12-01" "2020-01-02" 0.0);
      m (_trade "AAA" "2020-03-14" "2020-04-01" 0.0);
      m (_trade "BBB" "2020-01-10" "2020-02-01" 0.0);
    ]
    (elements_are
       [
         equal_to true;
         equal_to true;
         equal_to false;
         equal_to false;
         equal_to false;
       ])

(* One trade spanning both legs of AAA catches both; its pnl counts once. *)
let test_trade_spanning_two_episodes _ =
  let c =
    Cap.cell_capture _cfg [ _e1; _e2 ]
      (_cell
         [
           _trade ~pnl_dollars:30.0 "AAA" "2020-02-01" "2020-04-10" 50.0;
           _trade ~pnl_dollars:10.0 "BBB" "2020-02-01" "2020-04-10" 10.0;
         ])
  in
  assert_that c
    (all_of
       [
         field (fun (c : Cap.cell_capture) -> c.n_caught) (equal_to 2);
         field
           (fun (c : Cap.cell_capture) -> c.metrics.catch_rate_pct)
           (is_some_and (float_equal 100.0));
         field
           (fun (c : Cap.cell_capture) -> c.metrics.pnl_from_list_pct)
           (is_some_and (float_equal 75.0));
       ])

(* Same symbol, two legs, one trade each: only the first leg's trade is a
   doubler on the list; the off-list doubler is BBB. *)
let test_same_symbol_two_episodes _ =
  let c =
    Cap.cell_capture _cfg [ _e1; _e2 ]
      (_cell
         [
           _trade "AAA" "2020-01-10" "2020-01-30" 120.0;
           _trade "AAA" "2020-04-10" "2020-04-20" 20.0;
           _trade "BBB" "2020-01-10" "2020-03-01" 150.0;
         ])
  in
  assert_that c
    (all_of
       [
         field
           (fun (c : Cap.cell_capture) -> c.caught)
           (elements_are [ equal_to _e1; equal_to _e2 ]);
         field
           (fun (c : Cap.cell_capture) -> c.metrics.n_off_list_winners)
           (equal_to 1);
         (* Neither trade covers half its window. *)
         field
           (fun (c : Cap.cell_capture) -> c.metrics.held_through_pct)
           (is_some_and (float_equal 0.0));
       ])

(* A +300 % leg (ln 4) held as two +100 % trades (ln 2 each) keeps it all, and
   the two trades together cover the whole window. *)
let test_g3_sums_split_trades _ =
  let c =
    Cap.cell_capture _cfg [ _e2 ]
      (_cell
         [
           _trade "AAA" "2020-04-03" "2020-04-17" 100.0;
           _trade "AAA" "2020-04-17" "2020-05-01" 100.0;
         ])
  in
  assert_that c.metrics
    (all_of
       [
         field
           (fun (m : Cap.metrics) -> m.kept_share)
           (is_some_and (float_equal 1.0));
         field
           (fun (m : Cap.metrics) -> m.held_through_pct)
           (is_some_and (float_equal 100.0));
       ])

let test_no_episodes_rates_undefined _ =
  assert_that
    (Cap.cell_capture _cfg []
       (_cell [ _trade "AAA" "2020-01-10" "2020-03-01" 120.0 ]))
      .metrics
    (all_of
       [
         field (fun (m : Cap.metrics) -> m.catch_rate_pct) is_none;
         field (fun (m : Cap.metrics) -> m.held_through_pct) is_none;
         field (fun (m : Cap.metrics) -> m.kept_share) is_none;
         field (fun (m : Cap.metrics) -> m.n_off_list_winners) (equal_to 1);
       ])

(* G4 is undefined when realized pnl nets to <= 0: -10 on the list, +5 off. *)
let test_non_positive_pnl_g4_undefined _ =
  assert_that
    (Cap.cell_capture _cfg [ _e1 ]
       (_cell
          [
            _trade ~pnl_dollars:(-10.0) "AAA" "2020-01-10" "2020-02-01" (-10.0);
            _trade ~pnl_dollars:5.0 "BBB" "2020-01-10" "2020-02-01" 5.0;
          ]))
      .metrics
    (field (fun (m : Cap.metrics) -> m.pnl_from_list_pct) is_none)

(* ---- Jaccard and the reading rule ---- *)

let test_jaccard _ =
  assert_that
    [
      Cmp.jaccard [] [];
      Cmp.jaccard [ _e1 ] [];
      Cmp.jaccard [ _e1; _e2 ] [ _e1 ];
    ]
    (elements_are
       [ is_none; is_some_and (float_equal 0.0); is_some_and (float_equal 0.5) ])

(* Four one-week episodes on symbols A-D; a cell catches the listed ones. *)
let _abcd =
  List.map [ "A"; "B"; "C"; "D" ] ~f:(fun s ->
      _ep s "2020-01-03" "2020-01-10" 200.0)

let _catching ~arm ~seed syms =
  _cell ~arm ~seed
    (List.map syms ~f:(fun s -> _trade s "2020-01-03" "2020-01-10" 200.0))

let _seeds = [ "k0"; "k1"; "k2" ]

(* One cell per seed of [arm], catching the listed symbols. *)
let _arm_cells arm sets =
  List.map2_exn
    (List.take _seeds (List.length sets))
    sets
    ~f:(fun seed syms -> _catching ~arm ~seed syms)

(* base catches AB / AC / BC (2 each, seed Jaccard 1/3). Paired d per arm:
   redraw 0 0 0 (Jaccard vs base 7/9), more 2 2 2 (SD 0), big 2 2 1 (t = 5),
   noisy 1 -1 1 (t = 0.5, Jaccard 11/18 vs its baseline 5/18), other 0 0 0 but
   Jaccard 0 vs base. *)
let _capture () =
  Cmp.capture _cfg ~reference:(Some "base") _abcd
    (List.concat
       [
         _arm_cells "base" [ [ "A"; "B" ]; [ "A"; "C" ]; [ "B"; "C" ] ];
         _arm_cells "redraw" [ [ "A"; "B" ]; [ "A"; "D" ]; [ "B"; "C" ] ];
         _arm_cells "more"
           (List.map _seeds ~f:(fun _ -> [ "A"; "B"; "C"; "D" ]));
         _arm_cells "big"
           [ [ "A"; "B"; "C"; "D" ]; [ "A"; "B"; "C"; "D" ]; [ "A"; "B"; "C" ] ];
         _arm_cells "noisy" [ [ "A"; "B"; "C" ]; [ "A" ]; [ "B"; "C"; "D" ] ];
         _arm_cells "other" [ [ "C"; "D" ]; [ "B"; "D" ]; [ "A"; "D" ] ];
       ])

let _arm name =
  List.find_exn (_capture ()).arms ~f:(fun (a : Cmp.arm_capture) ->
      String.equal a.arm name)

let _vs name = Option.value_exn (_arm name).vs_reference

let test_seed_baseline _ =
  assert_that (_arm "base")
    (all_of
       [
         field
           (fun (a : Cmp.arm_capture) -> a.seed_jaccard)
           (is_some_and (float_equal (1.0 /. 3.0)));
         field
           (fun (a : Cmp.arm_capture) -> a.mean_caught)
           (is_some_and (float_equal 2.0));
         field
           (fun (a : Cmp.arm_capture) -> a.sd_caught)
           (is_some_and (float_equal 0.0));
         field (fun (a : Cmp.arm_capture) -> a.vs_reference) is_none;
       ])

let test_readings _ =
  assert_that
    (List.map [ "redraw"; "more"; "big"; "noisy"; "other" ] ~f:(fun a ->
         (_vs a).reading))
    (elements_are
       [
         equal_to Cmp.Redraw;
         equal_to Cmp.Changes_capture;
         equal_to Cmp.Changes_capture;
         equal_to Cmp.Redraw;
         equal_to Cmp.Different_winners;
       ])

let test_paired_diff _ =
  assert_that
    (List.map [ "big"; "noisy" ] ~f:(fun a -> (_vs a).caught_diff))
    (elements_are
       [
         is_some_and
           (all_of
              [
                field
                  (fun (d : Cmp.paired_diff) -> d.mean_diff)
                  (float_equal (5.0 /. 3.0));
                field
                  (fun (d : Cmp.paired_diff) -> d.t_stat)
                  (is_some_and (float_equal 5.0));
              ]);
         is_some_and
           (field
              (fun (d : Cmp.paired_diff) -> d.t_stat)
              (is_some_and (float_equal 0.5)));
       ])

(* Two seeds: "more" would fire on d = 2 2, but the test needs 3 pairs. *)
let test_below_min_pairs_undetermined _ =
  let two = List.take _seeds 2 in
  let c =
    Cmp.capture _cfg ~reference:(Some "base") _abcd
      (List.concat
         [
           _arm_cells "base" [ [ "A"; "B" ]; [ "A"; "C" ] ];
           _arm_cells "more" (List.map two ~f:(fun _ -> [ "A"; "B"; "C"; "D" ]));
         ])
  in
  assert_that c.arms
    (elements_are
       [
         field (fun (a : Cmp.arm_capture) -> a.vs_reference) is_none;
         field
           (fun (a : Cmp.arm_capture) ->
             Option.map a.vs_reference ~f:(fun v -> v.reading))
           (is_some_and (equal_to Cmp.Undetermined));
       ])

(* One paired seed: no SD of d, so no paired diff. *)
let test_one_pair_has_no_caught_diff _ =
  let c =
    Cmp.capture _cfg ~reference:(Some "base") _abcd
      (List.concat
         [
           _arm_cells "base" [ [ "A"; "B" ]; [ "A"; "C" ]; [ "B"; "C" ] ];
           _arm_cells "solo" [ [ "A"; "B"; "C" ] ];
         ])
  in
  assert_that (List.last_exn c.arms).vs_reference
    (is_some_and
       (all_of
          [
            field (fun (v : Cmp.vs_reference) -> v.n_pairs) (equal_to 1);
            field (fun (v : Cmp.vs_reference) -> v.caught_diff) is_none;
          ]))

(* Nothing caught anywhere: d = 0 0 0 does not fire, but every seed Jaccard
   is undefined, so the baseline is too. *)
let test_undefined_baseline_undetermined _ =
  let none = [ []; []; [] ] in
  let c =
    Cmp.capture _cfg ~reference:(Some "base") _abcd
      (_arm_cells "base" none @ _arm_cells "empty" none)
  in
  assert_that (List.last_exn c.arms).vs_reference
    (is_some_and
       (field
          (fun (v : Cmp.vs_reference) -> v.reading)
          (equal_to Cmp.Undetermined)))

let test_vs_reference_counts _ =
  assert_that (_vs "other")
    (all_of
       [
         field (fun (v : Cmp.vs_reference) -> v.n_pairs) (equal_to 3);
         field
           (fun (v : Cmp.vs_reference) -> v.jaccard_vs_ref)
           (is_some_and (float_equal 0.0));
         field
           (fun (v : Cmp.vs_reference) -> v.mean_only_arm)
           (is_some_and (float_equal 2.0));
         field
           (fun (v : Cmp.vs_reference) -> _symbols v.arm_only_top)
           (elements_are [ equal_to "D" ]);
         field (fun (v : Cmp.vs_reference) -> v.ref_only_top) is_empty;
       ])

(* ---- Card ---- *)

let _profile () =
  C.profile C.default_config ~index:[] ~reference:None
    [
      {
        (_catching ~arm:"base" ~seed:"k0" [ "A" ]) with
        equity = [ (_d "2020-01-02", 100.0); (_d "2020-02-03", 150.0) ];
      };
    ]

let test_card_without_capture_unchanged _ =
  let p = _profile () in
  let plain = Card.render p in
  assert_that
    (Card_g.render ~capture:(_capture ()) p)
    (all_of
       [
         field (fun s -> String.is_prefix s ~prefix:plain) (equal_to true);
         contains_substring "## G. Big-winner capture";
         contains_substring "| episodes caught | 2 |";
         contains_substring "| G1 catch rate (%) | 50.00 |";
         contains_substring "| base | 3 | 2.0 | 0.0 | 50.00 | 0.33 | - |";
         contains_substring "| +1.7 | 5.00 |";
         contains_substring "Different_winners";
         contains_substring "D 2020-01-03 (+200%)";
       ]);
  assert_that plain (not_ (contains_substring "Big-winner"))

let test_render_without_capture_is_card _ =
  let p = _profile () in
  assert_that (Card_g.render p) (equal_to (Card.render p))

let test_strip_tickers _ =
  let c = Cmp.strip_tickers (_capture ()) in
  assert_that
    (Card_g.render ~capture:c (_profile ()))
    (all_of
       [
         contains_substring "## G. Big-winner capture";
         not_ (contains_substring "caught by");
         not_ (contains_substring "2020-01-03 (+");
       ]);
  assert_that c.cells
    (each (field (fun (x : Cap.cell_capture) -> x.caught) is_empty))

let suite =
  "profile_capture"
  >::: [
         "parse and dedupe" >:: test_parse_and_dedupe;
         "threshold is a parameter" >:: test_threshold_is_a_parameter;
         "missing column raises" >:: test_missing_column_raises;
         "unparsable value raises" >:: test_unparsable_value_raises;
         "matching edges" >:: test_matching_edges;
         "trade spanning two episodes" >:: test_trade_spanning_two_episodes;
         "same symbol two episodes" >:: test_same_symbol_two_episodes;
         "G3 sums split trades" >:: test_g3_sums_split_trades;
         "no episodes rates undefined" >:: test_no_episodes_rates_undefined;
         "non-positive pnl G4 undefined" >:: test_non_positive_pnl_g4_undefined;
         "jaccard" >:: test_jaccard;
         "seed baseline" >:: test_seed_baseline;
         "readings" >:: test_readings;
         "paired diff" >:: test_paired_diff;
         "below min pairs undetermined" >:: test_below_min_pairs_undetermined;
         "one pair has no caught diff" >:: test_one_pair_has_no_caught_diff;
         "undefined baseline undetermined"
         >:: test_undefined_baseline_undetermined;
         "vs reference counts" >:: test_vs_reference_counts;
         "card without capture unchanged"
         >:: test_card_without_capture_unchanged;
         "render without capture is card"
         >:: test_render_without_capture_is_card;
         "strip tickers" >:: test_strip_tickers;
       ]

let () = run_test_tt_main suite
