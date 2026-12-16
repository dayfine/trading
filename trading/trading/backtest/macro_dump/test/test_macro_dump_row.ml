(** Unit tests for [Macro_dump_row]: the TSV header and per-Friday row. *)

open OUnit2
open Core
open Matchers
module Row = Macro_dump.Macro_dump_row

let _index_stage : Stage.result =
  {
    stage = Weinstein_types.Stage2 { weeks_advancing = 4; late = false };
    ma_value = 100.0;
    ma_direction = Weinstein_types.Rising;
    ma_slope_pct = 0.01;
    transition = None;
    above_ma_count = 3;
  }

let _reading name signal weight detail : Macro.indicator_reading =
  { name; signal; weight; detail }

let _result ?(breadth_state = Weinstein_types.Neutral_breadth) indicators :
    Macro.result =
  {
    index_stage = _index_stage;
    indicators;
    trend = Weinstein_types.Neutral;
    breadth_state;
    confidence = 4.0 /. 17.0;
    regime_changed = false;
    rationale = [];
  }

let _five =
  [
    _reading "Index Stage" `Bullish 3.0 "Stage 2";
    _reading "A-D Line" `Bearish 2.0 "A-D\tdiverging";
    _reading "Momentum Index" `Neutral 2.0 "flat\nMA";
    _reading "NH-NL" `Bearish 1.5 "Insufficient data";
    _reading "Global Markets" `Bullish 1.5 "2/3 bullish";
  ]

let _cells line = String.split line ~on:'\t'

let test_header_columns _ =
  assert_that (_cells Row.header)
    (elements_are
       (List.map
          ([ "date"; "trend"; "breadth_state"; "confidence" ]
          @ List.concat_map
              [ "index_stage"; "ad_line"; "momentum"; "nh_nl"; "global" ]
              ~f:(fun s -> [ s ^ "_signal"; s ^ "_weight"; s ^ "_detail" ]))
          ~f:equal_to))

let test_render_full_row _ =
  assert_that
    (Row.render ~date:(Date.of_string "2026-12-11") (_result _five))
    (equal_to
       (String.concat ~sep:"\t"
          [
            "2026-12-11";
            "Neutral";
            "Neutral_breadth";
            "0.2353";
            "Bullish";
            "3.00";
            "Stage 2";
            "Bearish";
            "2.00";
            "A-D diverging";
            "Neutral";
            "2.00";
            "flat MA";
            "Bearish";
            "1.50";
            "Insufficient data";
            "Bullish";
            "1.50";
            "2/3 bullish";
          ]))

let test_render_order_independent_of_input _ =
  let date = Date.of_string "2026-11-27" in
  assert_that
    (Row.render ~date (_result (List.rev _five)))
    (equal_to (Row.render ~date (_result _five)))

let test_missing_indicator_is_na _ =
  let row =
    Row.render
      ~date:(Date.of_string "2000-01-07")
      (_result ~breadth_state:Weinstein_types.Deteriorating
         (List.filter _five ~f:(fun (r : Macro.indicator_reading) ->
              not (String.equal r.name "NH-NL"))))
  in
  assert_that (_cells row)
    (all_of
       [
         size_is 19;
         field (fun cells -> List.nth_exn cells 2) (equal_to "Deteriorating");
         field
           (fun cells -> List.sub cells ~pos:13 ~len:3)
           (elements_are [ equal_to "na"; equal_to "na"; equal_to "na" ]);
       ])

let test_row_width_matches_header _ =
  assert_that
    (List.length
       (_cells (Row.render ~date:(Date.of_string "2026-12-11") (_result []))))
    (equal_to (List.length (_cells Row.header)))

let suite =
  "macro_dump_row"
  >::: [
         "header columns" >:: test_header_columns;
         "render full row" >:: test_render_full_row;
         "render order independent of input"
         >:: test_render_order_independent_of_input;
         "missing indicator is na" >:: test_missing_indicator_is_na;
         "row width matches header" >:: test_row_width_matches_header;
       ]

let () = run_test_tt_main suite
