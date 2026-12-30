(** How [Fair_winners.draw] spreads the planned market's windows, pooled over
    twenty seeds, and the half-way dates of the planned kinds. *)

open Core
open OUnit2
open Matchers
module Winners = Synthetic.Fair_winners

let _draw seed =
  Winners.draw Winners.default
    ~rng:(Stdlib.Random.State.make [| seed |])
    ~stock_count:500
  |> Array.to_list

let _seeds = List.range 1 21

let _is_of (kind : Winners.kind) ~is_placebo (w : Winners.window) =
  Bool.equal w.is_placebo is_placebo && String.equal w.kind.name kind.name

let _mean xs =
  List.sum (module Float) xs ~f:Fn.id /. Float.of_int (List.length xs)

(* Weekday 117, 186, 130 and 195 of the advance: the start-week jump brings the
   textbook kinds' half-way date forward. *)
let test_half_dates_of_the_planned_kinds _ =
  let days_to_half (w : Winners.window) =
    (w.kind.name, Date.diff w.half_date w.start_date)
  in
  assert_that
    (_draw 5 |> List.map ~f:days_to_half
    |> List.dedup_and_sort ~compare:[%compare: string * int])
    (elements_are
       [
         equal_to ("plain-3x", 179);
         equal_to ("plain-8x", 270);
         equal_to ("textbook-3x", 162);
         equal_to ("textbook-8x", 259);
       ])

(* Where a start falls in the range its kind may use: 0 is the first Monday, 1
   the last that leaves room for the advance. *)
let _place (w : Winners.window) =
  let first = Date.of_string "2013-01-07" in
  let last_end = Date.of_string "2022-12-30" in
  let last = Date.add_days last_end (3 - (7 * w.kind.advance_weeks)) in
  Float.of_int (Date.diff w.start_date first)
  /. Float.of_int (Date.diff last first)

let test_starts_are_uniform _ =
  let windows = List.concat_map _seeds ~f:_draw in
  let early_share_and_latest is_placebo kind =
    let places =
      List.filter windows ~f:(_is_of kind ~is_placebo) |> List.map ~f:_place
    in
    let early = List.count places ~f:(fun place -> Float.(place < 0.5)) in
    ( Float.of_int early /. Float.of_int (List.length places),
      List.reduce_exn places ~f:Float.max )
  in
  let groups =
    List.cartesian_product [ true; false ] Winners.default.kinds
    |> List.map ~f:(fun (is_placebo, kind) ->
        early_share_and_latest is_placebo kind)
  in
  assert_that groups
    (all_of
       [
         size_is 8;
         each
           (pair
              (is_between (module Float_ord) ~low:0.4 ~high:0.6)
              (is_between (module Float_ord) ~low:0.96 ~high:1.0));
       ])

(* 80 winners in 500 stocks: 16 expected in each block of 100. *)
let test_winners_are_spread_over_the_stocks _ =
  let winners block =
    List.count block ~f:(fun (w : Winners.window) -> not w.is_placebo)
  in
  assert_that
    (_draw 5 |> List.chunks_of ~length:100 |> List.map ~f:winners)
    (all_of [ size_is 5; each (is_between (module Int_ord) ~low:6 ~high:26) ])

let test_draw_depends_on_the_seed_only _ =
  let same a b = List.equal Winners.equal_window (_draw a) (_draw b) in
  assert_that (same 5 5, same 5 6) (equal_to (true, false))

(* Stocks and dates each change with the seed, not only one of them. *)
let test_seed_moves_both_stocks_and_dates _ =
  let winners seed =
    List.map (_draw seed) ~f:(fun (w : Winners.window) -> w.is_placebo)
  in
  let starts seed =
    List.map (_draw seed) ~f:(fun (w : Winners.window) -> w.start_date)
    |> List.sort ~compare:Date.compare
  in
  assert_that
    ( List.equal Bool.equal (winners 5) (winners 6),
      List.equal Date.equal (starts 5) (starts 6) )
    (equal_to (false, false))

(* The mean stock number of a kind's winners is near 250 of 500. *)
let test_kinds_are_mixed_over_the_stocks _ =
  let mean_stock kind seed =
    List.filter_mapi (_draw seed) ~f:(fun stock w ->
        Option.some_if (_is_of kind ~is_placebo:false w) (Float.of_int stock))
    |> _mean
  in
  let pooled kind = _mean (List.map _seeds ~f:(mean_stock kind)) in
  assert_that
    (List.map Winners.default.kinds ~f:pooled)
    (all_of
       [
         size_is 4; each (is_between (module Float_ord) ~low:210.0 ~high:290.0);
       ])

let suite =
  "fair_winners_spread"
  >::: [
         "winners are spread over the stocks"
         >:: test_winners_are_spread_over_the_stocks;
         "draw depends on the seed only" >:: test_draw_depends_on_the_seed_only;
         "half dates of the planned kinds"
         >:: test_half_dates_of_the_planned_kinds;
         "starts are uniform" >:: test_starts_are_uniform;
         "seed moves both stocks and dates"
         >:: test_seed_moves_both_stocks_and_dates;
         "kinds are mixed over the stocks"
         >:: test_kinds_are_mixed_over_the_stocks;
       ]

let () = run_test_tt_main suite
