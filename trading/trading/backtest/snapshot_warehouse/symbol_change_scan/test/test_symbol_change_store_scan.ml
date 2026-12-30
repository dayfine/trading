(* The scan over a temporary CSV store with synthetic prices. *)

open Core
open OUnit2
open Matchers
module C = Symbol_change_candidates
module Scan = Symbol_change_store_scan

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
         equal_to Symbol_change_detector.csv_header;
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

let test_unreadable_files_are_counted _ =
  with_store (fun data_dir ->
      let swap_rows path =
        match In_channel.read_lines path with
        | header :: a :: b :: rest ->
            Out_channel.write_lines path (header :: b :: a :: rest)
        | _ -> failwith "short file"
      in
      save ~data_dir "BADROW" other_bars;
      Out_channel.write_all
        (csv_path ~data_dir "BADROW")
        ~data:"date,open\nnot a row\n";
      save ~data_dir "UNSORTED" other_bars;
      swap_rows (csv_path ~data_dir "UNSORTED");
      assert_that
        (run ~data_dir [ "UNSORTED"; "OTHER"; "OLD"; "NEW"; "GONE"; "BADROW" ])
        (all_of
           [
             finds_the_rename;
             field (fun (r : Scan.result) -> r.symbols_read) (equal_to 3);
             field
               (fun (r : Scan.result) -> r.unreadable)
               (elements_are
                  [ equal_to "BADROW"; equal_to "GONE"; equal_to "UNSORTED" ]);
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

let suite =
  "symbol_change_store_scan"
  >::: [
         "finds a rename" >:: test_finds_a_rename;
         "unreadable files are counted" >:: test_unreadable_files_are_counted;
         "a missing ticker is not created"
         >:: test_a_missing_ticker_is_not_created;
         "store symbols" >:: test_store_symbols;
       ]

let () = run_test_tt_main suite
