open OUnit2
open Core
open Matchers
open Status_matchers
module Snapshot_schema = Data_panel_snapshot.Snapshot_schema
module Snapshot = Data_panel_snapshot.Snapshot
module Snapshot_format = Data_panel_snapshot.Snapshot_format
module Snapshot_columnar = Data_panel_snapshot.Snapshot_columnar

let _tmp_path () =
  Filename_unix.temp_file ~in_dir:"/tmp" "snapshot_columnar_test_" ".snapc"

(* Distinct per-row, per-field values that include negatives and NaN so the
   round-trip exercises bit-identity, not just ordinary float equality. The
   field at index [date_seed mod n_fields] is forced to NaN. *)
let _values_for ~date_seed n =
  Array.init n ~f:(fun i ->
      if i = date_seed mod n then Float.nan
      else Float.of_int ((date_seed * 100) + i) +. (0.5 *. Float.of_int (i - 3)))

let _make_row ~symbol ~date_seed =
  let n = Snapshot_schema.n_fields Snapshot_schema.default in
  let date = Date.add_days (Date.of_string "2024-01-01") date_seed in
  match
    Snapshot.create ~schema:Snapshot_schema.default ~symbol ~date
      ~values:(_values_for ~date_seed n)
  with
  | Ok s -> s
  | Error err -> failwith (Status.show err)

(* ~50 rows for one symbol, deliberately built out of date order so [write]'s
   sort is exercised. *)
let _sample_rows ?(symbol = "AAPL") () =
  let seeds = List.init 50 ~f:(fun i -> ((i * 7) + 3) mod 90) in
  let seeds = List.dedup_and_sort seeds ~compare:Int.compare in
  (* Re-shuffle so input is NOT sorted. *)
  let seeds = List.rev seeds @ [ List.hd_exn seeds ] in
  let seeds = List.dedup_and_sort seeds ~compare:Int.compare |> List.rev in
  List.map seeds ~f:(fun s -> _make_row ~symbol ~date_seed:s)

(* Bit-pattern of every cell, row by row — NaN compares equal here (same bits),
   which ordinary float equality would not give. *)
let _bits_of_rows rows =
  List.map rows ~f:(fun (s : Snapshot.t) ->
      Array.to_list s.values |> List.map ~f:Int64.bits_of_float)

let _dates_of_rows rows =
  List.map rows ~f:(fun (s : Snapshot.t) -> Date.to_string s.date)

let _write_then_read path rows =
  Result.bind (Snapshot_columnar.write ~path rows) ~f:(fun () ->
      Snapshot_columnar.with_reader ~path ~f:Snapshot_columnar.read_all)

(* ----- 1. round-trip bit-identical ----- *)

let test_round_trip_bit_identical _ =
  let path = _tmp_path () in
  let rows = _sample_rows () in
  let sorted =
    List.sort rows ~compare:(fun (a : Snapshot.t) b ->
        Date.compare a.date b.date)
  in
  assert_that
    (_write_then_read path rows)
    (is_ok_and_holds
       (all_of
          [
            field _bits_of_rows (equal_to (_bits_of_rows sorted));
            field _dates_of_rows (equal_to (_dates_of_rows sorted));
            each (field (fun (s : Snapshot.t) -> s.symbol) (equal_to "AAPL"));
            each
              (field
                 (fun (s : Snapshot.t) -> s.schema.schema_hash)
                 (equal_to Snapshot_schema.default.schema_hash));
          ]))

(* ----- 2. read_range subset ----- *)

let _sorted_sample () =
  _sample_rows ()
  |> List.sort ~compare:(fun (a : Snapshot.t) b -> Date.compare a.date b.date)

let test_read_range_subset _ =
  let path = _tmp_path () in
  let rows = _sample_rows () in
  let sorted = _sorted_sample () in
  let from = (List.nth_exn sorted 10).date in
  let until = (List.nth_exn sorted 20).date in
  let expected =
    List.filter sorted ~f:(fun (s : Snapshot.t) ->
        Date.( >= ) s.date from && Date.( <= ) s.date until)
  in
  let read () =
    Result.bind (Snapshot_columnar.write ~path rows) ~f:(fun () ->
        Snapshot_columnar.with_reader ~path ~f:(fun r ->
            Snapshot_columnar.read_range r ~from ~until))
  in
  assert_that (read ())
    (is_ok_and_holds
       (all_of
          [
            field _bits_of_rows (equal_to (_bits_of_rows expected));
            field _dates_of_rows (equal_to (_dates_of_rows expected));
          ]))

(* ----- 3. empty / boundary ranges ----- *)

let _range_dates path rows ~from ~until =
  Result.bind (Snapshot_columnar.write ~path rows) ~f:(fun () ->
      Snapshot_columnar.with_reader ~path ~f:(fun r ->
          Result.map
            (Snapshot_columnar.read_range r ~from ~until)
            ~f:_dates_of_rows))

let test_range_until_before_from _ =
  let path = _tmp_path () in
  let sorted = _sorted_sample () in
  let from = (List.nth_exn sorted 20).date in
  let until = (List.nth_exn sorted 10).date in
  assert_that
    (_range_dates path (_sample_rows ()) ~from ~until)
    (is_ok_and_holds is_empty)

let test_range_entirely_before _ =
  let path = _tmp_path () in
  let sorted = _sorted_sample () in
  let first = (List.hd_exn sorted).date in
  let from = Date.add_days first (-100) in
  let until = Date.add_days first (-1) in
  assert_that
    (_range_dates path (_sample_rows ()) ~from ~until)
    (is_ok_and_holds is_empty)

let test_range_entirely_after _ =
  let path = _tmp_path () in
  let sorted = _sorted_sample () in
  let last = (List.last_exn sorted).date in
  let from = Date.add_days last 1 in
  let until = Date.add_days last 100 in
  assert_that
    (_range_dates path (_sample_rows ()) ~from ~until)
    (is_ok_and_holds is_empty)

let test_range_exact_endpoints_returns_all _ =
  let path = _tmp_path () in
  let sorted = _sorted_sample () in
  let from = (List.hd_exn sorted).date in
  let until = (List.last_exn sorted).date in
  assert_that
    (_range_dates path (_sample_rows ()) ~from ~until)
    (is_ok_and_holds (equal_to (_dates_of_rows sorted)))

(* ----- 4. single-symbol & single-schema validation ----- *)

let test_write_rejects_mixed_symbols _ =
  let path = _tmp_path () in
  let rows =
    [
      _make_row ~symbol:"AAPL" ~date_seed:0;
      _make_row ~symbol:"MSFT" ~date_seed:1;
    ]
  in
  assert_that
    (Snapshot_columnar.write ~path rows)
    (is_error_with Status.Invalid_argument)

let test_write_rejects_mixed_schemas _ =
  let path = _tmp_path () in
  let other_schema =
    Snapshot_schema.create ~fields:[ Snapshot_schema.EMA_50 ]
  in
  let other_row =
    match
      Snapshot.create ~schema:other_schema ~symbol:"AAPL"
        ~date:(Date.of_string "2024-02-01")
        ~values:[| 1.0 |]
    with
    | Ok s -> s
    | Error err -> failwith (Status.show err)
  in
  let rows = [ _make_row ~symbol:"AAPL" ~date_seed:0; other_row ] in
  assert_that
    (Snapshot_columnar.write ~path rows)
    (is_error_with Status.Invalid_argument)

(* ----- 5. schema-hash gate ----- *)

let test_schema_hash_skew_detected _ =
  let path = _tmp_path () in
  let other_schema =
    Snapshot_schema.create ~fields:[ Snapshot_schema.EMA_50 ]
  in
  let read () =
    Result.bind
      (Snapshot_columnar.write ~path (_sample_rows ()))
      ~f:(fun () ->
        Snapshot_columnar.read_with_expected_schema ~path ~expected:other_schema)
  in
  assert_that (read ()) (is_error_with Status.Failed_precondition)

let test_schema_hash_match_succeeds _ =
  let path = _tmp_path () in
  let read () =
    Result.bind
      (Snapshot_columnar.write ~path (_sample_rows ()))
      ~f:(fun () ->
        Snapshot_columnar.read_with_expected_schema ~path
          ~expected:Snapshot_schema.default)
  in
  assert_that (read ())
    (is_ok_and_holds (size_is (List.length (_sorted_sample ()))))

(* ----- 6. bad magic (a v1 file) ----- *)

let test_bad_magic_rejected _ =
  let path = _tmp_path () in
  let v1_row =
    _make_row ~symbol:"AAPL" ~date_seed:0 |> fun (s : Snapshot.t) -> s
  in
  let open_v1 () =
    Result.bind (Snapshot_format.write ~path [ v1_row ]) ~f:(fun () ->
        Snapshot_columnar.with_reader ~path ~f:Snapshot_columnar.read_all)
  in
  assert_that (open_v1 ()) (is_error_with Status.Internal)

(* ----- 7. empty list ----- *)

let test_empty_list_round_trip _ =
  let path = _tmp_path () in
  assert_that (_write_then_read path []) (is_ok_and_holds is_empty)

(* ----- map-once regression: many sequential read_range on one reader ----- *)

(* The reader maps all columns once at [open_reader]; [read_range] slices the
   held views. This guards that change: one opened reader must serve many
   sequential [read_range] calls, each returning the correct subset, with no
   per-call re-mapping and no cross-call state corruption. We issue one
   single-day [read_range] per row and check every result against the rows
   sharing that date. *)
let test_reader_serves_many_sequential_read_ranges _ =
  let path = _tmp_path () in
  let sorted = _sorted_sample () in
  let n = List.length sorted in
  let expected_at i =
    let d = (List.nth_exn sorted i).date in
    _dates_of_rows
      (List.filter sorted ~f:(fun (s : Snapshot.t) -> Date.equal s.date d))
  in
  let read_each_day () =
    Result.bind
      (Snapshot_columnar.write ~path (_sample_rows ()))
      ~f:(fun () ->
        Snapshot_columnar.with_reader ~path ~f:(fun r ->
            Result.all
              (List.init n ~f:(fun i ->
                   let d = (List.nth_exn sorted i).date in
                   Result.map
                     (Snapshot_columnar.read_range r ~from:d ~until:d)
                     ~f:_dates_of_rows))))
  in
  assert_that (read_each_day ())
    (is_ok_and_holds
       (elements_are (List.init n ~f:(fun i -> equal_to (expected_at i)))))

(* ----- header accessors ----- *)

let test_header_accessors _ =
  let path = _tmp_path () in
  let sorted = _sorted_sample () in
  let read () =
    Result.bind
      (Snapshot_columnar.write ~path (_sample_rows ()))
      ~f:(fun () ->
        Snapshot_columnar.with_reader ~path ~f:(fun r ->
            Ok
              ( Snapshot_columnar.symbol r,
                Snapshot_columnar.schema_hash r,
                Snapshot_columnar.n_rows r )))
  in
  assert_that (read ())
    (is_ok_and_holds
       (equal_to
          ("AAPL", Snapshot_schema.default.schema_hash, List.length sorted)))

(* ----- date <-> int round-trip ----- *)

let test_date_round_trips_through_epoch_days _ =
  let path = _tmp_path () in
  (* A spread of dates including a leap day and a far-future date. *)
  let dates =
    [ "2024-02-29"; "1970-01-01"; "2099-12-31"; "2001-09-11" ]
    |> List.map ~f:Date.of_string
  in
  let n = Snapshot_schema.n_fields Snapshot_schema.default in
  let rows =
    List.mapi dates ~f:(fun i date ->
        match
          Snapshot.create ~schema:Snapshot_schema.default ~symbol:"AAPL" ~date
            ~values:(_values_for ~date_seed:i n)
        with
        | Ok s -> s
        | Error err -> failwith (Status.show err))
  in
  let sorted =
    List.sort rows ~compare:(fun (a : Snapshot.t) b ->
        Date.compare a.date b.date)
  in
  assert_that
    (_write_then_read path rows)
    (is_ok_and_holds (field _dates_of_rows (equal_to (_dates_of_rows sorted))))

(* ----- column-offset math: every (row, col) cell read back exactly ----- *)

(* Guards the [cols_off + (col * n_rows + i) * float64_bytes] offset arithmetic
   in the single-mmap reader: an off-by-one in the [col * n_rows] stride would
   read a neighbouring column's cell. We write rows whose cell at (row [i],
   field [c]) is the distinct value [i * 1000 + c], [read_all], and assert each
   cell equals exactly that. Crosses many columns and rows so a transposed or
   shifted stride is caught. *)
let test_read_all_reads_every_column_at_correct_offset _ =
  let path = _tmp_path () in
  let n_fields = Snapshot_schema.n_fields Snapshot_schema.default in
  let n_rows = 30 in
  let make_row i =
    let date = Date.add_days (Date.of_string "2024-01-01") i in
    let values =
      Array.init n_fields ~f:(fun c -> Float.of_int ((i * 1000) + c))
    in
    match
      Snapshot.create ~schema:Snapshot_schema.default ~symbol:"AAPL" ~date
        ~values
    with
    | Ok s -> s
    | Error err -> failwith (Status.show err)
  in
  let rows = List.init n_rows ~f:make_row in
  (* Expected bit pattern, row by row — the writer sorts by date, but the seeds
     are already ascending so the order is preserved. *)
  let expected_bits =
    List.init n_rows ~f:(fun i ->
        List.init n_fields ~f:(fun c ->
            Int64.bits_of_float (Float.of_int ((i * 1000) + c))))
  in
  assert_that
    (_write_then_read path rows)
    (is_ok_and_holds (field _bits_of_rows (equal_to expected_bits)))

(* ----- column read: same cells as the full-row read ----- *)

let _cell_bits (date, v) = (Date.to_string date, Int64.bits_of_float v)

let _column_of_rows rows ~col =
  List.map rows ~f:(fun (s : Snapshot.t) -> _cell_bits (s.date, s.values.(col)))

(* (via the column read, via full rows) for every column over one range. *)
let _both_reads reader (from, until) =
  Result.bind (Snapshot_columnar.read_range reader ~from ~until) ~f:(fun rows ->
      List.init (Snapshot_schema.n_fields Snapshot_schema.default)
        ~f:(fun col ->
          Snapshot_columnar.read_column_range reader ~col ~from ~until
          |> Result.map ~f:(fun cells ->
              (List.map cells ~f:_cell_bits, _column_of_rows rows ~col)))
      |> Result.all)

let _with_sample_reader f =
  let path = _tmp_path () in
  Result.bind
    (Snapshot_columnar.write ~path (_sample_rows ()))
    ~f:(fun () -> Snapshot_columnar.with_reader ~path ~f)

let test_column_range_matches_full_rows _ =
  let d = Date.of_string in
  let ranges =
    [
      (d "2024-01-01", d "2024-12-31");
      (d "2024-01-20", d "2024-02-10");
      (d "2024-02-10", d "2024-01-20");
      (d "2020-01-01", d "2020-12-31");
    ]
  in
  assert_that
    (_with_sample_reader (fun reader ->
         List.map ranges ~f:(_both_reads reader) |> Result.all))
    (is_ok_and_holds
       (each
          (each
             (field
                (fun (cells, from_rows) ->
                  List.equal
                    (Tuple2.equal ~eq1:String.equal ~eq2:Int64.equal)
                    cells from_rows)
                (equal_to true)))))

let test_column_range_reads_the_asked_column _ =
  let date = Date.of_string "2024-01-04" in
  assert_that
    (_with_sample_reader (fun reader ->
         Snapshot_columnar.read_column_range reader ~col:5 ~from:date
           ~until:date))
    (is_ok_and_holds
       (elements_are [ equal_to ((date, 306.0) : Date.t * float) ]))

let test_column_range_rejects_unknown_column _ =
  let date = Date.of_string "2024-01-04" in
  let read col =
    _with_sample_reader (fun reader ->
        Snapshot_columnar.read_column_range reader ~col ~from:date ~until:date)
  in
  assert_that
    (List.map [ -1; Snapshot_schema.n_fields Snapshot_schema.default ] ~f:read)
    (each (is_error_with Status.Invalid_argument))

let suite =
  "Snapshot_columnar tests"
  >::: [
         "round trip bit identical" >:: test_round_trip_bit_identical;
         "read range subset" >:: test_read_range_subset;
         "range until before from" >:: test_range_until_before_from;
         "range entirely before" >:: test_range_entirely_before;
         "range entirely after" >:: test_range_entirely_after;
         "range exact endpoints returns all"
         >:: test_range_exact_endpoints_returns_all;
         "write rejects mixed symbols" >:: test_write_rejects_mixed_symbols;
         "write rejects mixed schemas" >:: test_write_rejects_mixed_schemas;
         "schema hash skew detected" >:: test_schema_hash_skew_detected;
         "schema hash match succeeds" >:: test_schema_hash_match_succeeds;
         "bad magic rejected" >:: test_bad_magic_rejected;
         "empty list round trip" >:: test_empty_list_round_trip;
         "reader serves many sequential read_ranges"
         >:: test_reader_serves_many_sequential_read_ranges;
         "header accessors" >:: test_header_accessors;
         "date round trips through epoch days"
         >:: test_date_round_trips_through_epoch_days;
         "read_all reads every column at correct offset"
         >:: test_read_all_reads_every_column_at_correct_offset;
         "column range matches full rows"
         >:: test_column_range_matches_full_rows;
         "column range reads the asked column"
         >:: test_column_range_reads_the_asked_column;
         "column range rejects unknown column"
         >:: test_column_range_rejects_unknown_column;
       ]

let () = run_test_tt_main suite
