open Core
open OUnit2
open Matchers
module C = Symbol_change_candidates
module Sc = Symbol_change_detector

let config = C.Config.default

(* ---- builders: synthetic prices, one row per calendar day --------------- *)

let day i = Date.add_days (Date.of_string "2020-01-01") i

let bar ?(volume = 1_000) i close =
  Types.Daily_price.make ~date:(day i) ~open_price:close ~high_price:close
    ~low_price:close ~close_price:close ~volume ~adjusted_close:7.0 ()

(* Closes of two companies that are never within 1 % of each other. *)
let price i = 10.0 +. Float.of_int (i % 5)
let other_price i = 20.0 +. Float.of_int (i % 5)
let traded ~days price = List.map days ~f:(fun i -> bar i (price i))
let frozen ~days close = List.map days ~f:(fun i -> bar ~volume:0 i close)

let series symbol bars : Sc.series =
  { symbol; bars = Array.of_list (List.concat bars) }

(* Trades on days 0-19, frozen on days 20-31: the key days are days 8-19. *)
let old ?(symbol = "OLD") ?(price = price) () =
  series symbol
    [
      traded ~days:(List.range 0 20) price;
      frozen ~days:(List.range 20 32) (price 19);
    ]

let change ?(symbol = "OLD") ?(first = 20) ?(rows = 12) () : Sc.change =
  {
    symbol;
    history_from = day 0;
    change_date = day first;
    last_placeholder_date = day (first + rows - 1);
    placeholder_rows = rows;
  }

let index_of olds = C.index (List.concat_map olds ~f:(C.keyed_changes config))
let matches olds candidate = C.matches config (index_of olds) candidate

(* ---- changes and their key days ----------------------------------------- *)

let test_key_days_are_the_last_traded_days _ =
  let quiet_day_15 =
    series "OLD"
      [
        traded ~days:(List.range 0 15) price;
        [ bar ~volume:0 15 14.5 ];
        traded ~days:(List.range 16 20) price;
        frozen ~days:(List.range 20 32) (price 19);
      ]
  in
  let days = List.range 7 15 @ List.range 16 20 in
  assert_that
    (C.keyed_changes config quiet_day_15)
    (elements_are
       [
         equal_to
           ({
              change = change ();
              key_closes = List.map days ~f:(fun i -> (day i, price i));
              is_later_change = false;
            }
             : C.keyed_change);
       ])

let reused_ticker =
  series "OLD"
    [
      traded ~days:(List.range 0 20) price;
      frozen ~days:(List.range 20 32) (price 19);
      traded ~days:(List.range 32 50) other_price;
      frozen ~days:(List.range 50 62) (other_price 49);
    ]

(* Eleven traded days since the first change: the twelfth key day would be the
   first company's. *)
let test_key_days_stay_in_the_change_history _ =
  let own_days = List.range 32 43 in
  let file =
    series "OLD"
      [
        traded ~days:(List.range 0 20) price;
        frozen ~days:(List.range 20 32) (price 19);
        traded ~days:own_days other_price;
        frozen ~days:(List.range 43 55) (other_price 42);
      ]
  in
  assert_that (List.last_exn (C.keyed_changes config file)).key_closes
    (equal_to (List.map own_days ~f:(fun i -> (day i, other_price i))))

let test_second_change_of_a_ticker_is_marked _ =
  assert_that
    (C.keyed_changes config reused_ticker)
    (elements_are
       [
         field (fun (k : C.keyed_change) -> k.is_later_change) (equal_to false);
         field (fun (k : C.keyed_change) -> k.is_later_change) (equal_to true);
       ])

(* ---- candidates --------------------------------------------------------- *)

let test_candidate_is_found _ =
  assert_that
    (matches [ old () ] (series "NEW" [ traded ~days:(List.range 0 60) price ]))
    (elements_are [ equal_to (change ()) ])

(* The candidate has the old close on the key days from [first] on only. Days
   before the key days agree too and must not count. *)
let test_one_key_day_short _ =
  let agreeing_from first =
    let price i = if i < 8 || i >= first then price i else other_price i in
    series "NEW" [ traded ~days:(List.range 0 60) price ]
  in
  assert_that
    (List.map [ 14; 15 ] ~f:(fun first ->
         matches [ old () ] (agreeing_from first)))
    (elements_are [ elements_are [ equal_to (change ()) ]; is_empty ])

let test_close_within_the_tolerance_counts _ =
  let scaled factor =
    series "NEW" [ traded ~days:(List.range 0 60) (fun i -> price i *. factor) ]
  in
  assert_that
    (List.map [ 1.009; 1.011 ] ~f:(fun factor ->
         List.length (matches [ old () ] (scaled factor))))
    (elements_are [ equal_to 1; equal_to 0 ])

let test_candidate_needs_no_volume_on_key_days _ =
  let quiet =
    List.map (List.range 0 20) ~f:(fun i -> bar ~volume:0 i (price i))
  in
  assert_that
    (matches [ old () ] (series "NEW" [ quiet ]))
    (elements_are [ equal_to (change ()) ])

let test_old_ticker_is_not_its_own_candidate _ =
  let twin = old ~symbol:"TWIN" () in
  assert_that
    (matches [ old (); twin ] (old ()))
    (elements_are [ equal_to (change ~symbol:"TWIN" ()) ])

let test_two_changes_on_the_same_dates _ =
  let olds = [ old (); old ~symbol:"OLD2" ~price:other_price () ] in
  let candidate price = series "NEW" [ traded ~days:(List.range 0 60) price ] in
  assert_that
    (List.map [ price; other_price ] ~f:(fun price ->
         matches olds (candidate price)))
    (elements_are
       [
         elements_are [ equal_to (change ()) ];
         elements_are [ equal_to (change ~symbol:"OLD2" ()) ];
       ])

let test_too_few_traded_days_have_no_candidate _ =
  let short days =
    series "OLD"
      [
        traded ~days:(List.range 0 days) price;
        frozen ~days:(List.range days (days + 12)) (price (days - 1));
      ]
  in
  let candidate = series "NEW" [ traded ~days:(List.range 0 60) price ] in
  assert_that
    (List.map [ 5; 6 ] ~f:(fun days ->
         List.length (matches [ short days ] candidate)))
    (elements_are [ equal_to 0; equal_to 1 ])

(* ---- selection ---------------------------------------------------------- *)

let keyed ?(is_later_change = false) change : C.keyed_change =
  { change; key_closes = []; is_later_change }

let finding ?(change = change ()) successor classification match_fraction :
    Sc.finding =
  {
    change;
    successor;
    classification;
    successor_traded = 1.0;
    before = { moving_days = 50; match_fraction };
    later = { moving_days = 0; match_fraction = 0.0 };
    cover = 1.0;
    successor_last_traded = Some (day 90);
  }

let successor (row : C.row) = Option.map row.finding ~f:(fun f -> f.successor)

let test_selection_order _ =
  let line = finding "LINE" Same_company_two_lines 1.0 in
  let weak = finding "WEAK" No_match 0.2 in
  let good = finding "GOOD" Substitute 0.8 in
  assert_that
    (List.map
       [ [ line; weak; good ]; [ weak; line ]; [] ]
       ~f:(fun findings -> successor (C.select (keyed (change ())) findings)))
    (elements_are
       [ is_some_and (equal_to "GOOD"); is_some_and (equal_to "LINE"); is_none ])

let test_rows_are_sorted_and_keep_their_own_findings _ =
  let first = change ~symbol:"AAA" () in
  let second = change ~symbol:"AAA" ~first:50 () in
  let b = change ~symbol:"BBB" () in
  let rows =
    C.select_all
      [ keyed b; keyed ~is_later_change:true second; keyed first ]
      [
        finding ~change:second "S2" Substitute 0.9;
        finding ~change:b "SB" Substitute 0.9;
      ]
  in
  assert_that
    (List.map rows ~f:(fun r -> (r.change, r.is_later_change, successor r)))
    (elements_are
       [
         equal_to (first, false, (None : string option));
         equal_to (second, true, Some "S2");
         equal_to (b, false, Some "SB");
       ])

(* ---- output ------------------------------------------------------------- *)

let rows =
  C.select_all
    [
      keyed (change ());
      keyed ~is_later_change:true (change ~first:50 ());
      keyed ~is_later_change:true (change ~first:80 ());
      keyed (change ~symbol:"ZZZ" ());
    ]
    [
      finding "NEW" Substitute 0.9;
      finding ~change:(change ~first:50 ()) "BAD" No_match 0.1;
      finding ~change:(change ~symbol:"ZZZ" ()) "BAD" No_match 0.1;
    ]

let test_csv_with_a_no_candidate_row _ =
  assert_that
    (C.to_csv [ List.nth_exn rows 0; List.nth_exn rows 2 ])
    (equal_to
       (Sc.to_csv [ finding "NEW" Substitute 0.9 ]
       ^ "OLD,2020-01-01,2020-03-21,2020-04-01,12,,no_candidate,,,,,,,\n"))

let test_no_candidate_row_has_every_column _ =
  assert_that
    (String.split_lines (C.to_csv rows)
    |> List.map ~f:(fun line -> String.count line ~f:(Char.equal ',')))
    (each (equal_to 13))

let test_summary _ =
  assert_that (C.summary rows)
    (equal_to
       "substitute,1\n\
        partial_cover,0\n\
        same_company_two_lines,0\n\
        short_history,0\n\
        no_match,2\n\
        successor_not_trading,0\n\
        no_candidate,1\n\
        later_changes,2\n\
        later_changes_no_match,1\n")

let test_config_fields_may_be_left_out _ =
  assert_that
    (C.Config.t_of_sexp (Sexp.of_string "((key_days 20))"))
    (equal_to
       ({ detector = Sc.Config.default; key_days = 20; min_key_matches = 6 }
         : C.Config.t))

let suite =
  "symbol_change_candidates"
  >::: [
         "key days are the last traded days"
         >:: test_key_days_are_the_last_traded_days;
         "key days stay in the change history"
         >:: test_key_days_stay_in_the_change_history;
         "second change of a ticker is marked"
         >:: test_second_change_of_a_ticker_is_marked;
         "candidate is found" >:: test_candidate_is_found;
         "one key day short" >:: test_one_key_day_short;
         "close within the tolerance counts"
         >:: test_close_within_the_tolerance_counts;
         "candidate needs no volume on key days"
         >:: test_candidate_needs_no_volume_on_key_days;
         "old ticker is not its own candidate"
         >:: test_old_ticker_is_not_its_own_candidate;
         "two changes on the same dates" >:: test_two_changes_on_the_same_dates;
         "too few traded days have no candidate"
         >:: test_too_few_traded_days_have_no_candidate;
         "selection order" >:: test_selection_order;
         "rows are sorted and keep their own findings"
         >:: test_rows_are_sorted_and_keep_their_own_findings;
         "csv with a no-candidate row" >:: test_csv_with_a_no_candidate_row;
         "no-candidate row has every column"
         >:: test_no_candidate_row_has_every_column;
         "summary" >:: test_summary;
         "config fields may be left out" >:: test_config_fields_may_be_left_out;
       ]

let () = run_test_tt_main suite
