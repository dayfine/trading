open Core
open OUnit2
open Matchers
module Sc = Symbol_change_detector

let config = Sc.Config.default

(* ---- builders: synthetic prices, one row per calendar day --------------- *)

let day i = Date.add_days (Date.of_string "2020-01-01") i

(* The adjusted close is deliberately unrelated: only raw closes may count. *)
let bar i close volume =
  Types.Daily_price.make ~date:(day i) ~open_price:close ~high_price:close
    ~low_price:close ~close_price:close ~volume ~adjusted_close:7.0 ()

let cents x = Float.round (x *. 100.0) /. 100.0

(* [n] closes near 10 dollars that move 1.2 % to 2.2 % every day. Companies 0
   and 1 never move by the same amount: their returns differ by 0.005 or more
   before rounding. *)
let company ?(n = 120) seed =
  List.folding_map (List.range 0 n) ~init:10.0 ~f:(fun price i ->
      let size =
        0.012 +. (0.001 *. Float.of_int (((i * 7) + (seed * 5)) mod 11))
      in
      let next = price *. if i % 2 = 0 then 1.0 +. size else 1.0 -. size in
      (next, cents next))

let traded ?(from = 0) closes =
  List.mapi closes ~f:(fun i close -> bar (from + i) close 1_000)

let frozen ~from ~n close = List.init n ~f:(fun i -> bar (from + i) close 0)
let slice closes ~from ~n = List.sub closes ~pos:from ~len:n

let series symbol bars : Sc.series =
  { symbol; bars = Array.of_list (List.concat bars) }

(* Company 0 under its old ticker: trades on days 0-59, frozen on 60-74. *)
let old_bars = traded (slice (company 0) ~from:0 ~n:60)
let old_last = List.last_exn (slice (company 0) ~from:0 ~n:60)
let frozen_bars = frozen ~from:60 ~n:15 old_last
let old_ticker = series "OLD" [ old_bars; frozen_bars ]
let new_ticker = series "NEW" [ traded (company 0) ]

let change_of ?(symbol = "OLD") ?(from = 0) ~first ~last rows : Sc.change =
  {
    symbol;
    history_from = day from;
    change_date = day first;
    last_placeholder_date = day last;
    placeholder_rows = rows;
  }

let old_change = change_of ~first:60 ~last:74 15

let judge ?(old = old_ticker) ?(change = old_change) candidate =
  Sc.judge config ~old ~change ~candidate

let has_class expected =
  field (fun (f : Sc.finding) -> f.classification) (equal_to expected)

let agreement moving_days match_fraction =
  equal_to ({ moving_days; match_fraction } : Sc.agreement)

let before m = field (fun (f : Sc.finding) -> f.before) m
let later m = field (fun (f : Sc.finding) -> f.later) m
let cover m = field (fun (f : Sc.finding) -> f.cover) m
let successor_traded m = field (fun (f : Sc.finding) -> f.successor_traded) m

(* ---- placeholder runs --------------------------------------------------- *)

let test_run_dates _ =
  assert_that
    (Sc.find_changes config old_ticker)
    (elements_are [ equal_to old_change ])

let test_nine_rows_is_not_a_change _ =
  let with_rows n = series "OLD" [ old_bars; frozen ~from:60 ~n old_last ] in
  assert_that
    (List.map [ 9; 10 ] ~f:(fun n ->
         List.length (Sc.find_changes config (with_rows n))))
    (elements_are [ equal_to 0; equal_to 1 ])

let test_quiet_rows_before_trading_are_not_placeholders _ =
  let before_trading = frozen ~from:(-12) ~n:12 5.0 in
  assert_that
    (Sc.find_changes config (series "OLD" [ before_trading; old_bars ]))
    is_empty

let test_all_zero_rows_are_ignored _ =
  let zero_end = series "OLD" [ old_bars; frozen_bars; [ bar 75 0.0 0 ] ] in
  let only_zeros = series "OLD" [ old_bars; frozen ~from:60 ~n:15 0.0 ] in
  let zero_inside =
    series "OLD"
      [
        old_bars;
        frozen ~from:60 ~n:6 old_last;
        [ bar 66 0.0 0; bar 67 0.0 1_000 ];
        frozen ~from:68 ~n:6 old_last;
      ]
  in
  assert_that
    (List.map [ zero_end; only_zeros; zero_inside ] ~f:(Sc.find_changes config))
    (elements_are
       [
         elements_are [ equal_to old_change ];
         is_empty;
         elements_are [ equal_to (change_of ~first:60 ~last:73 12) ];
       ]);
  (* The successor trades on 6 of the 12 placeholder dates. *)
  assert_that
    (judge ~old:zero_inside
       ~change:(change_of ~first:60 ~last:73 12)
       (series "NEW" [ traded (slice (company 0) ~from:0 ~n:66) ]))
    (successor_traded (float_equal 0.5))

(* The ticker goes to company 1 on day 75, which freezes in turn on day 115. *)
let twice_frozen =
  let second = slice (company 1) ~from:75 ~n:40 in
  series "OLD"
    [
      old_bars;
      frozen_bars;
      traded ~from:75 second;
      frozen ~from:115 ~n:12 (List.last_exn second);
    ]

let test_two_runs_in_one_series _ =
  assert_that
    (Sc.find_changes config twice_frozen)
    (elements_are
       [
         equal_to old_change;
         equal_to (change_of ~from:75 ~first:115 ~last:126 12);
       ])

(* The first company's days do not count, so a file that holds only the second
   company covers the second change in full. *)
let test_second_change_is_judged_on_its_own_days _ =
  let second_company =
    traded ~from:75 (slice (company ~n:130 1) ~from:75 ~n:55)
  in
  assert_that
    (judge ~old:twice_frozen
       ~change:(change_of ~from:75 ~first:115 ~last:126 12)
       (series "NEW2" [ second_company ]))
    (all_of
       [
         has_class Sc.Substitute;
         before (agreement 39 1.0);
         cover (float_equal 1.0);
       ])

(* ---- one candidate ------------------------------------------------------ *)

let test_plain_change _ =
  assert_that (judge new_ticker)
    (equal_to
       ({
          change = old_change;
          successor = "NEW";
          classification = Substitute;
          successor_traded = 1.0;
          before = { moving_days = 59; match_fraction = 1.0 };
          later = { moving_days = 0; match_fraction = 0.0 };
          cover = 1.0;
          successor_last_traded = Some (day 119);
        }
         : Sc.finding))

let test_reused_ticker _ =
  let reused = traded ~from:75 (slice (company 1) ~from:75 ~n:45) in
  let old = series "OLD" [ old_bars; frozen_bars; reused ] in
  assert_that (judge ~old new_ticker)
    (all_of [ has_class Sc.Substitute; later (agreement 44 0.0) ])

let test_two_lines_of_one_company _ =
  let resumed = traded ~from:75 (slice (company 0) ~from:75 ~n:45) in
  let old = series "OLD" [ old_bars; frozen_bars; resumed ] in
  assert_that (judge ~old new_ticker)
    (all_of [ has_class Sc.Same_company_two_lines; later (agreement 44 1.0) ])

let test_wrong_partner _ =
  assert_that
    (judge (series "OTHER" [ traded (company 1) ]))
    (all_of [ has_class Sc.No_match; before (agreement 59 0.0) ])

(* Eleven shared days give ten returns, the fewest that allow a judgement. *)
let test_short_history _ =
  let judged_from from =
    let bars = traded ~from (slice (company 0) ~from ~n:(120 - from)) in
    judge (series "NEW" [ bars ])
  in
  assert_that
    (List.map [ 50; 49 ] ~f:judged_from)
    (elements_are
       [
         all_of [ has_class Sc.Short_history; before (agreement 9 1.0) ];
         all_of [ has_class Sc.Partial_cover; before (agreement 10 1.0) ];
       ])

(* 59 of 60 days is a cover of 0.983 and passes; 58 of 60 does not. *)
let test_partial_cover _ =
  let missing n =
    judge
      (series "NEW" [ traded ~from:n (slice (company 0) ~from:n ~n:(120 - n)) ])
  in
  assert_that
    (List.map [ 1; 2 ] ~f:missing)
    (elements_are
       [
         all_of [ has_class Sc.Substitute; cover (float_equal (59. /. 60.)) ];
         all_of [ has_class Sc.Partial_cover; cover (float_equal (58. /. 60.)) ];
       ])

(* Same returns at twice the price: the old closes are not in this file. *)
let test_cover_needs_the_same_raw_close _ =
  let doubled = List.map (company 0) ~f:(fun p -> 2.0 *. p) in
  assert_that
    (judge (series "NEW" [ traded doubled ]))
    (all_of
       [
         has_class Sc.Partial_cover;
         before (agreement 59 1.0);
         cover (float_equal 0.0);
       ])

(* A quiet day of the successor still counts as cover, but not in a return. *)
let test_cover_counts_days_without_successor_volume _ =
  let bars =
    List.mapi (company 0) ~f:(fun i p -> bar i p (if i = 0 then 0 else 1_000))
  in
  assert_that
    (judge (series "NEW" [ bars ]))
    (all_of
       [
         has_class Sc.Substitute;
         before (agreement 58 1.0);
         cover (float_equal 1.0);
       ])

(* Of the 15 placeholder dates, 8 traded is over half and 7 is under. *)
let test_successor_must_trade_through_the_run _ =
  let trading_until last =
    judge (series "NEW" [ traded (slice (company 0) ~from:0 ~n:last) ])
  in
  assert_that
    (List.map [ 68; 67 ] ~f:trading_until)
    (elements_are
       [
         all_of
           [
             has_class Sc.Substitute; successor_traded (float_equal (8. /. 15.));
           ];
         all_of
           [
             has_class Sc.Successor_not_trading;
             successor_traded (float_equal (7. /. 15.));
           ];
       ])

let test_reversed_pair _ =
  assert_that (Sc.find_changes config new_ticker) is_empty;
  assert_that
    (judge ~old:new_ticker
       ~change:(change_of ~symbol:"NEW" ~first:60 ~last:74 15)
       old_ticker)
    (all_of
       [
         has_class Sc.Successor_not_trading; successor_traded (float_equal 0.0);
       ])

(* Shaped like the case behind #3957: a 10-dollar stock in whole cents whose
   two files take some closes from different prints. Every other close is one
   cent apart, which is within the return tolerance; five closes are four cents
   apart, and each spoils the return into it and the one out of it. *)
let test_real_shape _ =
  let other_print i p =
    let gap = if i % 12 = 6 then 0.04 else if i % 2 = 1 then 0.01 else 0.0 in
    cents (p +. gap)
  in
  let successor =
    series "NEW" [ traded (List.mapi (company 0) ~f:other_print) ]
  in
  let reused = traded ~from:75 (slice (company 1) ~from:75 ~n:45) in
  let old = series "OLD" [ old_bars; frozen_bars; reused; [ bar 120 0.0 0 ] ] in
  assert_that (judge ~old successor)
    (all_of
       [
         has_class Sc.Substitute;
         before (agreement 59 (49. /. 59.));
         later
           (field
              (fun (a : Sc.agreement) -> a.match_fraction)
              (lt (module Float_ord) 0.5));
         cover (float_equal 1.0);
       ])

(* ---- several candidates ------------------------------------------------- *)

let finding ?(classification = Sc.Substitute) ?(last = 119) successor
    match_fraction : Sc.finding =
  {
    change = old_change;
    successor;
    classification;
    successor_traded = 1.0;
    before = { moving_days = 50; match_fraction };
    later = { moving_days = 0; match_fraction = 0.0 };
    cover = 1.0;
    successor_last_traded = Some (day last);
  }

let chosen findings =
  Sc.choose findings |> Option.map ~f:(fun (f : Sc.finding) -> f.successor)

let test_choose_order _ =
  let best_match = [ finding "A" 0.8 ~last:200; finding "B" 0.9 ] in
  let latest = [ finding "A" 0.9; finding "B" 0.9 ~last:200 ] in
  let by_name = [ finding "B" 0.9; finding "A" 0.9 ] in
  assert_that
    (List.map [ best_match; latest; by_name ] ~f:chosen)
    (elements_are
       [
         is_some_and (equal_to "B");
         is_some_and (equal_to "B");
         is_some_and (equal_to "A");
       ])

let test_choose_only_qualifying _ =
  let failed classification = finding ~classification "A" 1.0 in
  let failures =
    List.map ~f:failed
      [
        Sc.Short_history;
        No_match;
        Same_company_two_lines;
        Successor_not_trading;
      ]
  in
  let partial = finding ~classification:Partial_cover "P" 0.6 in
  assert_that
    (List.map [ []; failures; partial :: failures ] ~f:chosen)
    (elements_are [ is_none; is_none; is_some_and (equal_to "P") ])

(* Two judged candidates: the full file beats one with other prints. *)
let test_two_candidate_successors _ =
  let noisy =
    List.mapi (company 0) ~f:(fun i p -> if i % 12 = 6 then p +. 0.04 else p)
  in
  let candidates = [ series "AAA" [ traded noisy ]; new_ticker ] in
  assert_that
    (chosen (List.map candidates ~f:(fun c -> judge c)))
    (is_some_and (equal_to "NEW"))

(* ---- config and CSV ----------------------------------------------------- *)

let test_default_config _ =
  assert_that config
    (equal_to
       ({
          min_placeholder_rows = 10;
          moving_day_threshold = 0.01;
          return_tolerance = 0.0025;
          min_moving_days = 10;
          min_match = 0.50;
          min_successor_traded = 0.50;
          min_later_match = 0.50;
          min_cover = 0.98;
          close_tolerance = 0.01;
        }
         : Sc.Config.t))

let test_csv _ =
  let no_date =
    {
      (finding ~classification:Partial_cover "P" 0.5) with
      successor_last_traded = None;
    }
  in
  assert_that
    (Sc.to_csv [ judge new_ticker; no_date ])
    (equal_to
       "old_symbol,history_from,change_date,last_placeholder_date,placeholder_rows,successor,class,successor_traded,moving_days,match,later_moving_days,later_match,cover,successor_last_traded\n\
        OLD,2020-01-01,2020-03-01,2020-03-15,15,NEW,substitute,1.0000,59,1.0000,0,0.0000,1.0000,2020-04-29\n\
        OLD,2020-01-01,2020-03-01,2020-03-15,15,P,partial_cover,1.0000,50,0.5000,0,0.0000,1.0000,\n")

let suite =
  "symbol_change_detector"
  >::: [
         "run dates" >:: test_run_dates;
         "nine rows is not a change" >:: test_nine_rows_is_not_a_change;
         "quiet rows before trading"
         >:: test_quiet_rows_before_trading_are_not_placeholders;
         "all-zero rows are ignored" >:: test_all_zero_rows_are_ignored;
         "two runs in one series" >:: test_two_runs_in_one_series;
         "second change is judged on its own days"
         >:: test_second_change_is_judged_on_its_own_days;
         "plain change" >:: test_plain_change;
         "reused ticker" >:: test_reused_ticker;
         "two lines of one company" >:: test_two_lines_of_one_company;
         "wrong partner" >:: test_wrong_partner;
         "short history" >:: test_short_history;
         "partial cover" >:: test_partial_cover;
         "cover needs the same raw close"
         >:: test_cover_needs_the_same_raw_close;
         "cover counts quiet successor days"
         >:: test_cover_counts_days_without_successor_volume;
         "successor must trade through the run"
         >:: test_successor_must_trade_through_the_run;
         "reversed pair" >:: test_reversed_pair;
         "real shape" >:: test_real_shape;
         "choose order" >:: test_choose_order;
         "choose only qualifying" >:: test_choose_only_qualifying;
         "two candidate successors" >:: test_two_candidate_successors;
         "default config" >:: test_default_config;
         "csv" >:: test_csv;
       ]

let () = run_test_tt_main suite
