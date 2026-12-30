open Core
open OUnit2
open Matchers
open Status_matchers
module Winners = Synthetic.Fair_winners

(* --- Drawing -------------------------------------------------------------- *)

let test_default_kinds_are_the_planned_ones _ =
  let row (k : Winners.kind) =
    ( (k.name, k.count, k.multiple, k.advance_weeks),
      (k.base_weeks, k.base_volatility_factor),
      (k.start_log_jump, k.start_volume_factor) )
  in
  assert_that
    (List.map Winners.default.kinds ~f:row)
    (elements_are
       [
         equal_to (("textbook-3x", 20, 3.0, 52), (40, 0.5), (0.1, 2.5));
         equal_to (("textbook-8x", 20, 8.0, 78), (40, 0.5), (0.1, 2.5));
         equal_to (("plain-3x", 20, 3.0, 52), (0, 1.0), (0.0, 1.0));
         equal_to (("plain-8x", 20, 8.0, 78), (0, 1.0), (0.0, 1.0));
       ])

let test_default_is_off_with_the_planned_dates _ =
  let { Winners.enabled; first_date; last_date; _ } = Winners.default in
  assert_that
    (enabled, Date.to_string first_date, Date.to_string last_date)
    (equal_to (false, "2013-01-01", "2022-12-31"))

let _draw ?(config = Winners.default) ?(stock_count = 500) seed =
  Winners.draw config ~rng:(Stdlib.Random.State.make [| seed |]) ~stock_count
  |> Array.to_list

let test_draw_of_the_planned_market _ =
  let windows = _draw 5 in
  let count ~is_placebo name =
    List.count windows ~f:(fun w ->
        Bool.equal w.is_placebo is_placebo && String.equal w.kind.name name)
  in
  let names = List.map Winners.default.kinds ~f:(fun k -> k.name) in
  let misplaced (w : Winners.window) =
    not
      (Day_of_week.equal (Date.day_of_week w.start_date) Mon
      && Date.( >= ) w.start_date (Date.of_string "2013-01-01")
      && Date.( <= ) w.end_date (Date.of_string "2022-12-31")
      && Date.( < ) w.start_date w.half_date
      && Date.( <= ) w.half_date w.end_date
      && Date.diff w.end_date w.start_date = (7 * w.kind.advance_weeks) - 3)
  in
  assert_that windows (size_is 500);
  assert_that (List.map names ~f:(count ~is_placebo:false)) (each (equal_to 20));
  assert_that (List.map names ~f:(count ~is_placebo:true)) (each (equal_to 105));
  assert_that (List.filter windows ~f:misplaced) is_empty

(* Four Mondays, the first date among them, leave room for one week. With 100 windows of each sort, each of
   the four turns up unless it cannot be drawn. *)
let test_every_monday_with_room_is_drawn _ =
  let kind = List.last_exn Winners.default.kinds in
  let config : Winners.config =
    {
      enabled = true;
      first_date = Date.of_string "2013-01-07";
      last_date = Date.of_string "2013-02-01";
      kinds = [ { kind with count = 100; advance_weeks = 1 } ];
    }
  in
  let windows = _draw ~config ~stock_count:200 5 in
  let starts ~is_placebo =
    List.filter windows ~f:(fun w -> Bool.equal w.is_placebo is_placebo)
    |> List.map ~f:(fun w -> Date.to_string w.start_date)
    |> List.dedup_and_sort ~compare:String.compare
  in
  let mondays = [ "2013-01-07"; "2013-01-14"; "2013-01-21"; "2013-01-28" ] in
  assert_that
    [ starts ~is_placebo:false; starts ~is_placebo:true ]
    (each (equal_to mondays))

(* The most a start week can hold: the whole advance is its jump. The first day
   still carries only a fifth, so the half-way date is the third day. *)
let test_half_date_is_after_the_start _ =
  let all_jump weeks (kind : Winners.kind) =
    {
      kind with
      advance_weeks = weeks;
      start_log_jump = Float.log kind.multiple;
    }
  in
  let days_to_half weeks =
    let kinds = List.map Winners.default.kinds ~f:(all_jump weeks) in
    Winners.draw
      { Winners.default with kinds }
      ~rng:(Stdlib.Random.State.make [| 3 |])
      ~stock_count:80
    |> Array.to_list
    |> List.map ~f:(fun (w : Winners.window) ->
        Date.diff w.half_date w.start_date)
  in
  assert_that
    (List.concat_map [ 1; 52 ] ~f:days_to_half)
    (all_of [ size_is 160; each (equal_to 2) ])

(* --- Effect --------------------------------------------------------------- *)

(* The planned textbook 3x: 0.1 over the start week, the rest over 260 days. *)
let test_change_by_hand _ =
  let kind = List.hd_exn Winners.default.kinds in
  let window : Winners.window =
    {
      kind;
      is_placebo = false;
      start_date = Date.of_string "2015-06-01";
      half_date = Date.of_string "2015-11-10";
      end_date = Date.of_string "2016-05-27";
    }
  in
  let changes window =
    List.map
      [
        "2014-08-22";
        "2014-08-25";
        "2015-05-29";
        "2015-06-01";
        "2015-06-05";
        "2015-06-08";
        "2016-05-27";
        "2016-05-30";
      ] ~f:(fun date ->
        let c = Winners.change window (Date.of_string date) in
        (c.drift, (c.own_volatility, c.volume)))
  in
  let is drift own_volatility volume =
    pair
      (float_equal ~epsilon:1e-9 drift)
      (pair (float_equal own_volatility) (float_equal volume))
  in
  let even = (Float.log 3.0 -. 0.1) /. 260.0 in
  assert_that (changes (Some window))
    (elements_are
       [
         is 0.0 1.0 1.0;
         is 0.0 0.5 1.0;
         is 0.0 0.5 1.0;
         is (even +. 0.02) 1.0 2.5;
         is (even +. 0.02) 1.0 2.5;
         is even 1.0 1.0;
         is even 1.0 1.0;
         is 0.0 1.0 1.0;
       ]);
  assert_that
    (changes (Some { window with is_placebo = true }) @ changes None)
    (each (is 0.0 1.0 1.0))

(* --- Truth file ----------------------------------------------------------- *)

(* Only the close is [close]: the truth file must not take another price. *)
let bar day close : Types.Daily_price.t =
  {
    date = Date.of_string day;
    open_price = close -. 0.5;
    high_price = close +. 0.75;
    low_price = close -. 0.75;
    close_price = close;
    adjusted_close = close /. 2.0;
    volume = 1;
    active_through = None;
  }

(* An even one-week advance is past half on its third day. *)
let test_truth_row_by_hand _ =
  let bars =
    [
      bar "2013-01-04" 10.0;
      bar "2013-01-07" 11.0;
      bar "2013-01-08" 12.0;
      bar "2013-01-09" 13.0;
      bar "2013-01-10" 14.0;
      bar "2013-01-11" 15.0;
      bar "2013-01-14" 16.0;
    ]
  in
  let plain = List.last_exn Winners.default.kinds in
  let config : Winners.config =
    {
      enabled = true;
      first_date = Date.of_string "2013-01-05";
      last_date = Date.of_string "2013-01-13";
      kinds = [ { plain with name = "k"; count = 1; advance_weeks = 1 } ];
    }
  in
  let rng = Stdlib.Random.State.make [| 1 |] in
  let window = (Winners.draw config ~rng ~stock_count:1).(0) in
  let row ?(bars = bars) window = Winners.truth_row ~symbol:"X" window ~bars in
  let rest = "2013-01-07,2013-01-09,2013-01-11,10.0000,13.0000,15.0000" in
  assert_that
    (List.map [ window; { window with is_placebo = true } ] ~f:(fun w -> row w))
    (elements_are
       [ equal_to ("X,k,k," ^ rest); equal_to ("X,placebo,k," ^ rest) ]);
  assert_that Winners.truth_header
    (equal_to
       "symbol,kind,window_kind,start_date,half_date,end_date,eve_close,half_close,end_close");
  let none_before_the_start = List.tl_exn bars in
  assert_that
    (Option.try_with (fun () -> row ~bars:none_before_the_start window))
    is_none

(* --- Validation ----------------------------------------------------------- *)

let test_validation _ =
  let on : Winners.config = { Winners.default with enabled = true } in
  let kinds change = { on with kinds = List.map on.kinds ~f:change } in
  let one change = { on with kinds = [ change (List.hd_exn on.kinds) ] } in
  let dates first last =
    {
      on with
      first_date = Date.of_string first;
      last_date = Date.of_string last;
    }
  in
  let validate ?(stock_count = 80) config =
    Winners.validate config ~stock_count
      ~calendar_start:(Date.of_string "2010-01-01")
      ~calendar_end:(Date.of_string "2022-12-31")
  in
  let too_long = dates "2021-08-01" "2022-12-31" in
  assert_that (validate on) is_ok;
  assert_that (validate (one Fn.id)) is_ok;
  assert_that (validate { too_long with enabled = false }) is_ok;
  assert_that (validate (dates "2010-10-08" "2022-12-31")) is_ok;
  assert_that
    (validate
       (kinds (fun k -> { k with start_log_jump = Float.log k.multiple })))
    is_ok;
  assert_that (validate ~stock_count:79 on) is_error;
  assert_that
    (List.map ~f:validate
       [
         too_long;
         { on with kinds = [] };
         dates "2013-01-01" "2023-01-02";
         dates "2010-10-07" "2022-12-31";
         kinds (fun k -> { k with name = "same" });
         kinds (fun k -> { k with name = k.name ^ "," });
         one (fun k -> { k with name = "" });
         one (fun k -> { k with name = "placebo" });
         kinds (fun k -> { k with count = 0 });
         kinds (fun k -> { k with multiple = Float.infinity });
         kinds (fun k -> { k with start_log_jump = -0.1 });
         kinds (fun k -> { k with multiple = 1.0; start_log_jump = 0.0 });
         kinds (fun k -> { k with advance_weeks = 0 });
         kinds (fun k -> { k with base_weeks = -1 });
         kinds (fun k -> { k with base_volatility_factor = 0.0 });
         kinds (fun k -> { k with start_log_jump = 1.2 });
         kinds (fun k -> { k with start_volume_factor = Float.nan });
         kinds (fun k -> { k with base_volatility_factor = Float.infinity });
         kinds (fun k -> { k with start_volume_factor = Float.infinity });
       ])
    (each is_error)

(* A kind with no base still needs a week of bars before [first_date]. *)
let test_a_week_of_bars_before_the_first_date _ =
  let plain =
    List.filter Winners.default.kinds ~f:(fun k -> k.base_weeks = 0)
  in
  let validate first =
    Winners.validate
      {
        Winners.default with
        enabled = true;
        first_date = Date.of_string first;
        kinds = plain;
      }
      ~stock_count:80
      ~calendar_start:(Date.of_string "2010-01-01")
      ~calendar_end:(Date.of_string "2022-12-31")
  in
  assert_that (validate "2010-01-07") is_error;
  assert_that (validate "2010-01-08") is_ok

let suite =
  "fair_winners"
  >::: [
         "default kinds are the planned ones"
         >:: test_default_kinds_are_the_planned_ones;
         "draw of the planned market" >:: test_draw_of_the_planned_market;
         "default is off with the planned dates"
         >:: test_default_is_off_with_the_planned_dates;
         "every monday with room is drawn"
         >:: test_every_monday_with_room_is_drawn;
         "half date is after the start" >:: test_half_date_is_after_the_start;
         "change by hand" >:: test_change_by_hand;
         "truth row by hand" >:: test_truth_row_by_hand;
         "a week of bars before the first date"
         >:: test_a_week_of_bars_before_the_first_date;
         "validation" >:: test_validation;
       ]

let () = run_test_tt_main suite
