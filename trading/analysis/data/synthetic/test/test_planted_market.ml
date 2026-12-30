(* Winners get exactly the planted effect, and nothing else in the market
   changes. Most tests compare a market with the same one without winners. *)
open Core
open OUnit2
open Matchers
open Status_matchers
module Config = Synthetic.Fair_market_config
module Market = Synthetic.Fair_market
module Store = Synthetic.Fair_market_store
module Winners = Synthetic.Fair_winners

(* The plan's calendar and kinds, two winners a kind and six other stocks. High
   prices keep the 4-decimal rounding far below one day's drift, and high dollar
   volumes keep share counts far above 1. *)
let small : Config.t =
  let base = Config.default in
  let two (kind : Winners.kind) = { kind with count = 2 } in
  {
    base with
    calendar = { base.calendar with intraday_steps = 2 };
    stocks =
      {
        base.stocks with
        count = 14;
        start_price_min = 1e7;
        start_price_max = 1e7;
      };
    context = { base.context with write_context_series = false };
    volume =
      { base.volume with start_dollars_min = 1e13; start_dollars_max = 1e13 };
    index_annual_drift = 0.08;
    winners = { base.winners with kinds = List.map base.winners.kinds ~f:two };
  }

let generate_exn ?(seed = 7) config =
  let all = ref [] in
  assert_that
    (Market.generate config ~seed ~f:(fun s -> all := s :: !all))
    is_ok;
  List.rev !all

let is_winner (s : Market.series) =
  Option.exists s.window ~f:(fun w -> not w.is_placebo)

type paired_day = {
  date : Date.t;
  plain_return : float;
  return : float;
  plain_volume : int;
  volume : int;
}

(* Log returns and volumes of one stock without and with winners, from day 2. *)
let paired_days (plain : Market.series) (planted : Market.series) =
  let log_return (before : Types.Daily_price.t) (bar : Types.Daily_price.t) =
    Float.log (bar.close_price /. before.close_price)
  in
  let returns (s : Market.series) =
    List.map2_exn (List.drop_last_exn s.bars) (List.tl_exn s.bars)
      ~f:(fun before bar -> (bar, log_return before bar))
  in
  List.map2_exn (returns plain) (returns planted)
    ~f:(fun (plain_bar, plain_return) (bar, return) ->
      {
        date = bar.date;
        plain_return;
        return;
        plain_volume = plain_bar.volume;
        volume = bar.volume;
      })

(* Each winner's window and its days: two of each of the four kinds, checked here
   so that no test below can pass on an empty list. *)
let paired_winners config =
  let winners =
    List.zip_exn (generate_exn config)
      (generate_exn (Config.with_winners config))
    |> List.filter ~f:(fun (_, planted) -> is_winner planted)
    |> List.map ~f:(fun (plain, planted) ->
        (Option.value_exn planted.window, paired_days plain planted))
  in
  assert_that winners (size_is 8);
  winners

let in_base (w : Winners.window) day =
  let base_start = Date.add_days w.start_date (-7 * w.kind.base_weeks) in
  Date.( >= ) day.date base_start && Date.( < ) day.date w.start_date

let in_start_week (w : Winners.window) day =
  Date.between day.date ~low:w.start_date ~high:(Date.add_days w.start_date 4)

let added day = day.return -. day.plain_return

let added_between days low high =
  List.filter days ~f:(fun day -> Date.between day.date ~low ~high)
  |> List.sum (module Float) ~f:added

(* --- Prices and volumes --------------------------------------------------- *)

let test_planted_drift_is_the_multiple _ =
  let errors ((w : Winners.window), days) =
    let total = Float.log w.kind.multiple in
    let jump = w.kind.start_log_jump in
    let even_week = (total -. jump) /. Float.of_int w.kind.advance_weeks in
    let start_week = Date.add_days w.start_date 4 in
    [
      added_between days w.start_date w.end_date -. total;
      added_between days w.start_date start_week -. (jump +. even_week);
    ]
  in
  assert_that
    (List.concat_map (paired_winners small) ~f:errors)
    (all_of [ size_is 16; each (float_equal ~epsilon:1e-6 0.0) ])

let test_nothing_moves_outside_base_and_advance _ =
  let outside ((w : Winners.window), days) =
    List.filter days ~f:(fun day ->
        (not (in_base w day))
        && not (Date.between day.date ~low:w.start_date ~high:w.end_date))
    |> List.map ~f:added
  in
  assert_that
    (List.concat_map (paired_winners small) ~f:outside)
    (each (float_equal ~epsilon:1e-6 0.0))

let test_half_date_is_the_first_past_half _ =
  let past_half ((w : Winners.window), days) =
    let half = Float.log w.kind.multiple /. 2.0 in
    let reached date =
      Float.(added_between days w.start_date date >= half - 1e-6)
    in
    (reached (Date.add_days w.half_date (-1)), reached w.half_date)
  in
  assert_that
    (List.map (paired_winners small) ~f:past_half)
    (each (equal_to (false, true)))

(* Own shocks alone, of constant variance: a plain return is [s - v / 2]. *)
let own_shocks_only =
  let volatility : Config.volatility =
    {
      market_annual = 1e-9;
      sector_annual = 0.0;
      own_annual_min = 0.4;
      own_annual_max = 0.4;
      garch_alpha = 0.0;
      garch_beta = 0.0;
    }
  in
  { small with volatility; index_annual_drift = 0.0 }

let own_variance = 0.4 *. 0.4 /. own_shocks_only.calendar.days_per_year
let own_shock day = day.plain_return +. (own_variance /. 2.0)

(* [error] is zero on every base day: four textbook winners, 200 days each. *)
let assert_base_days ~epsilon error =
  let base_errors (w, days) =
    List.filter days ~f:(in_base w) |> List.map ~f:error
  in
  assert_that
    (List.concat_map (paired_winners own_shocks_only) ~f:base_errors)
    (all_of [ size_is 800; each (float_equal ~epsilon 0.0) ])

(* A return in a base of factor f must be [f s - f^2 v / 2]. *)
let test_base_halves_own_volatility _ =
  assert_base_days ~epsilon:1e-6 (fun day ->
      day.return -. ((0.5 *. own_shock day) -. (0.25 *. own_variance /. 2.0)))

(* Log volume rises with the size of the shock, which a base halves. *)
let test_base_volume_follows_the_halved_shock _ =
  let sensitivity = own_shocks_only.volume.move_sensitivity in
  assert_base_days ~epsilon:1e-5 (fun day ->
      let ratio = Float.of_int day.volume /. Float.of_int day.plain_volume in
      let size = Float.abs (own_shock day) /. Float.sqrt own_variance in
      Float.log ratio +. (sensitivity *. 0.5 *. size))

(* Base days have their own test above. *)
let test_volume_rises_only_in_the_start_week _ =
  let wrong ((w : Winners.window), days) =
    List.filter days ~f:(fun day ->
        let factor =
          if in_start_week w day then w.kind.start_volume_factor else 1.0
        in
        let expected =
          Float.iround_nearest_exn (Float.of_int day.plain_volume *. factor)
        in
        (not (in_base w day)) && day.volume <> expected)
  in
  assert_that (List.concat_map (paired_winners small) ~f:wrong) is_empty

(* With funds and foreign indices written, and the extremes the run kit uses. *)
let test_other_series_are_unchanged _ =
  let full =
    {
      small with
      calendar = { small.calendar with continuous_extremes = true };
      context = { small.context with write_context_series = true };
    }
  in
  let bars config =
    generate_exn config |> List.map ~f:(fun (s : Market.series) -> s.bars)
  in
  let planted = generate_exn (Config.with_winners full) in
  let others =
    List.zip_exn planted (bars full)
    |> List.filter ~f:(fun (s, _) -> not (is_winner s))
  in
  assert_that
    (List.map others ~f:(fun (s, plain) ->
         List.equal Types.Daily_price.equal s.bars plain))
    (* The index, 11 funds, 3 foreign indices and six placebo stocks. *)
    (all_of [ size_is 21; each (equal_to true) ])

(* The seed decides which stocks win and when, so markets are independent. *)
let test_seed_moves_the_winners _ =
  let winners seed =
    generate_exn ~seed (Config.with_winners small) |> List.filter ~f:is_winner
  in
  let symbols = List.map ~f:(fun (s : Market.series) -> s.symbol) in
  let starts all =
    List.filter_map all ~f:(fun (s : Market.series) ->
        Option.map s.window ~f:(fun w -> w.start_date))
    |> List.sort ~compare:Date.compare
  in
  let a = winners 7 and b = winners 8 in
  assert_that [ a; b ] (each (size_is 8));
  assert_that (List.equal String.equal (symbols a) (symbols b)) (equal_to false);
  assert_that (List.equal Date.equal (starts a) (starts b)) (equal_to false)

(* --- Truth file ----------------------------------------------------------- *)

let test_truth_file_is_apart _ =
  let write config =
    let dir = Filename.concat (Filename_unix.temp_dir "winners" "") "m" in
    assert_that (Store.write ~dir config ~seed:7) is_ok;
    dir
  in
  let read dir name = In_channel.read_all (Filename.concat dir name) in
  let config = Config.with_winners small in
  let plain = write small and planted = write config in
  let rows =
    List.filter_map (generate_exn config) ~f:(fun s ->
        Option.map s.window ~f:(fun window ->
            Winners.truth_row ~symbol:s.symbol window ~bars:s.bars))
  in
  let lists = [ "universe.sexp"; "warehouse_universe.sexp"; "sectors.csv" ] in
  assert_that rows (size_is 14);
  assert_that
    (In_channel.read_lines (Filename.concat planted "planted.csv"))
    (equal_to (Winners.truth_header :: rows));
  assert_that
    (Sexp.load_sexp (Filename.concat planted "market_config.sexp"))
    (equal_to [%sexp { seed = (7 : int); config : Config.t }]);
  assert_that
    (Sys_unix.file_exists_exn (Filename.concat plain "planted.csv"))
    (equal_to false);
  assert_that
    (List.map lists ~f:(read planted))
    (equal_to (List.map lists ~f:(read plain)))

(* --- Config --------------------------------------------------------------- *)

let test_config_sexp _ =
  let on = Config.with_winners Config.default in
  assert_that
    (Sexp.to_string (Config.sexp_of_t Config.default)
    |> String.is_substring ~substring:"winners")
    (equal_to false);
  assert_that
    (Config.t_of_sexp (Config.sexp_of_t on))
    (equal_to (on : Config.t))

let test_validation_covers_the_winners _ =
  let on = Config.with_winners small in
  assert_that (Config.validate on) is_ok;
  assert_that (Config.validate (Config.with_winners Config.default)) is_ok;
  assert_that
    (List.map ~f:Config.validate
       [
         Config.with_trend on;
         { on with stocks = { on.stocks with count = 7 } };
         { on with calendar = { on.calendar with years = 12 } };
         {
           on with
           calendar =
             {
               on.calendar with
               start_date = Date.of_string "2013-01-01";
               years = 10;
             };
         };
       ])
    (each is_error)

let suite =
  "planted_market"
  >::: [
         "planted drift is the multiple" >:: test_planted_drift_is_the_multiple;
         "nothing moves outside base and advance"
         >:: test_nothing_moves_outside_base_and_advance;
         "half date is the first past half"
         >:: test_half_date_is_the_first_past_half;
         "base halves own volatility" >:: test_base_halves_own_volatility;
         "base volume follows the halved shock"
         >:: test_base_volume_follows_the_halved_shock;
         "volume rises only in the start week"
         >:: test_volume_rises_only_in_the_start_week;
         "other series are unchanged" >:: test_other_series_are_unchanged;
         "seed moves the winners" >:: test_seed_moves_the_winners;
         "truth file is apart" >:: test_truth_file_is_apart;
         "config sexp" >:: test_config_sexp;
         "validation covers the winners" >:: test_validation_covers_the_winners;
       ]

let () = run_test_tt_main suite
