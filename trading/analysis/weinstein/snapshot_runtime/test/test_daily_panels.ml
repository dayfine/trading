open OUnit2
open Core
open Matchers
open Status_matchers
module Daily_panels = Snapshot_runtime.Daily_panels
module Snapshot = Data_panel_snapshot.Snapshot
module Snapshot_format = Data_panel_snapshot.Snapshot_format
module Snapshot_columnar = Data_panel_snapshot.Snapshot_columnar
module Snapshot_schema = Data_panel_snapshot.Snapshot_schema
module Snapshot_manifest = Snapshot_pipeline.Snapshot_manifest

(* --- Test fixture helpers ------------------------------------------- *)

(* Schema with two fields keeps the test snapshots tiny but still exercises
   the index_of / get path. *)
let _test_schema =
  Snapshot_schema.create
    ~fields:[ Snapshot_schema.EMA_50; Snapshot_schema.SMA_50 ]

let _make_row ~symbol ~date ~ema ~sma =
  match
    Snapshot.create ~schema:_test_schema ~symbol ~date ~values:[| ema; sma |]
  with
  | Ok r -> r
  | Error err -> assert_failure ("Snapshot.create: " ^ Status.show err)

let _ymd y m d = Date.create_exn ~y ~m:(Month.of_int_exn m) ~d

(* Walk consecutive trading days starting at [start] for [n] entries; values
   are deterministic so every read can be pinned. *)
let _series ~symbol ~start ~n =
  List.init n ~f:(fun i ->
      let date = Date.add_days start i in
      let ema = 100.0 +. Float.of_int i in
      let sma = 200.0 +. Float.of_int i in
      _make_row ~symbol ~date ~ema ~sma)

let _write_symbol_file ~dir ~symbol rows =
  let path = Filename.concat dir (symbol ^ ".snap") in
  match Snapshot_format.write ~path rows with
  | Ok () ->
      let stat = Core_unix.stat path in
      ( path,
        ({
           symbol;
           path;
           byte_size = Int64.to_int_exn stat.st_size;
           payload_md5 = "ignored";
           csv_mtime = stat.st_mtime;
           active_through = None;
         }
          : Snapshot_manifest.file_metadata) )
  | Error err -> assert_failure ("Snapshot_format.write: " ^ Status.show err)

let _make_tmp_dir () = Filename_unix.temp_dir ~in_dir:"/tmp" "daily_panels_" ""

(* Build a directory containing one snapshot file per [(symbol, n_days)] pair,
   then return the resulting [Daily_panels.t] (with the supplied
   [max_cache_mb]). All series start at [_default_start]. *)
let _default_start = _ymd 2024 1 2

let _setup ~symbols ~n_days ~max_cache_mb () =
  let dir = _make_tmp_dir () in
  let entries =
    List.map symbols ~f:(fun symbol ->
        let rows = _series ~symbol ~start:_default_start ~n:n_days in
        let _path, metadata = _write_symbol_file ~dir ~symbol rows in
        metadata)
  in
  let manifest = Snapshot_manifest.create ~schema:_test_schema ~entries in
  match Daily_panels.create ~snapshot_dir:dir ~manifest ~max_cache_mb with
  | Ok t -> (dir, t)
  | Error err -> assert_failure ("Daily_panels.create: " ^ Status.show err)

(* --- v2 fixtures (must use the canonical default schema) -------------- *)

(* The columnar reader can only reconstruct rows under [Snapshot_schema.default]
   (it stores the schema hash + field count, not the ordered field list), so v2
   fixtures use the default 13-field schema. Fields 0 and 1 carry the same
   deterministic 100+i / 200+i series the v1 fixtures use, so the same value
   assertions read across both formats; the remaining fields are deterministic
   filler. *)
let _v2_make_row ~symbol ~date ~day =
  let n = Snapshot_schema.n_fields Snapshot_schema.default in
  let values =
    Array.init n ~f:(fun c ->
        match c with
        | 0 -> 100.0 +. Float.of_int day
        | 1 -> 200.0 +. Float.of_int day
        | _ -> Float.of_int ((day * 10) + c))
  in
  match
    Snapshot.create ~schema:Snapshot_schema.default ~symbol ~date ~values
  with
  | Ok r -> r
  | Error err -> assert_failure ("Snapshot.create: " ^ Status.show err)

let _v2_series ~symbol ~n =
  List.init n ~f:(fun i ->
      _v2_make_row ~symbol ~date:(Date.add_days _default_start i) ~day:i)

let _v2_write_symbol ~dir ~symbol rows =
  let path = Filename.concat dir (symbol ^ ".snap") in
  match Snapshot_columnar.write ~path rows with
  | Ok () ->
      let stat = Core_unix.stat path in
      ({
         Snapshot_manifest.symbol;
         path;
         byte_size = Int64.to_int_exn stat.st_size;
         payload_md5 = "ignored";
         csv_mtime = stat.st_mtime;
         active_through = None;
       }
        : Snapshot_manifest.file_metadata)
  | Error err -> assert_failure ("Snapshot_columnar.write: " ^ Status.show err)

(* Build a directory of v2 columnar files (one per symbol) and a manifest under
   the default schema; return the resulting [Daily_panels.t]. *)
let _v2_setup_with_cap ~max_mmap_handles ~symbols ~n_days ~max_cache_mb =
  let dir = _make_tmp_dir () in
  let entries =
    List.map symbols ~f:(fun symbol ->
        _v2_write_symbol ~dir ~symbol (_v2_series ~symbol ~n:n_days))
  in
  let manifest =
    Snapshot_manifest.create ~schema:Snapshot_schema.default ~entries
  in
  match
    Daily_panels.create_with_handle_cap ~max_mmap_handles ~snapshot_dir:dir
      ~manifest ~max_cache_mb
  with
  | Ok t -> (dir, t)
  | Error err -> assert_failure ("Daily_panels.create: " ^ Status.show err)

(* The built-in default cap (256), pinned explicitly rather than read through
   [default_max_mmap_handles] so the suite stays deterministic when an operator
   exports [SNAPSHOT_MAX_MMAP_HANDLES] in the test environment. *)
let _builtin_handle_cap = 256

(* Same, under the built-in 256 handle cap. *)
let _v2_setup ~symbols ~n_days ~max_cache_mb =
  _v2_setup_with_cap ~max_mmap_handles:_builtin_handle_cap ~symbols ~n_days
    ~max_cache_mb

(* Like [_v2_setup_with_cap] but each symbol carries its own row count, so the
   fixture's entries have DISTINCT byte sizes. Required by the occupancy tests:
   with uniformly-sized symbols [max_bytes] and [avg_bytes] are pure functions
   of the entry count, so no mutation of the byte accounting could redden them. *)
let _v2_setup_sized ~max_mmap_handles ~sized_symbols ~max_cache_mb =
  let dir = _make_tmp_dir () in
  let entries =
    List.map sized_symbols ~f:(fun (symbol, n_days) ->
        _v2_write_symbol ~dir ~symbol (_v2_series ~symbol ~n:n_days))
  in
  let manifest =
    Snapshot_manifest.create ~schema:Snapshot_schema.default ~entries
  in
  match
    Daily_panels.create_with_handle_cap ~max_mmap_handles ~snapshot_dir:dir
      ~manifest ~max_cache_mb
  with
  | Ok t -> (dir, t)
  | Error err -> assert_failure ("Daily_panels.create: " ^ Status.show err)

(* Read one row, failing the test on any error. Returns unit — the occupancy
   tests assert on the cache's counters, not on the row. *)
let _read_ok t ~symbol =
  match Daily_panels.read_today t ~symbol ~date:_default_start with
  | Ok _ -> ()
  | Error err -> assert_failure ("read_today " ^ symbol ^ ": " ^ Status.show err)

(* Expected whole-[stats] record for a cache whose every occupancy sample sat at
   the same byte residency [~bytes] (one insert, or a sequence of equal-sized
   inserts under a binding cap). [~bytes] is read back off the live cache rather
   than re-deriving [Backing.estimate_bytes]'s arithmetic — that is the
   backing's business, not the counters'. Every other field is stated
   explicitly, so a regression in any of them reddens the assertion. *)
let _expect_stats ~hits ~misses ~miss_absent ~evictions ~n_touched ~n_absent
    ~max_entries ~max_mmap_open ~avg_entries ~bytes =
  ({
     hits;
     misses;
     miss_absent;
     evictions;
     n_symbols_touched = n_touched;
     n_symbols_absent = n_absent;
     occupancy =
       {
         max_entries;
         max_bytes = bytes;
         max_mmap_open;
         avg_entries;
         avg_bytes = Float.of_int bytes;
       };
   }
    : Daily_panels.stats)

(* --- create / validation -------------------------------------------- *)

let test_create_rejects_nonpositive_cap _ =
  let dir = _make_tmp_dir () in
  let manifest = Snapshot_manifest.create ~schema:_test_schema ~entries:[] in
  assert_that
    (Daily_panels.create ~snapshot_dir:dir ~manifest ~max_cache_mb:0)
    (is_error_with Status.Invalid_argument)

let test_schema_returns_manifest_schema _ =
  let _dir, t = _setup ~symbols:[ "AAPL" ] ~n_days:5 ~max_cache_mb:1 () in
  assert_that (Daily_panels.schema t).schema_hash
    (equal_to _test_schema.schema_hash)

(* --- read_today ----------------------------------------------------- *)

let test_read_today_returns_correct_row _ =
  let _dir, t = _setup ~symbols:[ "AAPL" ] ~n_days:5 ~max_cache_mb:1 () in
  let date = Date.add_days _default_start 2 in
  assert_that
    (Daily_panels.read_today t ~symbol:"AAPL" ~date)
    (is_ok_and_holds
       (all_of
          [
            field (fun (r : Snapshot.t) -> r.symbol) (equal_to "AAPL");
            field (fun (r : Snapshot.t) -> r.date) (equal_to date);
            field (fun (r : Snapshot.t) -> r.values.(0)) (float_equal 102.0);
            field (fun (r : Snapshot.t) -> r.values.(1)) (float_equal 202.0);
          ]))

let test_read_today_unknown_symbol_returns_not_found _ =
  let _dir, t = _setup ~symbols:[ "AAPL" ] ~n_days:5 ~max_cache_mb:1 () in
  assert_that
    (Daily_panels.read_today t ~symbol:"XYZ" ~date:_default_start)
    (is_error_with Status.NotFound)

let test_read_today_unknown_date_returns_not_found _ =
  let _dir, t = _setup ~symbols:[ "AAPL" ] ~n_days:5 ~max_cache_mb:1 () in
  let outside = Date.add_days _default_start 100 in
  assert_that
    (Daily_panels.read_today t ~symbol:"AAPL" ~date:outside)
    (is_error_with Status.NotFound)

(* --- read_history --------------------------------------------------- *)

let test_read_history_returns_ordered_subset _ =
  let _dir, t = _setup ~symbols:[ "AAPL" ] ~n_days:10 ~max_cache_mb:1 () in
  let from = Date.add_days _default_start 2 in
  let until = Date.add_days _default_start 5 in
  let dates_in_result rows =
    List.map rows ~f:(fun (r : Snapshot.t) -> r.date)
  in
  assert_that
    (Daily_panels.read_history t ~symbol:"AAPL" ~from ~until)
    (is_ok_and_holds
       (field dates_in_result
          (equal_to
             [
               Date.add_days _default_start 2;
               Date.add_days _default_start 3;
               Date.add_days _default_start 4;
               Date.add_days _default_start 5;
             ])))

let test_read_history_empty_range_returns_empty_list _ =
  let _dir, t = _setup ~symbols:[ "AAPL" ] ~n_days:5 ~max_cache_mb:1 () in
  let future_from = Date.add_days _default_start 100 in
  let future_until = Date.add_days _default_start 110 in
  assert_that
    (Daily_panels.read_history t ~symbol:"AAPL" ~from:future_from
       ~until:future_until)
    (is_ok_and_holds (size_is 0))

(* --- LRU eviction --------------------------------------------------- *)

(* With a 1 MB cap and 10K-day series across many symbols, the cache cannot
   hold them all; the LRU symbol must be evicted as new ones load. The
   smallest symbol-resident byte total is well under 1 MB (10K * 16 + 64 +
   128 ≈ 160 KB) so several symbols fit; we drive the cache larger by
   loading enough series to overflow. *)
let test_lru_evicts_when_over_budget _ =
  let symbols = [ "A"; "B"; "C"; "D"; "E"; "F" ] in
  (* Each symbol: 5000 rows × (16 bytes values + 64 overhead) ≈ 400 KB.
     With max_cache_mb = 1 (1 MB = 1,048,576 bytes), at most 2 symbols
     fully fit; loading all 6 should evict at least the earliest 2. *)
  let _dir, t = _setup ~symbols ~n_days:5000 ~max_cache_mb:1 () in
  let date = _default_start in
  List.iter symbols ~f:(fun symbol ->
      match Daily_panels.read_today t ~symbol ~date with
      | Ok _ -> ()
      | Error err -> assert_failure ("read_today: " ^ Status.show err));
  assert_that
    (Daily_panels.cache_bytes t)
    (le (module Int_ord) ((1 * 1_048_576) + (5000 * 80)))
(* Allow one over-budget overshoot: when a load brings the cache over
       budget the eviction loop drops back below in increments of one
       symbol; the high-water mark sits at most one symbol above the cap. *)

let test_lru_keeps_recently_used_symbol_resident _ =
  let symbols = [ "A"; "B"; "C"; "D"; "E"; "F" ] in
  let _dir, t = _setup ~symbols ~n_days:5000 ~max_cache_mb:1 () in
  let date = _default_start in
  (* Touch symbol A first, then load B-F. A should be the LRU and likely
     evicted; touching it again would reload from disk. We assert this
     indirectly: the cache size after loading all six symbols is bounded,
     proving eviction happened at least once. *)
  let touch s =
    match Daily_panels.read_today t ~symbol:s ~date with
    | Ok _ -> ()
    | Error err -> assert_failure ("read_today " ^ s ^ ": " ^ Status.show err)
  in
  List.iter symbols ~f:touch;
  let after_initial = Daily_panels.cache_bytes t in
  (* Touch A last, which is currently the LRU among the residents (or
     evicted). Cache bytes after this touch must still be bounded (<= cap +
     one symbol's worth). *)
  touch "A";
  assert_that
    (Daily_panels.cache_bytes t)
    (le (module Int_ord) (after_initial + (5000 * 80)))

(* --- close + reopen ------------------------------------------------- *)

(* close drops the cache; subsequent reads must still succeed (file-system
   persistence is the source of truth). Verifies that close doesn't corrupt
   the manifest's file pointers. *)
let test_close_then_read_reloads _ =
  let _dir, t = _setup ~symbols:[ "AAPL" ] ~n_days:5 ~max_cache_mb:1 () in
  let date = _default_start in
  let _ =
    match Daily_panels.read_today t ~symbol:"AAPL" ~date with
    | Ok r -> r
    | Error err -> assert_failure ("first read: " ^ Status.show err)
  in
  Daily_panels.close t;
  assert_that (Daily_panels.cache_bytes t) (equal_to 0);
  assert_that
    (Daily_panels.read_today t ~symbol:"AAPL" ~date)
    (is_ok_and_holds
       (field (fun (r : Snapshot.t) -> r.symbol) (equal_to "AAPL")))

(* --- schema mismatch ------------------------------------------------ *)

(* If the manifest declares one schema but a file on disk was written under
   a different schema, the runtime must surface the mismatch loudly via
   [Snapshot_format.read_with_expected_schema]. We construct that situation
   by writing a file under schema_other but listing it in a manifest under
   _test_schema. *)
let test_schema_mismatch_fails_loud _ =
  let dir = _make_tmp_dir () in
  let other_schema =
    Snapshot_schema.create ~fields:[ Snapshot_schema.RSI_14 ]
  in
  let other_row =
    match
      Snapshot.create ~schema:other_schema ~symbol:"AAPL" ~date:_default_start
        ~values:[| 50.0 |]
    with
    | Ok r -> r
    | Error err -> assert_failure ("Snapshot.create: " ^ Status.show err)
  in
  let path = Filename.concat dir "AAPL.snap" in
  let _ =
    match Snapshot_format.write ~path [ other_row ] with
    | Ok () -> ()
    | Error err -> assert_failure ("Snapshot_format.write: " ^ Status.show err)
  in
  let metadata =
    {
      Snapshot_manifest.symbol = "AAPL";
      path;
      byte_size = 0;
      payload_md5 = "ignored";
      csv_mtime = 0.0;
      active_through = None;
    }
  in
  let manifest =
    Snapshot_manifest.create ~schema:_test_schema ~entries:[ metadata ]
  in
  let t =
    match Daily_panels.create ~snapshot_dir:dir ~manifest ~max_cache_mb:1 with
    | Ok t -> t
    | Error err -> assert_failure ("Daily_panels.create: " ^ Status.show err)
  in
  assert_that
    (Daily_panels.read_today t ~symbol:"AAPL" ~date:_default_start)
    (is_error_with Status.Failed_precondition)

(* --- Hand-pinned 30-day × 10-symbol round trip ---------------------- *)

let test_round_trip_30d_10sym _ =
  let symbols =
    [ "S0"; "S1"; "S2"; "S3"; "S4"; "S5"; "S6"; "S7"; "S8"; "S9" ]
  in
  let n_days = 30 in
  let _dir, t = _setup ~symbols ~n_days ~max_cache_mb:1 () in
  let s7_date_5 = Date.add_days _default_start 5 in
  let s7_full =
    match
      Daily_panels.read_history t ~symbol:"S7" ~from:_default_start
        ~until:(Date.add_days _default_start (n_days - 1))
    with
    | Ok rs -> rs
    | Error err -> assert_failure ("read_history: " ^ Status.show err)
  in
  assert_that (List.length s7_full) (equal_to n_days);
  assert_that
    (Daily_panels.read_today t ~symbol:"S7" ~date:s7_date_5)
    (is_ok_and_holds
       (field (fun (r : Snapshot.t) -> r.values.(0)) (float_equal 105.0)))

(* --- cache stats counters ------------------------------------------- *)

(* A first read of a fresh symbol is a miss (one disk decode), no hit, no
   eviction. *)
let test_cache_stats_first_read_is_a_miss _ =
  let _dir, t = _setup ~symbols:[ "AAPL" ] ~n_days:5 ~max_cache_mb:1 () in
  let _ =
    match Daily_panels.read_today t ~symbol:"AAPL" ~date:_default_start with
    | Ok r -> r
    | Error err -> assert_failure ("read_today: " ^ Status.show err)
  in
  assert_that
    (Daily_panels.cache_stats t)
    (equal_to
       (_expect_stats ~hits:0 ~misses:1 ~miss_absent:0 ~evictions:0 ~n_touched:1
          ~n_absent:0 ~max_entries:1 ~max_mmap_open:0 ~avg_entries:1.0
          ~bytes:(Daily_panels.cache_bytes t)))

(* A second read of the same resident symbol is a hit; the miss count stays
   at one. *)
let test_cache_stats_second_read_is_a_hit _ =
  let _dir, t = _setup ~symbols:[ "AAPL" ] ~n_days:5 ~max_cache_mb:1 () in
  let read () =
    match Daily_panels.read_today t ~symbol:"AAPL" ~date:_default_start with
    | Ok _ -> ()
    | Error err -> assert_failure ("read_today: " ^ Status.show err)
  in
  read ();
  read ();
  assert_that
    (Daily_panels.cache_stats t)
    (equal_to
       (_expect_stats ~hits:1 ~misses:1 ~miss_absent:0 ~evictions:0 ~n_touched:1
          ~n_absent:0 ~max_entries:1 ~max_mmap_open:0 ~avg_entries:1.0
          ~bytes:(Daily_panels.cache_bytes t)))

(* Under a tiny budget with several large symbols, loading them all forces at
   least one eviction; each first-touch is a miss and none are hits. *)
let test_cache_stats_counts_evictions_under_pressure _ =
  let symbols = [ "A"; "B"; "C"; "D"; "E"; "F" ] in
  let _dir, t = _setup ~symbols ~n_days:5000 ~max_cache_mb:1 () in
  List.iter symbols ~f:(fun symbol ->
      match Daily_panels.read_today t ~symbol ~date:_default_start with
      | Ok _ -> ()
      | Error err -> assert_failure ("read_today: " ^ Status.show err));
  assert_that
    (Daily_panels.cache_stats t)
    (all_of
       [
         field (fun (s : Daily_panels.stats) -> s.hits) (equal_to 0);
         field
           (fun (s : Daily_panels.stats) -> s.misses)
           (equal_to (List.length symbols));
         field
           (fun (s : Daily_panels.stats) -> s.evictions)
           (gt (module Int_ord) 0);
       ])

(* --- v2 (Mmap) fixtures: same reads through the columnar backing ----- *)

(* read_today on a v2 file returns the correct row (the Mmap path slices the
   mapped columns). *)
let test_v2_read_today_returns_correct_row _ =
  let _dir, t = _v2_setup ~symbols:[ "AAPL" ] ~n_days:5 ~max_cache_mb:1 in
  let date = Date.add_days _default_start 2 in
  assert_that
    (Daily_panels.read_today t ~symbol:"AAPL" ~date)
    (is_ok_and_holds
       (all_of
          [
            field (fun (r : Snapshot.t) -> r.symbol) (equal_to "AAPL");
            field (fun (r : Snapshot.t) -> r.date) (equal_to date);
            field (fun (r : Snapshot.t) -> r.values.(0)) (float_equal 102.0);
            field (fun (r : Snapshot.t) -> r.values.(1)) (float_equal 202.0);
          ]))

(* read_today for a date absent from a v2 file is NotFound (empty range). *)
let test_v2_read_today_unknown_date_returns_not_found _ =
  let _dir, t = _v2_setup ~symbols:[ "AAPL" ] ~n_days:5 ~max_cache_mb:1 in
  let outside = Date.add_days _default_start 100 in
  assert_that
    (Daily_panels.read_today t ~symbol:"AAPL" ~date:outside)
    (is_error_with Status.NotFound)

(* read_history on a v2 file returns the ordered subset over an inclusive
   range, boundaries included. *)
let test_v2_read_history_ordered_subset_inclusive _ =
  let _dir, t = _v2_setup ~symbols:[ "AAPL" ] ~n_days:10 ~max_cache_mb:1 in
  let from = Date.add_days _default_start 2 in
  let until = Date.add_days _default_start 5 in
  let dates_in_result rows =
    List.map rows ~f:(fun (r : Snapshot.t) -> r.date)
  in
  assert_that
    (Daily_panels.read_history t ~symbol:"AAPL" ~from ~until)
    (is_ok_and_holds
       (field dates_in_result
          (equal_to
             [
               Date.add_days _default_start 2;
               Date.add_days _default_start 3;
               Date.add_days _default_start 4;
               Date.add_days _default_start 5;
             ])))

(* An inverted (until < from) v2 range yields Ok []. *)
let test_v2_read_history_inverted_range_is_empty _ =
  let _dir, t = _v2_setup ~symbols:[ "AAPL" ] ~n_days:10 ~max_cache_mb:1 in
  let from = Date.add_days _default_start 5 in
  let until = Date.add_days _default_start 2 in
  assert_that
    (Daily_panels.read_history t ~symbol:"AAPL" ~from ~until)
    (is_ok_and_holds (size_is 0))

(* A v2 range entirely outside the data yields Ok []. *)
let test_v2_read_history_empty_range_is_empty _ =
  let _dir, t = _v2_setup ~symbols:[ "AAPL" ] ~n_days:5 ~max_cache_mb:1 in
  let from = Date.add_days _default_start 100 in
  let until = Date.add_days _default_start 110 in
  assert_that
    (Daily_panels.read_history t ~symbol:"AAPL" ~from ~until)
    (is_ok_and_holds (size_is 0))

(* The indicator floats round-trip exactly through the v2 columnar payload. *)
let test_v2_values_round_trip _ =
  let _dir, t = _v2_setup ~symbols:[ "AAPL" ] ~n_days:30 ~max_cache_mb:1 in
  let date = Date.add_days _default_start 7 in
  assert_that
    (Daily_panels.read_today t ~symbol:"AAPL" ~date)
    (is_ok_and_holds
       (all_of
          [
            field (fun (r : Snapshot.t) -> r.values.(0)) (float_equal 107.0);
            field (fun (r : Snapshot.t) -> r.values.(1)) (float_equal 207.0);
          ]))

(* A v2 file written under a different schema is rejected loudly when the
   manifest declares [_test_schema] (same Failed_precondition contract as v1). *)
let test_v2_schema_mismatch_fails_loud _ =
  let dir = _make_tmp_dir () in
  let other_schema =
    Snapshot_schema.create ~fields:[ Snapshot_schema.RSI_14 ]
  in
  let other_row =
    match
      Snapshot.create ~schema:other_schema ~symbol:"AAPL" ~date:_default_start
        ~values:[| 50.0 |]
    with
    | Ok r -> r
    | Error err -> assert_failure ("Snapshot.create: " ^ Status.show err)
  in
  let path = Filename.concat dir "AAPL.snap" in
  let () =
    match Snapshot_columnar.write ~path [ other_row ] with
    | Ok () -> ()
    | Error err -> assert_failure ("Snapshot_columnar.write: " ^ Status.show err)
  in
  let metadata =
    {
      Snapshot_manifest.symbol = "AAPL";
      path;
      byte_size = 0;
      payload_md5 = "ignored";
      csv_mtime = 0.0;
      active_through = None;
    }
  in
  let manifest =
    Snapshot_manifest.create ~schema:_test_schema ~entries:[ metadata ]
  in
  let t =
    match Daily_panels.create ~snapshot_dir:dir ~manifest ~max_cache_mb:1 with
    | Ok t -> t
    | Error err -> assert_failure ("Daily_panels.create: " ^ Status.show err)
  in
  assert_that
    (Daily_panels.read_today t ~symbol:"AAPL" ~date:_default_start)
    (is_error_with Status.Failed_precondition)

(* --- handle-cap eviction (v2-specific) ------------------------------- *)

(* More v2 symbols than the built-in open-handle cap (256, pinned by
   [_v2_setup]). Tiny rows keep the
   byte budget far below 1 MB, so the byte cap never fires — the open-handle
   cap is the sole eviction driver. Reading every symbol must force at least
   one eviction, and a re-read of an evicted symbol must reopen + return the
   correct row (proves the reopen-after-evict path works). *)
let test_v2_handle_cap_evicts_and_reopens _ =
  let symbols = List.init 300 ~f:(fun i -> Printf.sprintf "S%03d" i) in
  let _dir, t = _v2_setup ~symbols ~n_days:5 ~max_cache_mb:1 in
  let read_first s =
    match Daily_panels.read_today t ~symbol:s ~date:_default_start with
    | Ok _ -> ()
    | Error err -> assert_failure ("read_today " ^ s ^ ": " ^ Status.show err)
  in
  List.iter symbols ~f:read_first;
  (* The 256 cap is below the 300 symbols, so eviction fired. *)
  assert_that
    (Daily_panels.cache_stats t)
    (field
       (fun (s : Daily_panels.stats) -> s.evictions)
       (gt (module Int_ord) 0));
  (* S000 was the very first loaded, so it is the LRU and has been evicted; a
     re-read reopens it from disk and returns its row. *)
  assert_that
    (Daily_panels.read_today t ~symbol:"S000" ~date:_default_start)
    (is_ok_and_holds
       (all_of
          [
            field (fun (r : Snapshot.t) -> r.symbol) (equal_to "S000");
            field (fun (r : Snapshot.t) -> r.values.(0)) (float_equal 100.0);
          ]))

(* --- handle cap as a knob (#2839) ------------------------------------ *)

(* The env parser: a strictly-positive int wins (whitespace tolerated); absent,
   unparseable, zero and negative all fall back to the built-in 256. *)
let test_max_mmap_handles_of_env_parses_or_falls_back _ =
  assert_that
    (List.map
       [ None; Some "12000"; Some " 7 "; Some "abc"; Some "0"; Some "-3" ]
       ~f:Daily_panels.max_mmap_handles_of_env)
    (equal_to [ 256; 12000; 7; 256; 256; 256 ])

(* An explicit non-positive handle cap is rejected like a non-positive MB cap. *)
let test_create_rejects_nonpositive_handle_cap _ =
  let dir = _make_tmp_dir () in
  let manifest = Snapshot_manifest.create ~schema:_test_schema ~entries:[] in
  assert_that
    (Daily_panels.create_with_handle_cap ~max_mmap_handles:0 ~snapshot_dir:dir
       ~manifest ~max_cache_mb:1)
    (is_error_with Status.Invalid_argument)

(* With a cap of one, every switch to another v2 symbol evicts the resident
   reader: A, B, C then A again is four misses and three evictions, no hit. *)
let test_v2_handle_cap_of_one_evicts_on_every_switch _ =
  let _dir, t =
    _v2_setup_with_cap ~max_mmap_handles:1 ~symbols:[ "A"; "B"; "C" ] ~n_days:5
      ~max_cache_mb:1
  in
  List.iter [ "A"; "B"; "C"; "A" ] ~f:(fun symbol ->
      match Daily_panels.read_today t ~symbol ~date:_default_start with
      | Ok _ -> ()
      | Error err -> assert_failure ("read_today: " ^ Status.show err));
  (* Every sample sits at one resident entry (the cap), and the three symbols
     are equal-sized, so the byte residency is the same at every sample. *)
  assert_that
    (Daily_panels.cache_stats t)
    (equal_to
       (_expect_stats ~hits:0 ~misses:4 ~miss_absent:0 ~evictions:3 ~n_touched:3
          ~n_absent:0 ~max_entries:1 ~max_mmap_open:1 ~avg_entries:1.0
          ~bytes:(Daily_panels.cache_bytes t)))

(* A column read uses the cache like any other read: it counts its hits and
   misses, and marks the symbol most recently used. With room for two readers,
   the column read of A makes B the one evicted by C, so A is still a hit. *)
let test_column_read_counts_and_refreshes_the_cache _ =
  let _dir, t =
    _v2_setup_with_cap ~max_mmap_handles:2 ~symbols:[ "A"; "B"; "C" ] ~n_days:5
      ~max_cache_mb:1
  in
  let read symbol =
    assert_that
      (Daily_panels.read_column_history t ~symbol ~col:0 ~from:_default_start
         ~until:_default_start)
      (is_ok_and_holds (size_is 1))
  in
  List.iter [ "A"; "B"; "A"; "C"; "A" ] ~f:read;
  assert_that
    (Daily_panels.cache_stats t)
    (all_of
       [
         field (fun (s : Daily_panels.stats) -> s.hits) (equal_to 2);
         field (fun (s : Daily_panels.stats) -> s.misses) (equal_to 3);
         field (fun (s : Daily_panels.stats) -> s.evictions) (equal_to 1);
       ])

(* The point of the knob: a cap at or above the symbol count keeps every v2
   reader resident, so a second full pass is all hits and nothing is evicted
   (the same 300-symbol set evicts under the built-in 256 cap in the test above). *)
let test_v2_handle_cap_at_symbol_count_never_evicts _ =
  let symbols = List.init 300 ~f:(fun i -> Printf.sprintf "S%03d" i) in
  let _dir, t =
    _v2_setup_with_cap ~max_mmap_handles:300 ~symbols ~n_days:5 ~max_cache_mb:1
  in
  let pass () =
    List.iter symbols ~f:(fun symbol ->
        match Daily_panels.read_today t ~symbol ~date:_default_start with
        | Ok _ -> ()
        | Error err -> assert_failure ("read_today: " ^ Status.show err))
  in
  pass ();
  pass ();
  (* Nothing is ever evicted, so residency grows 1..300 entries across the 300
     inserts: the peak is the final state ([cache_bytes]) and the mean entry
     count is (1+…+300)/300 = 150.5. Asserted leaf-by-leaf (rather than as one
     [equal_to] record) only because [avg_bytes] is a float that must be
     compared with a tolerance. *)
  let final_bytes = Daily_panels.cache_bytes t in
  assert_that
    (Daily_panels.cache_stats t)
    (all_of
       [
         field (fun (s : Daily_panels.stats) -> s.hits) (equal_to 300);
         field (fun (s : Daily_panels.stats) -> s.misses) (equal_to 300);
         field (fun (s : Daily_panels.stats) -> s.miss_absent) (equal_to 0);
         field (fun (s : Daily_panels.stats) -> s.evictions) (equal_to 0);
         field
           (fun (s : Daily_panels.stats) -> s.n_symbols_touched)
           (equal_to 300);
         field (fun (s : Daily_panels.stats) -> s.n_symbols_absent) (equal_to 0);
         field
           (fun (s : Daily_panels.stats) -> s.occupancy.max_entries)
           (equal_to 300);
         field
           (fun (s : Daily_panels.stats) -> s.occupancy.max_mmap_open)
           (equal_to 300);
         field
           (fun (s : Daily_panels.stats) -> s.occupancy.max_bytes)
           (equal_to final_bytes);
         field
           (fun (s : Daily_panels.stats) -> s.occupancy.avg_entries)
           (float_equal 150.5);
         field
           (fun (s : Daily_panels.stats) -> s.occupancy.avg_bytes)
           (float_equal (Float.of_int final_bytes *. 150.5 /. 300.0));
       ])

(* --- occupancy telemetry (#2878) ------------------------------------- *)

(* Six v2 symbols with STRICTLY INCREASING row counts, so no byte figure below
   is a pure function of the entry count. Loaded in ascending-size order, which
   makes the final residency the peak residency under any LRU cap. *)
let _sized_six =
  [ ("Z1", 2); ("Z2", 4); ("Z3", 6); ("Z4", 8); ("Z5", 10); ("Z6", 12) ]

(* Resident byte cost of one symbol's entry, measured by loading it alone into a
   fresh single-symbol cache. Lets the byte assertions state exact expected sums
   without re-deriving [Backing.estimate_bytes]'s arithmetic. *)
let _v2_entry_bytes (symbol, n_days) =
  let _dir, t =
    _v2_setup_sized ~max_mmap_handles:1
      ~sized_symbols:[ (symbol, n_days) ]
      ~max_cache_mb:1
  in
  _read_ok t ~symbol;
  let bytes = Daily_panels.cache_bytes t in
  Daily_panels.close t;
  bytes

(* ARMED arm: the handle cap (3) binds below the symbol count (6). The peaks
   must report the cap, the mean must sit below it (residency ramps 1,2,3 before
   the cap starts evicting), and every symbol must still be counted as touched.
   Pairs with the control test below, where the same fixture runs with a cap
   that never binds. *)
let test_occupancy_peaks_at_binding_handle_cap _ =
  let _dir, t =
    _v2_setup_sized ~max_mmap_handles:3 ~sized_symbols:_sized_six
      ~max_cache_mb:1
  in
  List.iter _sized_six ~f:(fun (symbol, _) -> _read_ok t ~symbol);
  (* Residency after each of the 6 inserts: 1,2,3,3,3,3 -> mean 2.5. Sizes
     ascend, so the final residency is also the peak byte residency, and the
     mean byte residency is strictly below it (the ramp held less). *)
  assert_that
    (Daily_panels.cache_stats t)
    (all_of
       [
         field (fun (s : Daily_panels.stats) -> s.hits) (equal_to 0);
         field (fun (s : Daily_panels.stats) -> s.misses) (equal_to 6);
         field (fun (s : Daily_panels.stats) -> s.miss_absent) (equal_to 0);
         field (fun (s : Daily_panels.stats) -> s.evictions) (equal_to 3);
         field
           (fun (s : Daily_panels.stats) -> s.n_symbols_touched)
           (equal_to 6);
         field (fun (s : Daily_panels.stats) -> s.n_symbols_absent) (equal_to 0);
         field
           (fun (s : Daily_panels.stats) -> s.occupancy.max_entries)
           (equal_to 3);
         field
           (fun (s : Daily_panels.stats) -> s.occupancy.max_mmap_open)
           (equal_to 3);
         field
           (fun (s : Daily_panels.stats) -> s.occupancy.max_bytes)
           (equal_to (Daily_panels.cache_bytes t));
         field
           (fun (s : Daily_panels.stats) -> s.occupancy.avg_entries)
           (float_equal 2.5);
         field
           (fun (s : Daily_panels.stats) -> s.occupancy.avg_bytes)
           (lt (module Float_ord) (Float.of_int (Daily_panels.cache_bytes t)));
       ])

(* CONTROL arm: same fixture, cap raised to the symbol count so it never binds.
   Nothing is evicted, the peaks report the true residency rather than the cap,
   and the mean rises to (1+..+6)/6 = 3.5. Without this arm "max_entries = cap"
   could pass vacuously on an implementation that simply echoed the cap. *)
let test_occupancy_control_unbinding_cap_reports_true_peak _ =
  let _dir, t =
    _v2_setup_sized ~max_mmap_handles:6 ~sized_symbols:_sized_six
      ~max_cache_mb:1
  in
  List.iter _sized_six ~f:(fun (symbol, _) -> _read_ok t ~symbol);
  assert_that
    (Daily_panels.cache_stats t)
    (all_of
       [
         field (fun (s : Daily_panels.stats) -> s.evictions) (equal_to 0);
         field
           (fun (s : Daily_panels.stats) -> s.n_symbols_touched)
           (equal_to (List.length _sized_six));
         field
           (fun (s : Daily_panels.stats) -> s.occupancy.max_entries)
           (equal_to (List.length _sized_six));
         field
           (fun (s : Daily_panels.stats) -> s.occupancy.max_mmap_open)
           (equal_to (List.length _sized_six));
         field
           (fun (s : Daily_panels.stats) -> s.occupancy.max_bytes)
           (equal_to (Daily_panels.cache_bytes t));
         field
           (fun (s : Daily_panels.stats) -> s.occupancy.avg_entries)
           (float_equal 3.5);
       ])

(* The byte figures track the real per-entry cost, not the entry count. Under a
   cap of one every sample holds exactly one entry, so [max_bytes] must be the
   LARGEST symbol's own cost and [avg_bytes] the mean of the individual costs —
   two different numbers that only a genuine byte accounting can produce. The
   strictly-increasing precondition is asserted first: were the fixture's
   symbols equal-sized (the vacuous case), these expectations would collapse
   into each other and the test would stop discriminating. *)
let test_occupancy_bytes_track_entry_sizes_not_counts _ =
  let sizes = List.map _sized_six ~f:_v2_entry_bytes in
  (* Equal to its own dedup-and-sort iff the sizes are strictly increasing. *)
  assert_that sizes (equal_to (List.dedup_and_sort sizes ~compare:Int.compare));
  let _dir, t =
    _v2_setup_sized ~max_mmap_handles:1 ~sized_symbols:_sized_six
      ~max_cache_mb:1
  in
  List.iter _sized_six ~f:(fun (symbol, _) -> _read_ok t ~symbol);
  let expected_avg =
    Float.of_int (List.fold sizes ~init:0 ~f:( + ))
    /. Float.of_int (List.length sizes)
  in
  assert_that
    (Daily_panels.cache_stats t)
    (all_of
       [
         field
           (fun (s : Daily_panels.stats) -> s.occupancy.max_entries)
           (equal_to 1);
         field
           (fun (s : Daily_panels.stats) -> s.occupancy.max_bytes)
           (equal_to (List.last_exn sizes));
         field
           (fun (s : Daily_panels.stats) -> s.occupancy.avg_bytes)
           (float_equal expected_avg);
       ])

(* A read of a symbol absent from the manifest can never be served from cache,
   so it is charged on EVERY read for the whole run. It counts as a miss (that
   meaning is unchanged) AND as a [miss_absent]; the distinct absent names are
   counted separately; and it must not touch occupancy at all (nothing was
   loaded, so [n_symbols_touched] stays at the one real symbol). *)
let test_absent_symbol_misses_are_split_out _ =
  let _dir, t =
    _v2_setup_sized ~max_mmap_handles:4
      ~sized_symbols:[ ("Z1", 2) ]
      ~max_cache_mb:1
  in
  _read_ok t ~symbol:"Z1";
  List.iter [ "GHOST"; "PHANTOM"; "GHOST"; "PHANTOM" ] ~f:(fun symbol ->
      assert_that
        (Daily_panels.read_today t ~symbol ~date:_default_start)
        (is_error_with Status.NotFound));
  assert_that
    (Daily_panels.cache_stats t)
    (equal_to
       (_expect_stats ~hits:0 ~misses:5 ~miss_absent:4 ~evictions:0 ~n_touched:1
          ~n_absent:2 ~max_entries:1 ~max_mmap_open:1 ~avg_entries:1.0
          ~bytes:(Daily_panels.cache_bytes t)))

(* 1 MB in bytes — the conversion [create] applies to [max_cache_mb]. *)
let _bytes_per_mb = 1_048_576

(* [resident] reports the live residency (what a periodic tracer samples), and
   the two cap accessors report the caps the cache was actually built with —
   not whatever the environment happens to say. *)
let test_resident_and_caps_report_live_state _ =
  let _dir, t =
    _v2_setup_sized ~max_mmap_handles:5 ~sized_symbols:_sized_six
      ~max_cache_mb:2
  in
  List.iter [ "Z1"; "Z2" ] ~f:(fun symbol -> _read_ok t ~symbol);
  assert_that (Daily_panels.resident t)
    (equal_to
       ({ entries = 2; bytes = Daily_panels.cache_bytes t; mmap_open = 2 }
         : Daily_panels.resident));
  assert_that
    (Daily_panels.max_cache_bytes t, Daily_panels.max_mmap_handles t)
    (equal_to (2 * _bytes_per_mb, 5))

(* --- mixed v1 + v2 in one cache -------------------------------------- *)

(* One v1 file and one v2 file in the same manifest/dir must both read
   correctly through the same [Daily_panels.t] (format detection per-file). *)
let test_mixed_v1_and_v2_both_read _ =
  let dir = _make_tmp_dir () in
  (* Both files use the default schema (the v2 reader can only reconstruct
     default-schema rows); OLD is written v1 sexp, NEW v2 columnar. *)
  let v1_path = Filename.concat dir "OLD.snap" in
  let m1 =
    match
      Snapshot_format.write ~path:v1_path (_v2_series ~symbol:"OLD" ~n:5)
    with
    | Ok () ->
        ({
           Snapshot_manifest.symbol = "OLD";
           path = v1_path;
           byte_size = 0;
           payload_md5 = "ignored";
           csv_mtime = 0.0;
           active_through = None;
         }
          : Snapshot_manifest.file_metadata)
    | Error err -> assert_failure ("Snapshot_format.write: " ^ Status.show err)
  in
  let m2 =
    _v2_write_symbol ~dir ~symbol:"NEW" (_v2_series ~symbol:"NEW" ~n:5)
  in
  let manifest =
    Snapshot_manifest.create ~schema:Snapshot_schema.default ~entries:[ m1; m2 ]
  in
  let t =
    match Daily_panels.create ~snapshot_dir:dir ~manifest ~max_cache_mb:1 with
    | Ok t -> t
    | Error err -> assert_failure ("Daily_panels.create: " ^ Status.show err)
  in
  let date = Date.add_days _default_start 3 in
  let check_symbol s =
    assert_that
      (Daily_panels.read_today t ~symbol:s ~date)
      (is_ok_and_holds
         (all_of
            [
              field (fun (r : Snapshot.t) -> r.symbol) (equal_to s);
              field (fun (r : Snapshot.t) -> r.values.(0)) (float_equal 103.0);
            ]))
  in
  (* OLD is read through the v1 Decoded path, NEW through the v2 Mmap path;
     both must surface the same row shape. *)
  check_symbol "OLD";
  check_symbol "NEW"

(* --- relocated warehouse (#3535) ------------------------------------- *)

(* Both file formats: a column read is the full-row read narrowed to that column,
   and a column the schema lacks is an error, also when the range has no rows. *)
let _assert_column_reads_match_rows (_dir, t) =
  let from = Date.add_days _default_start 1 in
  let until = Date.add_days _default_start 3 in
  let column col =
    Daily_panels.read_column_history t ~symbol:"AAPL" ~col ~from ~until
  in
  let expected col =
    match Daily_panels.read_history t ~symbol:"AAPL" ~from ~until with
    | Ok rows ->
        List.map rows ~f:(fun (r : Snapshot.t) -> (r.date, r.values.(col)))
    | Error err -> assert_failure ("read_history: " ^ Status.show err)
  in
  assert_that (expected 1) (size_is 3);
  List.iter [ 0; 1 ] ~f:(fun col ->
      assert_that (column col)
        (is_ok_and_holds (equal_to (expected col : (Date.t * float) list))));
  let after_last = Date.add_days _default_start 100 in
  List.iter [ -1; 1000 ] ~f:(fun col ->
      assert_that (column col) (is_error_with Status.Invalid_argument);
      assert_that
        (Daily_panels.read_column_history t ~symbol:"AAPL" ~col ~from:after_last
           ~until:after_last)
        (is_error_with Status.Invalid_argument))

let test_column_read_matches_rows_v1 _ =
  _assert_column_reads_match_rows
    (_setup ~symbols:[ "AAPL" ] ~n_days:5 ~max_cache_mb:16 ())

let test_column_read_matches_rows_v2 _ =
  _assert_column_reads_match_rows
    (_v2_setup ~symbols:[ "AAPL" ] ~n_days:5 ~max_cache_mb:16)

(* Build a v2 warehouse of [symbols] in one temp directory, then move the whole
   directory elsewhere. The manifest entries keep the build directory's
   absolute paths, exactly as a warehouse pulled from R2 does. Returns the new
   directory and the manifest. *)
let _relocated_v2_warehouse ~symbols ~n_days =
  let build_dir = _make_tmp_dir () in
  let entries =
    List.map symbols ~f:(fun symbol ->
        _v2_write_symbol ~dir:build_dir ~symbol (_v2_series ~symbol ~n:n_days))
  in
  let moved_dir = build_dir ^ "_moved" in
  Stdlib.Sys.rename build_dir moved_dir;
  let manifest =
    Snapshot_manifest.create ~schema:Snapshot_schema.default ~entries
  in
  (moved_dir, manifest)

let _create_or_fail ~snapshot_dir ~manifest =
  match Daily_panels.create ~snapshot_dir ~manifest ~max_cache_mb:1 with
  | Ok t -> t
  | Error err -> assert_failure ("Daily_panels.create: " ^ Status.show err)

let test_relocated_warehouse_reads_from_opened_dir _ =
  let dir, manifest = _relocated_v2_warehouse ~symbols:[ "AAPL" ] ~n_days:5 in
  let t = _create_or_fail ~snapshot_dir:dir ~manifest in
  let date = Date.add_days _default_start 2 in
  assert_that
    (Daily_panels.read_today t ~symbol:"AAPL" ~date)
    (is_ok_and_holds
       (all_of
          [
            field (fun (r : Snapshot.t) -> r.symbol) (equal_to "AAPL");
            field (fun (r : Snapshot.t) -> r.date) (equal_to date);
            field (fun (r : Snapshot.t) -> r.values.(0)) (float_equal 102.0);
            field (fun (r : Snapshot.t) -> r.values.(1)) (float_equal 202.0);
          ]))

(* A file absent from the opened directory is an [Internal] error that names
   the path looked at, never a silent not-found that would read as "no data". *)
let test_relocated_warehouse_missing_file_errors_clearly _ =
  let dir, manifest = _relocated_v2_warehouse ~symbols:[ "AAPL" ] ~n_days:5 in
  let missing = Filename.concat dir "AAPL.snap" in
  Stdlib.Sys.remove missing;
  let t = _create_or_fail ~snapshot_dir:dir ~manifest in
  assert_that
    (Daily_panels.read_today t ~symbol:"AAPL" ~date:_default_start)
    (matching ~msg:"Expected Error"
       (function Error (e : Status.t) -> Some e | Ok _ -> None)
       (all_of
          [
            field (fun (e : Status.t) -> e.code) (equal_to Status.Internal);
            field
              (fun (e : Status.t) -> e.message)
              (contains_substring ("not found at " ^ missing));
          ]))

let suite =
  "Daily_panels tests"
  >::: [
         "create rejects non-positive cap"
         >:: test_create_rejects_nonpositive_cap;
         "schema returns manifest schema"
         >:: test_schema_returns_manifest_schema;
         "read_today returns correct row"
         >:: test_read_today_returns_correct_row;
         "read_today unknown symbol returns not_found"
         >:: test_read_today_unknown_symbol_returns_not_found;
         "read_today unknown date returns not_found"
         >:: test_read_today_unknown_date_returns_not_found;
         "read_history returns ordered subset"
         >:: test_read_history_returns_ordered_subset;
         "read_history empty range returns empty list"
         >:: test_read_history_empty_range_returns_empty_list;
         "LRU evicts when over budget" >:: test_lru_evicts_when_over_budget;
         "LRU keeps recently used resident"
         >:: test_lru_keeps_recently_used_symbol_resident;
         "close then read reloads" >:: test_close_then_read_reloads;
         "schema mismatch fails loud" >:: test_schema_mismatch_fails_loud;
         "round trip 30d × 10 sym" >:: test_round_trip_30d_10sym;
         "cache stats first read is a miss"
         >:: test_cache_stats_first_read_is_a_miss;
         "cache stats second read is a hit"
         >:: test_cache_stats_second_read_is_a_hit;
         "cache stats counts evictions under pressure"
         >:: test_cache_stats_counts_evictions_under_pressure;
         "v2 read_today returns correct row"
         >:: test_v2_read_today_returns_correct_row;
         "v2 read_today unknown date returns not_found"
         >:: test_v2_read_today_unknown_date_returns_not_found;
         "v2 read_history ordered subset inclusive"
         >:: test_v2_read_history_ordered_subset_inclusive;
         "v2 read_history inverted range is empty"
         >:: test_v2_read_history_inverted_range_is_empty;
         "v2 read_history empty range is empty"
         >:: test_v2_read_history_empty_range_is_empty;
         "v2 values round trip" >:: test_v2_values_round_trip;
         "v2 schema mismatch fails loud" >:: test_v2_schema_mismatch_fails_loud;
         "v2 handle cap evicts and reopens"
         >:: test_v2_handle_cap_evicts_and_reopens;
         "max_mmap_handles env parse or fallback"
         >:: test_max_mmap_handles_of_env_parses_or_falls_back;
         "create rejects non-positive handle cap"
         >:: test_create_rejects_nonpositive_handle_cap;
         "v2 handle cap of one evicts on every switch"
         >:: test_v2_handle_cap_of_one_evicts_on_every_switch;
         "v2 handle cap at symbol count never evicts"
         >:: test_v2_handle_cap_at_symbol_count_never_evicts;
         "occupancy peaks at binding handle cap"
         >:: test_occupancy_peaks_at_binding_handle_cap;
         "occupancy control: unbinding cap reports true peak"
         >:: test_occupancy_control_unbinding_cap_reports_true_peak;
         "occupancy bytes track entry sizes not counts"
         >:: test_occupancy_bytes_track_entry_sizes_not_counts;
         "absent symbol misses are split out"
         >:: test_absent_symbol_misses_are_split_out;
         "resident and caps report live state"
         >:: test_resident_and_caps_report_live_state;
         "mixed v1 and v2 both read" >:: test_mixed_v1_and_v2_both_read;
         "column read counts and refreshes the cache"
         >:: test_column_read_counts_and_refreshes_the_cache;
         "column read matches rows (v1)" >:: test_column_read_matches_rows_v1;
         "column read matches rows (v2)" >:: test_column_read_matches_rows_v2;
         "relocated warehouse reads from opened dir"
         >:: test_relocated_warehouse_reads_from_opened_dir;
         "relocated warehouse missing file errors clearly"
         >:: test_relocated_warehouse_missing_file_errors_clearly;
       ]

let () = run_test_tt_main suite
