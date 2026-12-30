(* Which judgement a change keeps, the output table and the summary. *)

open Core
open OUnit2
open Matchers
module C = Symbol_change_candidates
module Sc = Symbol_change_detector

let day i = Date.add_days (Date.of_string "2020-01-01") i

let change ?(symbol = "OLD") ?(first = 20) () : Sc.change =
  {
    symbol;
    history_from = day 0;
    change_date = day first;
    last_placeholder_date = day (first + 11);
    placeholder_rows = 12;
  }

let keyed ?(is_later_change = false) change : C.keyed_change =
  { change; key_closes = []; is_later_change }

let finding ?(change = change ()) ?(last = 90) successor classification
    match_fraction : Sc.finding =
  {
    change;
    successor;
    classification;
    successor_traded = 1.0;
    before = { moving_days = 50; match_fraction };
    later = { moving_days = 0; match_fraction = 0.0 };
    cover = 1.0;
    successor_last_traded = Some (day last);
  }

let successor (row : C.row) = Option.map row.finding ~f:(fun f -> f.successor)

(* ---- selection ---------------------------------------------------------- *)

let selected findings = successor (C.select (keyed (change ())) findings)

let test_selection_order _ =
  let line = finding "LINE" Same_company_two_lines 1.0 in
  let weak = finding "WEAK" No_match 0.2 in
  let good = finding "GOOD" Substitute 0.8 in
  assert_that
    (List.map [ [ line; weak; good ]; [ weak; line ]; [] ] ~f:selected)
    (elements_are
       [ is_some_and (equal_to "GOOD"); is_some_and (equal_to "LINE"); is_none ])

let test_a_lone_finding_is_kept_whatever_its_class _ =
  assert_that
    (List.map
       [
         Sc.Short_history;
         Successor_not_trading;
         No_match;
         Same_company_two_lines;
       ] ~f:(fun classification ->
         selected [ finding "ONE" classification 0.3 ]))
    (all_of [ size_is 4; each (is_some_and (equal_to "ONE")) ])

(* Nothing qualifies and the match shares are equal: the latest last traded day
   wins, then the first name. *)
let test_ties_when_nothing_qualifies _ =
  let weak ~last name = finding ~last name No_match 0.2 in
  assert_that
    (List.map ~f:selected
       [
         [ weak ~last:80 "A"; weak ~last:90 "B" ];
         [ weak ~last:90 "B"; weak ~last:90 "A" ];
       ])
    (elements_are [ is_some_and (equal_to "B"); is_some_and (equal_to "A") ])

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

let row ?(is_later_change = false) ?(change = change ()) finding : C.row =
  { change; is_later_change; finding }

(* The later change comes first: the table keeps the order it is given. *)
let test_csv_with_a_no_candidate_row _ =
  let header = Sc.csv_header ^ "\n" in
  let new_row =
    Sc.to_csv [ finding "NEW" Substitute 0.9 ]
    |> String.chop_prefix_exn ~prefix:header
  in
  assert_that
    (C.to_csv
       [
         row ~change:(change ~first:80 ()) None;
         row (Some (finding "NEW" Substitute 0.9));
       ])
    (equal_to
       (header
      ^ "OLD,2020-01-01,2020-03-21,2020-04-01,12,,no_candidate,,,,,,,\n"
      ^ new_row))

let test_every_row_has_every_column _ =
  assert_that
    (C.to_csv [ row None; row (Some (finding "BAD" No_match 0.1)) ]
    |> String.split_lines
    |> List.map ~f:(fun line -> String.count line ~f:(Char.equal ',')))
    (all_of [ size_is 3; each (equal_to 13) ])

(* A different number of rows per class; every second one, starting with the
   first, is a later change. *)
let test_summary _ =
  let rows count classification =
    List.init count ~f:(fun i ->
        row
          ~is_later_change:(i % 2 = 0)
          (Option.map classification ~f:(fun c -> finding "NEW" c 0.5)))
  in
  assert_that
    (C.summary
       (List.concat
          [
            rows 1 (Some Sc.Substitute);
            rows 2 (Some Partial_cover);
            rows 3 (Some Same_company_two_lines);
            rows 4 (Some Short_history);
            rows 7 (Some No_match);
            rows 5 (Some Successor_not_trading);
            rows 6 None;
          ]))
    (equal_to
       "substitute,1\n\
        partial_cover,2\n\
        same_company_two_lines,3\n\
        short_history,4\n\
        no_match,7\n\
        successor_not_trading,5\n\
        no_candidate,6\n\
        later_changes,16\n\
        later_changes_no_match,4\n")

let test_config_fields_may_be_left_out _ =
  assert_that
    (C.Config.t_of_sexp (Sexp.of_string "((key_days 20))"))
    (equal_to
       ({ detector = Sc.Config.default; key_days = 20; min_key_matches = 6 }
         : C.Config.t))

let suite =
  "symbol_change_rows"
  >::: [
         "selection order" >:: test_selection_order;
         "a lone finding is kept whatever its class"
         >:: test_a_lone_finding_is_kept_whatever_its_class;
         "ties when nothing qualifies" >:: test_ties_when_nothing_qualifies;
         "rows are sorted and keep their own findings"
         >:: test_rows_are_sorted_and_keep_their_own_findings;
         "csv with a no-candidate row" >:: test_csv_with_a_no_candidate_row;
         "every row has every column" >:: test_every_row_has_every_column;
         "summary" >:: test_summary;
         "config fields may be left out" >:: test_config_fields_may_be_left_out;
       ]

let () = run_test_tt_main suite
