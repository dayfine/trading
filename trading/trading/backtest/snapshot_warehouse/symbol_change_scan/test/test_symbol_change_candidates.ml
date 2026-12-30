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

(* The first company until day 20, another until day 50, a third until day 80;
   twelve placeholders after each. *)
let test_each_change_has_its_own_key_days _ =
  let reused_ticker =
    series "OLD"
      [
        traded ~days:(List.range 0 20) price;
        frozen ~days:(List.range 20 32) (price 19);
        traded ~days:(List.range 32 50) other_price;
        frozen ~days:(List.range 50 62) (other_price 49);
        traded ~days:(List.range 62 80) price;
        frozen ~days:(List.range 80 92) (price 79);
      ]
  in
  let key_closes first price =
    List.map (List.range first (first + 12)) ~f:(fun i -> (day i, price i))
  in
  assert_that
    (List.map (C.keyed_changes config reused_ticker) ~f:(fun k ->
         (k.key_closes, k.is_later_change)))
    (elements_are
       [
         equal_to (key_closes 8 price, false);
         equal_to (key_closes 38 other_price, true);
         equal_to (key_closes 68 price, true);
       ])

let test_key_days_setting _ =
  assert_that
    (C.keyed_changes { config with key_days = 5 } (old ())
    |> List.map ~f:(fun (k : C.keyed_change) -> List.map k.key_closes ~f:fst))
    (elements_are [ equal_to (List.map (List.range 15 20) ~f:day) ])

let test_min_placeholder_rows_setting _ =
  let count rows =
    let detector = { config.detector with min_placeholder_rows = rows } in
    List.length (C.keyed_changes { config with detector } (old ()))
  in
  assert_that
    (List.map [ 12; 13 ] ~f:count)
    (elements_are [ equal_to 1; equal_to 0 ])

(* ---- candidates --------------------------------------------------------- *)

let test_candidate_is_found _ =
  assert_that
    (matches [ old () ] (series "NEW" [ traded ~days:(List.range 0 60) price ]))
    (elements_are [ equal_to (change ()) ])

(* The candidate has the old close on the key days from [first] on only. Days
   before the key days agree too and must not count. *)
let agreeing_from first =
  let price i = if i < 8 || i >= first then price i else other_price i in
  series "NEW" [ traded ~days:(List.range 0 60) price ]

let test_one_key_day_short _ =
  assert_that
    (List.map [ 14; 15 ] ~f:(fun first ->
         matches [ old () ] (agreeing_from first)))
    (elements_are [ elements_are [ equal_to (change ()) ]; is_empty ])

let test_min_key_matches_setting _ =
  let count min_key_matches =
    C.matches
      { config with min_key_matches }
      (index_of [ old () ])
      (agreeing_from 15)
    |> List.length
  in
  assert_that
    (List.map [ 5; 6 ] ~f:count)
    (elements_are [ equal_to 1; equal_to 0 ])

let scaled factor =
  series "NEW" [ traded ~days:(List.range 0 60) (fun i -> price i *. factor) ]

(* The gap is a share of the old close: 0.99005 is 0.995 % off it, but 1.005 % off
   the new one. *)
let test_close_within_the_tolerance_counts _ =
  assert_that
    (List.map [ 0.989; 0.99005; 1.009; 1.011 ] ~f:(fun factor ->
         List.length (matches [ old () ] (scaled factor))))
    (elements_are [ equal_to 0; equal_to 1; equal_to 1; equal_to 0 ])

let test_close_tolerance_setting _ =
  let count close_tolerance =
    let detector = { config.detector with close_tolerance } in
    C.matches { config with detector } (index_of [ old () ]) (scaled 1.011)
    |> List.length
  in
  assert_that
    (List.map [ 0.01; 0.02 ] ~f:count)
    (elements_are [ equal_to 0; equal_to 1 ])

let test_every_match_in_index_order _ =
  let symbols = [ "ZED"; "OLD"; "MID"; "ABC" ] in
  assert_that
    (matches
       (List.map symbols ~f:(fun symbol -> old ~symbol ()))
       (series "NEW" [ traded ~days:(List.range 0 60) price ]))
    (elements_are
       (List.map symbols ~f:(fun symbol -> equal_to (change ~symbol ()))))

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

let suite =
  "symbol_change_candidates"
  >::: [
         "key days are the last traded days"
         >:: test_key_days_are_the_last_traded_days;
         "key days stay in the change history"
         >:: test_key_days_stay_in_the_change_history;
         "each change has its own key days"
         >:: test_each_change_has_its_own_key_days;
         "key days setting" >:: test_key_days_setting;
         "min placeholder rows setting" >:: test_min_placeholder_rows_setting;
         "min key matches setting" >:: test_min_key_matches_setting;
         "close tolerance setting" >:: test_close_tolerance_setting;
         "every match in index order" >:: test_every_match_in_index_order;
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
       ]

let () = run_test_tt_main suite
