open Core
open OUnit2
open Matchers
open Status_matchers
open Universe
open Universe.Snapshot
module BEU = Build_eligible_universe
module Runner = Build_eligible_universe_runner_lib

(* ---------------------------------------------------------------------- *)
(* Fixture builders                                                        *)
(* ---------------------------------------------------------------------- *)

(* All fixtures anchor at 2020-05-31. The trailing dollar-volume window is
   the default 60 calendar days back ([2020-04-01, 2020-05-31]). *)
let _build_date = Date.create_exn ~y:2020 ~m:Month.May ~d:31

let _make_tmp_dir suffix =
  let dir = Stdlib.Filename.temp_file "beu_test_" ("_" ^ suffix ^ ".d") in
  (try Stdlib.Sys.remove dir with _ -> ());
  ignore
    (Stdlib.Sys.command (Printf.sprintf "mkdir -p %s" (Filename.quote dir))
      : int);
  dir

let _cleanup_dir dir =
  ignore
    (Stdlib.Sys.command (Printf.sprintf "rm -rf %s" (Filename.quote dir)) : int)

(* Mirror the production sharding rule: data/<L1>/<L2>/<symbol>/data.csv. *)
let _bars_path ~root sym =
  let l1 = String.prefix sym 1 in
  let l2 =
    if String.length sym >= 2 then
      String.sub sym ~pos:(String.length sym - 1) ~len:1
    else l1
  in
  let dir =
    Filename.concat (Filename.concat (Filename.concat root l1) l2) sym
  in
  ignore
    (Stdlib.Sys.command (Printf.sprintf "mkdir -p %s" (Filename.quote dir))
      : int);
  Filename.concat dir "data.csv"

(* Write [n_bars] daily trailing bars at constant (close, volume), stepping
   back from 2020-05-29. Score = close * volume; latest close = close. *)
let _write_bars ~root sym ~close ~volume ~n_bars =
  let path = _bars_path ~root sym in
  let anchor = Date.create_exn ~y:2020 ~m:Month.May ~d:29 in
  let buf = Buffer.create 1024 in
  Buffer.add_string buf "date,open,high,low,close,adjusted_close,volume\n";
  List.iter (List.init n_bars ~f:Fn.id) ~f:(fun i ->
      let date = Date.add_days anchor (-i) in
      Buffer.add_string buf
        (Printf.sprintf "%s,%.2f,%.2f,%.2f,%.2f,%.2f,%d\n" (Date.to_string date)
           close close close close close volume));
  Out_channel.write_all path ~data:(Buffer.contents buf)

let _symbol_types_sexp_of entries =
  let body_lines =
    List.map entries ~f:(fun (sym, asset_type_sexp) ->
        Printf.sprintf "    ((symbol %s) (asset_type %s) (exchange \"\"))" sym
          asset_type_sexp)
  in
  "((generated_at 2020-05-30)\n (source_endpoints ())\n (symbols (\n"
  ^ String.concat ~sep:"\n" body_lines
  ^ ")))\n"

let _write_symbol_types ~root entries =
  let path = Filename.concat root "symbol_types.sexp" in
  Out_channel.write_all path ~data:(_symbol_types_sexp_of entries);
  path

let _write_sectors_csv ~root entries =
  let path = Filename.concat root "sectors.csv" in
  let buf = Buffer.create 256 in
  Buffer.add_string buf "symbol,sector\n";
  List.iter entries ~f:(fun (sym, sector) ->
      Buffer.add_string buf (Printf.sprintf "%s,%s\n" sym sector));
  Out_channel.write_all path ~data:(Buffer.contents buf);
  path

let _write_inventory ~root symbols =
  let path = Filename.concat root "inventory.sexp" in
  let body_lines =
    List.map symbols ~f:(fun sym ->
        Printf.sprintf
          "  ((symbol %s) (data_start_date 2010-01-01) (data_end_date \
           2022-01-01))"
          sym)
  in
  let sexp =
    "((generated_at 2020-05-30)\n (symbols (\n"
    ^ String.concat ~sep:"\n" body_lines
    ^ ")))\n"
  in
  Out_channel.write_all path ~data:sexp;
  path

(* Asset-type literals for symbol_types.sexp. *)
let _common = "(Listed \"Common Stock\")"
let _etf = "(Listed ETF)"
let _preferred = "(Listed \"Preferred Stock\")"
let _adr = "(Listed ADR)"

(* A symbol spec: name, close, volume, n_bars, asset-type literal, sector. *)
type spec = {
  sym : string;
  close : float;
  volume : int;
  n_bars : int;
  asset_type : string;
  sector : string;
}

let _spec ?(close = 50.0) ?(volume = 1_000_000) ?(n_bars = 60)
    ?(asset_type = _common) ?(sector = "Tech") sym =
  { sym; close; volume; n_bars; asset_type; sector }

(* Materialize the fixture from a spec list and return [(root, config)] using
   the live-universe spec_config gates. Caller must [_cleanup_dir root]. *)
let _setup ~specs =
  let root = _make_tmp_dir "fix" in
  let bars_root = Filename.concat root "bars" in
  ignore
    (Stdlib.Sys.command
       (Printf.sprintf "mkdir -p %s" (Filename.quote bars_root))
      : int);
  List.iter specs ~f:(fun s ->
      _write_bars ~root:bars_root s.sym ~close:s.close ~volume:s.volume
        ~n_bars:s.n_bars);
  let symbol_types_path =
    _write_symbol_types ~root
      (List.map specs ~f:(fun s -> (s.sym, s.asset_type)))
  in
  let sectors_csv_path =
    _write_sectors_csv ~root (List.map specs ~f:(fun s -> (s.sym, s.sector)))
  in
  let inventory_path =
    _write_inventory ~root (List.map specs ~f:(fun s -> s.sym))
  in
  let config =
    BEU.spec_config ~bars_root ~symbol_types_path ~sectors_csv_path
      ~inventory_path
  in
  (root, config)

(* ---------------------------------------------------------------------- *)
(* Staleness-fixture builders                                              *)
(*                                                                         *)
(* The active filter keys off the inventory's [data_end_date], so staleness *)
(* tests need per-symbol end dates. They anchor on a weekday build date so   *)
(* the trading-day (weekday) count is unambiguous, and write dense bars      *)
(* (latest close >= the staleness build date) so any symbol that clears the  *)
(* active filter also clears the price / dollar-volume / min-bars gates.     *)
(* ---------------------------------------------------------------------- *)

(* A Thursday. Prior trading days: Wed 2020-05-27 (1 day late),
   Tue 2020-05-26 (2 days late), Mon 2020-05-25 (3 days late). The intervening
   weekend (Sat 23 / Sun 24) does not count, so Fri 2020-05-22 is also 3 days
   late — exercising the weekday-only count. *)
let _staleness_build_date = Date.create_exn ~y:2020 ~m:Month.May ~d:28

(* Write [n_bars] dense daily bars ending on [_staleness_build_date] so the
   latest close is on the build date (clearing the freshness-of-bars view used
   by the scoring gates, independent of the inventory end date under test). *)
let _write_staleness_bars ~root sym =
  let path = _bars_path ~root sym in
  let buf = Buffer.create 1024 in
  Buffer.add_string buf "date,open,high,low,close,adjusted_close,volume\n";
  List.iter (List.init 60 ~f:Fn.id) ~f:(fun i ->
      let date = Date.add_days _staleness_build_date (-i) in
      Buffer.add_string buf
        (Printf.sprintf "%s,50.00,50.00,50.00,50.00,50.00,1000000\n"
           (Date.to_string date)));
  Out_channel.write_all path ~data:(Buffer.contents buf)

let _write_inventory_with_end_dates ~root entries =
  let path = Filename.concat root "inventory.sexp" in
  let body_lines =
    List.map entries ~f:(fun (sym, end_date) ->
        Printf.sprintf
          "  ((symbol %s) (data_start_date 2010-01-01) (data_end_date %s))" sym
          (Date.to_string end_date))
  in
  let sexp =
    "((generated_at 2020-05-30)\n (symbols (\n"
    ^ String.concat ~sep:"\n" body_lines
    ^ ")))\n"
  in
  Out_channel.write_all path ~data:sexp;
  path

(* [entries] is [(symbol, asset_type, data_end_date)]. Returns [(root, config)]
   with the default config plus [max_staleness_trading_days]. *)
let _setup_staleness ~max_staleness_trading_days ~entries =
  let root = _make_tmp_dir "stale" in
  let bars_root = Filename.concat root "bars" in
  ignore
    (Stdlib.Sys.command
       (Printf.sprintf "mkdir -p %s" (Filename.quote bars_root))
      : int);
  List.iter entries ~f:(fun (sym, _, _) ->
      _write_staleness_bars ~root:bars_root sym);
  let symbol_types_path =
    _write_symbol_types ~root
      (List.map entries ~f:(fun (sym, asset_type, _) -> (sym, asset_type)))
  in
  let sectors_csv_path =
    _write_sectors_csv ~root
      (List.map entries ~f:(fun (sym, _, _) -> (sym, "Tech")))
  in
  let inventory_path =
    _write_inventory_with_end_dates ~root
      (List.map entries ~f:(fun (sym, _, end_date) -> (sym, end_date)))
  in
  let config =
    {
      (BEU.default_config ~bars_root ~symbol_types_path ~sectors_csv_path
         ~inventory_path)
      with
      max_staleness_trading_days;
    }
  in
  (root, config)

let _build_staleness_or_fail ~config =
  match BEU.build_with_staleness_report ~date:_staleness_build_date ~config with
  | Ok result -> result
  | Error err -> assert_failure ("build failed: " ^ Status.show err)

let _build_or_fail ~config =
  match BEU.build ~date:_build_date ~config with
  | Ok snapshot -> snapshot
  | Error err -> assert_failure ("build failed: " ^ Status.show err)

let _symbols snapshot = List.map snapshot.entries ~f:(fun e -> e.symbol)

(* ---------------------------------------------------------------------- *)
(* Tests                                                                   *)
(* ---------------------------------------------------------------------- *)

(* min_price boundary: spec floor is 5.0. A symbol at exactly 5.0 is kept; a
   symbol at 4.99 is dropped. Both clear the dollar-volume floor (high volume).
   KEEP at 5.0 needs 5.0 * volume >= 1M ⇒ volume 1M gives 5M. *)
let test_min_price_boundary _ =
  let specs =
    [
      _spec "ATFLOOR" ~close:5.0 ~volume:1_000_000;
      _spec "BELOW" ~close:4.99 ~volume:1_000_000;
    ]
  in
  let root, config = _setup ~specs in
  let snapshot = _build_or_fail ~config in
  _cleanup_dir root;
  assert_that (_symbols snapshot) (elements_are [ equal_to "ATFLOOR" ])

(* min_avg_dollar_volume: spec floor is 1_000_000.0. ABOVE (50 * 100k = 5M)
   kept; BELOW (50 * 10k = 500k) dropped. Both clear the price floor. *)
let test_min_dollar_volume_gate _ =
  let specs =
    [
      _spec "ABOVE" ~close:50.0 ~volume:100_000;
      _spec "BELOWADV" ~close:50.0 ~volume:10_000;
    ]
  in
  let root, config = _setup ~specs in
  let snapshot = _build_or_fail ~config in
  _cleanup_dir root;
  assert_that (_symbols snapshot) (elements_are [ equal_to "ABOVE" ])

(* min_window_bars: a symbol with only 5 trailing bars is dropped even though
   its per-bar dollar volume clears the floor. *)
let test_min_window_bars_gate _ =
  let specs =
    [
      _spec "DENSE" ~close:50.0 ~volume:1_000_000 ~n_bars:60;
      _spec "SPARSE" ~close:50.0 ~volume:1_000_000 ~n_bars:5;
    ]
  in
  let root, config = _setup ~specs in
  let snapshot = _build_or_fail ~config in
  _cleanup_dir root;
  assert_that (_symbols snapshot) (elements_are [ equal_to "DENSE" ])

(* Asset-type / junk filters: a common stock and an ADR are kept; an ETF, a
   preferred share, and a REIT (sector = "Real Estate") are dropped. Output is
   rank-ordered by dollar volume; CMN (close 80) ranks above the ADR (close 50). *)
let test_asset_type_and_junk_filters _ =
  let specs =
    [
      _spec "CMN" ~close:80.0 ~volume:1_000_000 ~asset_type:_common;
      _spec "ADRX" ~close:50.0 ~volume:1_000_000 ~asset_type:_adr;
      _spec "ETFX" ~close:90.0 ~volume:1_000_000 ~asset_type:_etf;
      _spec "PFD" ~close:70.0 ~volume:1_000_000 ~asset_type:_preferred;
      _spec "REITX" ~close:60.0 ~volume:1_000_000 ~asset_type:_common
        ~sector:"Real Estate";
    ]
  in
  let root, config = _setup ~specs in
  let snapshot = _build_or_fail ~config in
  _cleanup_dir root;
  assert_that (_symbols snapshot)
    (elements_are [ equal_to "CMN"; equal_to "ADRX" ])

(* No top-N truncation: K eligible common stocks ⇒ exactly K entries, all of
   them, regardless of count. Here K = 6. *)
let test_no_size_cap _ =
  let specs =
    List.init 6 ~f:(fun i ->
        _spec (Printf.sprintf "SYM%d" i)
          ~close:(Float.of_int (10 + i))
          ~volume:1_000_000)
  in
  let root, config = _setup ~specs in
  let snapshot = _build_or_fail ~config in
  _cleanup_dir root;
  assert_that snapshot
    (all_of
       [
         field (fun s -> s.size) (equal_to 6);
         field (fun s -> List.length s.entries) (equal_to 6);
       ])

(* Equal weight 1/K and total weight ≈ 1.0 (K = 4). *)
let test_equal_weight _ =
  let specs =
    List.init 4 ~f:(fun i ->
        _spec (Printf.sprintf "EQ%d" i)
          ~close:(Float.of_int (20 + i))
          ~volume:1_000_000)
  in
  let root, config = _setup ~specs in
  let snapshot = _build_or_fail ~config in
  _cleanup_dir root;
  assert_that snapshot
    (all_of
       [
         field
           (fun s -> List.map s.entries ~f:(fun e -> e.weight))
           (elements_are
              [
                float_equal ~epsilon:1e-9 0.25;
                float_equal ~epsilon:1e-9 0.25;
                float_equal ~epsilon:1e-9 0.25;
                float_equal ~epsilon:1e-9 0.25;
              ]);
         field
           (fun s -> Snapshot.total_weight s)
           (float_equal ~epsilon:1e-9 1.0);
       ])

(* default_config is a keep-all no-op: with min_price = 0 and
   min_avg_dollar_volume = 0 and reit_policy = Include and
   exclude_preferred = false, a penny stock + a preferred + a REIT all survive
   (only the equity-like filter, which drops ETFs, still applies). K = 3. *)
let test_default_config_keeps_all _ =
  let specs =
    [
      _spec "PENNY" ~close:0.10 ~volume:1;
      _spec "PFD2" ~close:70.0 ~volume:1 ~asset_type:_preferred;
      _spec "REIT2" ~close:60.0 ~volume:1 ~sector:"Real Estate";
    ]
  in
  let root, _spec_cfg = _setup ~specs in
  let bars_root = Filename.concat root "bars" in
  let config =
    BEU.default_config ~bars_root
      ~symbol_types_path:(Filename.concat root "symbol_types.sexp")
      ~sectors_csv_path:(Filename.concat root "sectors.csv")
      ~inventory_path:(Filename.concat root "inventory.sexp")
  in
  let snapshot = _build_or_fail ~config in
  _cleanup_dir root;
  assert_that snapshot (field (fun s -> s.size) (equal_to 3))

(* Empty universe (every symbol dropped by the gates) is a Failed_precondition
   error, not an empty snapshot. All symbols are sub-price penny stocks. *)
let test_empty_universe_is_error _ =
  let specs =
    [
      _spec "P1" ~close:1.0 ~volume:1_000_000;
      _spec "P2" ~close:2.0 ~volume:1_000_000;
    ]
  in
  let root, config = _setup ~specs in
  let result = BEU.build ~date:_build_date ~config in
  _cleanup_dir root;
  assert_that result (is_error_with Status.Failed_precondition)

(* Determinism: two builds of the same fixture are identical. *)
let test_determinism _ =
  let specs =
    [
      _spec "AAA" ~close:80.0 ~volume:1_000_000;
      _spec "BBB" ~close:50.0 ~volume:1_000_000;
    ]
  in
  let root, config = _setup ~specs in
  let s1 = _build_or_fail ~config in
  let s2 = _build_or_fail ~config in
  _cleanup_dir root;
  assert_that s2 (equal_to s1)

(* Entries carry avg_dollar_volume = Some (close * volume) and the live-build
   tag: synthetic = false, aggregate_period_return = 0.0. *)
let test_entry_metadata _ =
  let specs = [ _spec "ONE" ~close:50.0 ~volume:1_000_000 ] in
  let root, config = _setup ~specs in
  let snapshot = _build_or_fail ~config in
  _cleanup_dir root;
  assert_that snapshot
    (all_of
       [
         field
           (fun s -> List.map s.entries ~f:(fun e -> e.avg_dollar_volume))
           (elements_are
              [ is_some_and (float_equal ~epsilon:1.0 50_000_000.0) ]);
         field
           (fun s -> List.map s.entries ~f:(fun e -> e.synthetic))
           (elements_are [ equal_to false ]);
         field (fun s -> s.aggregate_period_return) (float_equal 0.0);
       ])

(* Dates relative to the Thursday 2020-05-28 staleness build date. *)
let _wed = Date.create_exn ~y:2020 ~m:Month.May ~d:27 (* 1 trading day late *)
let _tue = Date.create_exn ~y:2020 ~m:Month.May ~d:26 (* 2 trading days late *)
let _mon = Date.create_exn ~y:2020 ~m:Month.May ~d:25 (* 3 trading days late *)

(* Parity: at max_staleness_trading_days = 0 a symbol whose last bar is one
   trading day stale (Wed, the day before the Thursday build date) is excluded,
   while a same-day (Thursday) symbol is kept — exactly the pre-tolerance
   behaviour the default must preserve. *)
let test_staleness_default_zero_excludes_one_day_stale _ =
  let entries =
    [ ("FRESH", _common, _staleness_build_date); ("STALE1D", _common, _wed) ]
  in
  let root, config = _setup_staleness ~max_staleness_trading_days:0 ~entries in
  let snapshot, _report = _build_staleness_or_fail ~config in
  _cleanup_dir root;
  assert_that (_symbols snapshot) (elements_are [ equal_to "FRESH" ])

(* Tolerance includes within budget: at max_staleness_trading_days = 2, symbols
   stale by 1 and 2 trading days survive, while a 3-trading-day-stale symbol is
   still dropped. Output is rank-ordered by dollar volume (all equal here), so
   ties fall back to inventory order: FRESH, STALE1D, STALE2D. *)
let test_staleness_tolerance_includes_within_budget _ =
  let entries =
    [
      ("FRESH", _common, _staleness_build_date);
      ("STALE1D", _common, _wed);
      ("STALE2D", _common, _tue);
      ("STALE3D", _common, _mon);
    ]
  in
  let root, config = _setup_staleness ~max_staleness_trading_days:2 ~entries in
  let snapshot, _report = _build_staleness_or_fail ~config in
  _cleanup_dir root;
  assert_that
    (List.sort (_symbols snapshot) ~compare:String.compare)
    (elements_are [ equal_to "FRESH"; equal_to "STALE1D"; equal_to "STALE2D" ])

(* Observability: the staleness report counts symbols excluded specifically for
   stale data and carries a sample of their tickers, in inventory order. At
   tolerance 0, STALE1D and STALE3D (both equity-like, both past the budget) are
   reported; the ETF is junk and not counted as a staleness exclusion. *)
let test_staleness_report_counts_and_samples _ =
  let entries =
    [
      ("FRESH", _common, _staleness_build_date);
      ("STALE1D", _common, _wed);
      ("STALEJUNK", _etf, _tue);
      ("STALE3D", _common, _mon);
    ]
  in
  let root, config = _setup_staleness ~max_staleness_trading_days:0 ~entries in
  let _snapshot, report = _build_staleness_or_fail ~config in
  _cleanup_dir root;
  assert_that report
    (all_of
       [
         field (fun r -> r.BEU.excluded_count) (equal_to 2);
         field
           (fun r -> r.BEU.sample)
           (elements_are [ equal_to "STALE1D"; equal_to "STALE3D" ]);
       ])

(* Asset-type blocklist wiring: when armed with a blocklist containing FTHY, the
   mislabelled bond-CEF is dropped even though EODHD tags it "Common Stock" and
   it clears every liquidity gate. The genuine common stock survives. *)
let test_blocklist_drops_mislabelled_symbol _ =
  let specs =
    [
      _spec "AAPL" ~close:80.0 ~volume:1_000_000 ~asset_type:_common;
      _spec "FTHY" ~close:20.0 ~volume:1_000_000 ~asset_type:_common;
    ]
  in
  let root, spec_cfg = _setup ~specs in
  let config =
    {
      spec_cfg with
      BEU.asset_type_blocklist =
        Universe.Asset_type_blocklist.of_entries
          [
            {
              Universe.Asset_type_blocklist.symbol = "FTHY";
              category = Universe.Asset_type_blocklist.Bond_cef;
            };
          ];
    }
  in
  let snapshot = _build_or_fail ~config in
  _cleanup_dir root;
  assert_that (_symbols snapshot) (elements_are [ equal_to "AAPL" ])

(* Empty blocklist (the default) is a no-op: both symbols survive, identical to
   the pre-blocklist behaviour. *)
let test_empty_blocklist_is_noop _ =
  let specs =
    [
      _spec "AAA" ~close:80.0 ~volume:1_000_000;
      _spec "FTHY" ~close:20.0 ~volume:1_000_000;
    ]
  in
  let root, config = _setup ~specs in
  let snapshot = _build_or_fail ~config in
  _cleanup_dir root;
  assert_that
    (List.sort (_symbols snapshot) ~compare:String.compare)
    (elements_are [ equal_to "AAA"; equal_to "FTHY" ])

(* Issue #3136. Each name's split is dated after the build date and confirmed by
   the raw close on 2021-06-02, so stored volume is restated by [factor]. The
   $1M gate sees [close * volume] on the legacy basis and that divided by
   [factor] on true dollars. [KEEP] has no splits.csv. *)
let _add_later_split ~bars_root sym ~factor =
  let after = 100.0 /. factor in
  Out_channel.with_file (_bars_path ~root:bars_root sym) ~append:true
    ~f:(fun oc ->
      Out_channel.fprintf oc
        "2021-06-01,100,100,100,100,100,1000\n\
         2021-06-02,%.2f,%.2f,%.2f,%.2f,%.2f,1000\n"
        after after after after after);
  Corporate_actions.write_splits ~data_dir:(Fpath.v bars_root) sym
    [ { date = Date.create_exn ~y:2021 ~m:Month.Jun ~d:2; factor } ]

(* Legacy scores: KEEP 5M, FWD 5M (true 250k), REV 800k (true 8M), JUNK 5e11
   per bar (above the 2e11 cap). *)
let _setup_basis_fixture () =
  let root, config =
    _setup
      ~specs:
        [
          _spec "KEEP" ~close:50.0 ~volume:100_000;
          _spec "FWD" ~close:100.0 ~volume:50_000;
          _spec "REV" ~close:100.0 ~volume:8_000;
          _spec "JUNK" ~close:500.0 ~volume:1_000_000_000;
        ]
  in
  let written =
    Result.all_unit
      [
        _add_later_split ~bars_root:config.bars_root "FWD" ~factor:20.0;
        _add_later_split ~bars_root:config.bars_root "REV" ~factor:0.1;
      ]
  in
  assert_that written is_ok;
  (root, config)

let _sorted_symbols snapshot =
  List.sort (_symbols snapshot) ~compare:String.compare

let test_default_basis_is_legacy _ =
  let root, config = _setup_basis_fixture () in
  let snapshot = _build_or_fail ~config in
  _cleanup_dir root;
  assert_that (_sorted_symbols snapshot)
    (elements_are [ equal_to "FWD"; equal_to "JUNK"; equal_to "KEEP" ])

(* FWD (later forward split) and JUNK (implausible bars) drop, REV (later
   reverse split) enters, and both the order and the emitted scores are on true
   dollars: REV (8M) now ranks above KEEP (5M, unchanged). *)
let test_true_dollar_basis_gates_on_dollars_traded _ =
  let root, config = _setup_basis_fixture () in
  let snapshot =
    _build_or_fail
      ~config:
        { config with dollar_volume = Dollar_volume_basis.true_dollars_config }
  in
  _cleanup_dir root;
  assert_that snapshot.entries
    (elements_are
       [
         all_of
           [
             field (fun e -> e.symbol) (equal_to "REV");
             field
               (fun e -> e.avg_dollar_volume)
               (is_some_and (float_equal ~epsilon:1.0 8_000_000.0));
           ];
         all_of
           [
             field (fun e -> e.symbol) (equal_to "KEEP");
             field
               (fun e -> e.avg_dollar_volume)
               (is_some_and (float_equal ~epsilon:1.0 5_000_000.0));
           ];
       ])

(* A 10:1 split inside the trailing window, nothing after the build date: 20
   bars at close 100, then 30 from the split day at close 10, all on the
   restated volume. Legacy averages (20 * 20M + 30 * 2M) / 50 = 9.2M; true
   dollars divide the 20 earlier bars by 10, giving 2M. *)
let _write_in_window_split ~bars_root sym =
  let split_date = Date.create_exn ~y:2020 ~m:Month.Apr ~d:30 in
  let rows =
    List.init 50 ~f:(fun i ->
        let date = Date.add_days split_date (i - 20) in
        let close = if i < 20 then 100 else 10 in
        Printf.sprintf "%s,%d,%d,%d,%d,%d,200000\n" (Date.to_string date) close
          close close close close)
  in
  Out_channel.write_all
    (_bars_path ~root:bars_root sym)
    ~data:
      ("date,open,high,low,close,adjusted_close,volume\n" ^ String.concat rows);
  Corporate_actions.write_splits ~data_dir:(Fpath.v bars_root) sym
    [ { date = split_date; factor = 10.0 } ]

let _scores ~config ~dollar_volume =
  List.map (_build_or_fail ~config:{ config with BEU.dollar_volume }).entries
    ~f:(fun e -> e.avg_dollar_volume)

let test_split_inside_window_changes_current_date_score _ =
  let root, config = _setup ~specs:[ _spec "INWIN" ] in
  assert_that (_write_in_window_split ~bars_root:config.bars_root "INWIN") is_ok;
  let legacy =
    _scores ~config ~dollar_volume:Dollar_volume_basis.legacy_config
  in
  let true_dollars =
    _scores ~config ~dollar_volume:Dollar_volume_basis.true_dollars_config
  in
  _cleanup_dir root;
  assert_that (legacy, true_dollars)
    (all_of
       [
         field fst
           (elements_are [ is_some_and (float_equal ~epsilon:1.0 9_200_000.0) ]);
         field snd
           (elements_are [ is_some_and (float_equal ~epsilon:1.0 2_000_000.0) ]);
       ])

let _run_symbols ~root ~(config : BEU.config) ~true_dollar_volume =
  let output_path = Filename.concat root "out.sexp" in
  (* The runner reads symbol_types.sexp and sectors.csv from [csv_data_dir]. *)
  let (run : Runner.result Status.status_or) =
    Runner.run ~inventory_path:config.inventory_path
      ~csv_data_dir:config.bars_root ~date:_build_date ~min_price:5.0
      ~min_avg_dollar_volume:1_000_000.0 ~max_staleness_trading_days:0
      ~true_dollar_volume ~output_path
  in
  Result.bind run ~f:(fun _ -> Snapshot.load ~path:output_path)
  |> Result.map ~f:_sorted_symbols

let test_runner_passes_basis_to_config _ =
  let root, config = _setup_basis_fixture () in
  List.iter [ "symbol_types.sexp"; "sectors.csv" ] ~f:(fun name ->
      Out_channel.write_all
        (Filename.concat config.bars_root name)
        ~data:(In_channel.read_all (Filename.concat root name)));
  let legacy = _run_symbols ~root ~config ~true_dollar_volume:false in
  let true_dollars = _run_symbols ~root ~config ~true_dollar_volume:true in
  _cleanup_dir root;
  assert_that (legacy, true_dollars)
    (all_of
       [
         field fst
           (is_ok_and_holds
              (elements_are
                 [ equal_to "FWD"; equal_to "JUNK"; equal_to "KEEP" ]));
         field snd
           (is_ok_and_holds (elements_are [ equal_to "KEEP"; equal_to "REV" ]));
       ])

let suite =
  "Build_eligible_universe"
  >::: [
         "test_min_price_boundary" >:: test_min_price_boundary;
         "test_min_dollar_volume_gate" >:: test_min_dollar_volume_gate;
         "test_min_window_bars_gate" >:: test_min_window_bars_gate;
         "test_asset_type_and_junk_filters" >:: test_asset_type_and_junk_filters;
         "test_no_size_cap" >:: test_no_size_cap;
         "test_equal_weight" >:: test_equal_weight;
         "test_default_config_keeps_all" >:: test_default_config_keeps_all;
         "test_empty_universe_is_error" >:: test_empty_universe_is_error;
         "test_determinism" >:: test_determinism;
         "test_entry_metadata" >:: test_entry_metadata;
         "test_staleness_default_zero_excludes_one_day_stale"
         >:: test_staleness_default_zero_excludes_one_day_stale;
         "test_staleness_tolerance_includes_within_budget"
         >:: test_staleness_tolerance_includes_within_budget;
         "test_staleness_report_counts_and_samples"
         >:: test_staleness_report_counts_and_samples;
         "test_blocklist_drops_mislabelled_symbol"
         >:: test_blocklist_drops_mislabelled_symbol;
         "test_empty_blocklist_is_noop" >:: test_empty_blocklist_is_noop;
         "test_default_basis_is_legacy" >:: test_default_basis_is_legacy;
         "test_true_dollar_basis_gates_on_dollars_traded"
         >:: test_true_dollar_basis_gates_on_dollars_traded;
         "test_split_inside_window_changes_current_date_score"
         >:: test_split_inside_window_changes_current_date_score;
         "test_runner_passes_basis_to_config"
         >:: test_runner_passes_basis_to_config;
       ]

let () = run_test_tt_main suite
