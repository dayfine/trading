open Core
open OUnit2
open Matchers
open Status_matchers
module Config = Synthetic.Fair_market_config
module Market = Synthetic.Fair_market
module Store = Synthetic.Fair_market_store

let config : Config.t =
  let base = Config.default in
  {
    base with
    calendar = { base.calendar with years = 1; intraday_steps = 8 };
    stocks = { base.stocks with count = 5 };
  }

let generate_exn ~seed =
  let all = ref [] in
  match Market.generate config ~seed ~f:(fun s -> all := s :: !all) with
  | Ok () -> List.rev !all
  | Error status -> failwith (Status.show status)

let test_write_then_load _ =
  let root = Filename_unix.temp_dir "fair_market" "" in
  let dir = Filename.concat root "market" in
  assert_that (Store.write ~dir config ~seed:7) is_ok;
  assert_that (Store.load ~dir)
    (is_ok_and_holds
       (equal_to (Store.of_series (generate_exn ~seed:7) : Store.market)));
  assert_that (Store.write ~dir config ~seed:8) is_error;
  let lines name = In_channel.read_lines (Filename.concat dir name) in
  assert_that
    (List.map
       [
         "sectors.csv";
         "breadth/synthetic_advn.csv";
         "breadth/synthetic_decln.csv";
         "breadth/synthetic_breadth_daily.csv";
       ] ~f:(fun name -> List.length (lines name)))
    (* 261 days: changes start on day 2, the 150-day average on day 150. *)
    (elements_are [ equal_to 6; equal_to 260; equal_to 260; equal_to 113 ]);
  assert_that
    (List.map [ "universe.sexp"; "warehouse_universe.sexp" ] ~f:(fun name ->
         String.substr_index_all
           (String.concat (lines name))
           ~may_overlap:false ~pattern:"(symbol "
         |> List.length))
    (* 5 stocks; plus the index, 11 funds and 3 foreign indices. *)
    (elements_are [ equal_to 5; equal_to 20 ])

let test_breadth_by_hand _ =
  let series f = Array.init 151 ~f:(fun day -> f (Float.of_int day)) in
  let rising = series (fun d -> 10.0 +. d) in
  let falling = series (fun d -> 500.0 -. d) in
  let spike = series (fun d -> if Float.(d = 0.0) then 90.0 else 50.0) in
  let closes = [ rising; falling; spike ] in
  assert_that
    (List.map [ 0; 1; 150 ] ~f:(fun day -> Store.breadth ~closes ~day))
    (elements_are
       [
         equal_to
           ({
              counted = 0;
              above_average = 0;
              new_highs = 0;
              new_lows = 0;
              advances = 0;
              declines = 0;
            }
             : Store.breadth_day);
         equal_to
           ({
              counted = 0;
              above_average = 0;
              new_highs = 0;
              new_lows = 0;
              advances = 1;
              declines = 2;
            }
             : Store.breadth_day);
         equal_to
           ({
              counted = 3;
              above_average = 1;
              new_highs = 1;
              new_lows = 2;
              advances = 1;
              declines = 1;
            }
             : Store.breadth_day);
       ])

let suite =
  "fair_market_store"
  >::: [
         "write then load" >:: test_write_then_load;
         "breadth by hand" >:: test_breadth_by_hand;
       ]

let () = run_test_tt_main suite
