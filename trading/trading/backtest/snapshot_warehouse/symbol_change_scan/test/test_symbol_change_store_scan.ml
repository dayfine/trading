(* The scan over a temporary CSV store with synthetic prices. *)

open Core
open OUnit2
open Matchers
module C = Symbol_change_candidates
module Scan = Symbol_change_store_scan
module Sc = Symbol_change_detector

let bar i close volume =
  Types.Daily_price.make
    ~date:(Date.add_days (Date.of_string "2020-01-01") i)
    ~open_price:close ~high_price:close ~low_price:close ~close_price:close
    ~volume ~adjusted_close:close ()

(* 120 closes that move 1.2 % to 2.2 % every day, never alike for two seeds. *)
let company seed =
  List.folding_map (List.range 0 120) ~init:10.0 ~f:(fun price i ->
      let size =
        0.012 +. (0.001 *. Float.of_int (((i * 7) + (seed * 5)) mod 11))
      in
      let next = price *. if i % 2 = 0 then 1.0 +. size else 1.0 -. size in
      (next, next))

let new_bars = List.mapi (company 0) ~f:(fun i close -> bar i close 1_000)
let other_bars = List.mapi (company 1) ~f:(fun i close -> bar i close 1_000)

(* NEW's company until day 60, then twelve placeholders. *)
let old_bars =
  let last = List.nth_exn (company 0) 59 in
  List.take new_bars 60 @ List.init 12 ~f:(fun i -> bar (60 + i) last 0)

let ok = function Ok v -> v | Error e -> failwith (Status.show e)

let save ~data_dir symbol bars =
  let storage = ok (Csv.Csv_storage.create ~data_dir symbol) in
  ok (Csv.Csv_storage.save storage ~override:true bars)

let csv_path ~data_dir symbol =
  Fpath.(
    to_string (Csv.Csv_storage.symbol_data_dir ~data_dir symbol / "data.csv"))

let with_store f =
  let dir = Filename_unix.temp_dir "symbol_change_scan" "" in
  Exn.protect
    ~f:(fun () ->
      let data_dir = Fpath.v dir in
      save ~data_dir "OLD" old_bars;
      save ~data_dir "NEW" new_bars;
      save ~data_dir "OTHER" other_bars;
      f data_dir)
    ~finally:(fun () ->
      ignore
        (Core_unix.system ("rm -rf " ^ Filename.quote dir)
          : Core_unix.Exit_or_signal.t))

let run ~data_dir symbols = Scan.run C.Config.default ~data_dir ~symbols

let finds_the_rename =
  field
    (fun (r : Scan.result) -> C.to_csv r.rows |> String.split_lines)
    (elements_are
       [
         equal_to Sc.csv_header;
         equal_to
           "OLD,2020-01-01,2020-03-01,2020-03-12,12,NEW,substitute,1.0000,59,1.0000,0,0.0000,1.0000,2020-04-29";
       ])

let test_finds_a_rename _ =
  with_store (fun data_dir ->
      assert_that
        (run ~data_dir (Scan.store_symbols ~data_dir))
        (all_of
           [
             finds_the_rename;
             field (fun (r : Scan.result) -> r.symbols_read) (equal_to 3);
             field (fun (r : Scan.result) -> r.unreadable) is_empty;
           ]))

let edit_rows change path =
  match In_channel.read_lines path with
  | header :: rows -> Out_channel.write_lines path (header :: change rows)
  | [] -> failwith "empty file"

let swap_rows =
  edit_rows (function a :: b :: rest -> b :: a :: rest | rows -> rows)

let repeat_row = edit_rows (function a :: rest -> a :: a :: rest | [] -> [])

(* A path that exists but cannot be read as a file, also not by root. *)
let make_directory path =
  Core_unix.unlink path;
  Core_unix.mkdir path

let test_unreadable_files_are_counted _ =
  let unreadable = [ "BADROW"; "GONE"; "NOTAFILE"; "REPEATED"; "UNSORTED" ] in
  with_store (fun data_dir ->
      save ~data_dir "BADROW" other_bars;
      Out_channel.write_all
        (csv_path ~data_dir "BADROW")
        ~data:"date,open\nnot a row\n";
      save ~data_dir "UNSORTED" other_bars;
      swap_rows (csv_path ~data_dir "UNSORTED");
      save ~data_dir "REPEATED" other_bars;
      repeat_row (csv_path ~data_dir "REPEATED");
      save ~data_dir "NOTAFILE" other_bars;
      make_directory (csv_path ~data_dir "NOTAFILE");
      assert_that
        (run ~data_dir ([ "OTHER"; "OLD"; "NEW" ] @ List.rev unreadable))
        (all_of
           [
             finds_the_rename;
             field (fun (r : Scan.result) -> r.symbols_read) (equal_to 3);
             field (fun (r : Scan.result) -> r.unreadable) (equal_to unreadable);
           ]))

(* What [f] writes to stderr. *)
let stderr_of f =
  let path = Filename_unix.temp_file "symbol_change_scan" ".stderr" in
  let saved = Core_unix.dup Core_unix.stderr in
  let file = Core_unix.openfile path ~mode:[ O_WRONLY; O_TRUNC ] in
  Core_unix.dup2 ~src:file ~dst:Core_unix.stderr ();
  Exn.protect ~f ~finally:(fun () ->
      Core_unix.dup2 ~src:saved ~dst:Core_unix.stderr ();
      List.iter [ saved; file ] ~f:(fun fd -> Core_unix.close fd));
  let text = In_channel.read_all path in
  Core_unix.unlink path;
  text

let test_an_unreadable_file_is_a_warning _ =
  with_store (fun data_dir ->
      assert_that
        (stderr_of (fun () ->
             ignore (run ~data_dir [ "GONE"; "NEW" ] : Scan.result))
        |> String.split_lines)
        (elements_are
           [
             field
               (String.is_prefix ~prefix:"WARN: skipping GONE: ")
               (equal_to true);
           ]))

let test_a_missing_ticker_is_not_created _ =
  with_store (fun data_dir ->
      let (_ : Scan.result) = run ~data_dir [ "GONE" ] in
      let dir = Csv.Csv_storage.symbol_data_dir ~data_dir "GONE" in
      assert_that
        (Sys_unix.file_exists_exn (Fpath.to_string dir))
        (equal_to false))

let test_store_symbols _ =
  with_store (fun data_dir ->
      let root = Fpath.to_string data_dir in
      Core_unix.mkdir_p (root ^/ "breadth" ^/ "x" ^/ "NOTATICKER");
      Core_unix.mkdir_p (root ^/ "E" ^/ "Y" ^/ "EMPTY");
      Out_channel.write_all (root ^/ "sectors.csv") ~data:"symbol\n";
      assert_that
        (Scan.store_symbols ~data_dir)
        (elements_are [ equal_to "NEW"; equal_to "OLD"; equal_to "OTHER" ]))

(* ---- which tickers, which settings -------------------------------------- *)

(* Per row: old ticker, change date, successor with its class. *)
let outcomes (r : Scan.result) =
  List.map r.rows ~f:(fun row ->
      ( row.change.symbol,
        Date.to_string row.change.change_date,
        Option.map row.finding ~f:(fun f -> (f.successor, f.classification)) ))

let renamed ?(old_ticker = "OLD") ?(changed = "2020-03-01") successor
    classification =
  equal_to (old_ticker, changed, Some (successor, classification))

let no_candidate = equal_to ("OLD", "2020-03-01", None)

let test_only_the_given_tickers_are_scanned _ =
  with_store (fun data_dir ->
      assert_that
        (List.map
           [ [ "OLD" ]; [ "NEW" ]; [ "OLD"; "NEW"; "OLD" ] ]
           ~f:(fun symbols ->
             let result = run ~data_dir symbols in
             (outcomes result, result.symbols_read)))
        (elements_are
           [
             pair (elements_are [ no_candidate ]) (equal_to 1);
             pair is_empty (equal_to 1);
             pair (elements_are [ renamed "NEW" Sc.Substitute ]) (equal_to 2);
           ]))

let test_the_config_reaches_every_pass _ =
  let config = C.Config.default in
  let with_detector detector = { config with detector } in
  let scan data_dir config =
    outcomes (Scan.run config ~data_dir ~symbols:[ "NEW"; "OLD" ])
  in
  with_store (fun data_dir ->
      assert_that
        (List.map ~f:(scan data_dir)
           [
             with_detector { config.detector with min_placeholder_rows = 13 };
             { config with min_key_matches = 13 };
             with_detector { config.detector with min_match = 1.1 };
           ])
        (elements_are
           [
             is_empty;
             elements_are [ no_candidate ];
             elements_are [ renamed "NEW" Sc.No_match ];
           ]))

(* ---- several changes and candidates ------------------------------------- *)

let days first last bars = List.sub bars ~pos:first ~len:(last - first)

let placeholders first bars =
  let last = (List.nth_exn bars (first - 1) : Types.Daily_price.t) in
  List.init 12 ~f:(fun i -> bar (first + i) last.close_price 0)

(* NEW's closes, 0.5 % higher every fifth day: close enough on the key days,
   but a worse match than NEW itself. *)
let near_new_bars =
  List.mapi (company 0) ~f:(fun i close ->
      bar i (if i % 5 = 0 then close *. 1.005 else close) 1_000)

(* AAA carries NEW's company until day 60 and OTHER's from day 72 to day 108.
   BBB carries NEW's until day 40. ALMOST comes before NEW by name. *)
let test_several_changes_and_candidates _ =
  with_store (fun data_dir ->
      save ~data_dir "AAA"
        (days 0 60 new_bars @ placeholders 60 new_bars @ days 72 108 other_bars
        @ placeholders 108 other_bars);
      save ~data_dir "BBB" (days 0 40 new_bars @ placeholders 40 new_bars);
      save ~data_dir "ALMOST" near_new_bars;
      assert_that
        (outcomes (run ~data_dir [ "AAA"; "ALMOST"; "BBB"; "NEW"; "OTHER" ]))
        (elements_are
           [
             renamed ~old_ticker:"AAA" "NEW" Sc.Substitute;
             renamed ~old_ticker:"AAA" ~changed:"2020-04-18" "OTHER"
               Sc.Substitute;
             renamed ~old_ticker:"BBB" ~changed:"2020-02-10" "NEW" Sc.Substitute;
           ]))

(* One more old ticker than the scan holds in memory at once. *)
let test_more_old_tickers_than_one_batch _ =
  let olds = List.init 201 ~f:(sprintf "R%03d") in
  let bars = days 0 14 new_bars @ placeholders 14 new_bars in
  with_store (fun data_dir ->
      List.iter olds ~f:(fun symbol -> save ~data_dir symbol bars);
      assert_that
        (outcomes (run ~data_dir ("NEW" :: olds)))
        (elements_are
           (List.map olds ~f:(fun old_ticker ->
                renamed ~old_ticker ~changed:"2020-01-15" "NEW" Sc.Substitute))))

let suite =
  "symbol_change_store_scan"
  >::: [
         "finds a rename" >:: test_finds_a_rename;
         "unreadable files are counted" >:: test_unreadable_files_are_counted;
         "an unreadable file is a warning"
         >:: test_an_unreadable_file_is_a_warning;
         "only the given tickers are scanned"
         >:: test_only_the_given_tickers_are_scanned;
         "the config reaches every pass" >:: test_the_config_reaches_every_pass;
         "several changes and candidates"
         >:: test_several_changes_and_candidates;
         "more old tickers than one batch"
         >:: test_more_old_tickers_than_one_batch;
         "a missing ticker is not created"
         >:: test_a_missing_ticker_is_not_created;
         "store symbols" >:: test_store_symbols;
       ]

let () = run_test_tt_main suite
