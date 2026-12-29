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
  assert_that
    (Market.generate config ~seed ~f:(fun s -> all := s :: !all))
    is_ok;
  List.rev !all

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

let write_exn () =
  let dir = Filename.concat (Filename_unix.temp_dir "fair_market" "") "m" in
  assert_that (Store.write ~dir config ~seed:7) is_ok;
  dir

(* The market gate reads these two files. *)
let test_advance_decline_files _ =
  let dir = write_exn () in
  let closes =
    List.map (Store.of_series (generate_exn ~seed:7)).stocks ~f:(fun s ->
        s.closes)
  in
  let expected count =
    List.mapi (Market.weekdays config.calendar) ~f:(fun day date ->
        sprintf "%s, %d"
          (Date.to_string_iso8601_basic date)
          (count (Store.breadth ~closes ~day)))
    |> List.tl_exn
  in
  let lines name = In_channel.read_lines (Filename.concat dir name) in
  assert_that
    (lines "breadth/synthetic_advn.csv")
    (equal_to (expected (fun d -> d.advances)));
  assert_that
    (lines "breadth/synthetic_decln.csv")
    (equal_to (expected (fun d -> d.declines)))

(* Every file but the CSV store's manifests, which hold the time of writing. *)
let rec market_files dir =
  Sys_unix.ls_dir dir
  |> List.concat_map ~f:(fun name ->
      let path = Filename.concat dir name in
      if Sys_unix.is_directory_exn path then market_files path
      else if String.equal name "manifest.sexp" then []
      else [ path ])

(* One digest over every file's path and content. *)
let market_digest config =
  let dir = Filename.concat (Filename_unix.temp_dir "fair_market" "") "m" in
  assert_that (Store.write ~dir config ~seed:7) is_ok;
  market_files dir
  |> List.map ~f:(fun path ->
      let name = String.chop_prefix_exn path ~prefix:(dir ^ "/") in
      (name, In_channel.read_all path))
  |> List.sort ~compare:(fun (a, _) (b, _) -> String.compare a b)
  |> List.concat_map ~f:(fun (name, text) -> [ name; "\n"; text ])
  |> String.concat |> Stdlib.Digest.string |> Stdlib.Digest.to_hex

(* Captured from the generator at 6956f0eca, before the index drift and the
   planted winners existed. A change here means that old seeds no longer rebuild
   the markets already reported on. *)
let test_old_markets_are_unchanged _ =
  let trending = Config.with_trend config in
  let trending =
    {
      trending with
      calendar = { trending.calendar with continuous_extremes = true };
    }
  in
  assert_that
    (List.map [ config; trending ] ~f:market_digest)
    (elements_are
       [
         equal_to "1fc4ee1210772599e8f40d97ab25ad5c";
         equal_to "4c3ee7a1e230ee2f6b695644a47c711e";
       ])

let stock_file dir = Filename.concat dir "N/2/NT0002/data.csv"

let test_short_series_is_refused _ =
  let dir = write_exn () in
  let lines = In_channel.read_lines (stock_file dir) in
  Out_channel.write_lines (stock_file dir) (List.drop_last_exn lines);
  assert_that (Store.load ~dir) is_error

let test_missing_series_is_refused _ =
  let dir = write_exn () in
  Sys_unix.remove (stock_file dir);
  assert_that (Store.load ~dir) is_error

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
         "old markets are unchanged" >:: test_old_markets_are_unchanged;
         "advance and decline files" >:: test_advance_decline_files;
         "short series is refused" >:: test_short_series_is_refused;
         "missing series is refused" >:: test_missing_series_is_refused;
         "breadth by hand" >:: test_breadth_by_hand;
       ]

let () = run_test_tt_main suite
