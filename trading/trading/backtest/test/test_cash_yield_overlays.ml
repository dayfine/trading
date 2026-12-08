(** Config pins for the #3137 cash yield (the default-on flip, R2 axis
    reachability), plus the committed T-bill series.

    Default: the committed 3-month T-bill series with a 10 bp fee (flipped on as
    an accounting change after the paired 26y implementation check); an explicit
    [No_yield] override restores the pre-#3137 price-only basis. R2: both fields
    resolve through the real [Overlay_validator.apply_overrides] (the sweep /
    WF-CV path), including a variant-to-variant override. The committed
    [macro/tbill_3m_dtb3.csv] (FRED DTB3) parses and covers the full 26y window
    from 2000-01-03. The part-2 [dividend_crediting] flag and the #3173
    [split_dividend_guard] get the same default / R2 pins (both default-on since
    the rebaseline-v12 flip). *)

open OUnit2
open Core
open Matchers
open Status_matchers
module Cash_yield = Trading_simulation_cash_yield.Cash_yield

let _default_config () =
  Weinstein_strategy.default_config ~universe:[ "GOOG" ] ~index_symbol:"GSPCX"

let _after overlays =
  Backtest.Overlay_validator.apply_overrides (_default_config ())
    (List.map overlays ~f:Sexp.of_string)

let _fields (c : Weinstein_strategy.config) = (c.cash_yield, c.cash_yield_fee_bp)

(* Exercise absent-field deserialization, not just the constructor defaults. *)
let test_omitted_income_flags_default_on _ =
  let sexp = Weinstein_strategy.sexp_of_config (_default_config ()) in
  let fields =
    match sexp with
    | Sexp.List fields -> fields
    | Sexp.Atom _ -> failwith "expected config record"
  in
  let legacy =
    Sexp.List
      (List.filter fields ~f:(function
        | Sexp.List (Sexp.Atom name :: _) ->
            not
              (List.mem
                 [ "dividend_crediting"; "split_dividend_guard" ]
                 name ~equal:String.equal)
        | _ -> true))
  in
  let config = Weinstein_strategy.config_of_sexp legacy in
  assert_that
    (config.dividend_crediting, config.split_dividend_guard)
    (equal_to (true, true))

let test_default_is_tbill_series _ =
  assert_that
    [
      _fields (_default_config ());
      _fields (_after [ "((cash_yield No_yield))" ]);
    ]
    (elements_are
       [
         equal_to
           ( Cash_yield.Series "macro/tbill_3m_dtb3.csv",
             Cash_yield.default_fee_bp );
         equal_to (Cash_yield.No_yield, Cash_yield.default_fee_bp);
       ])

let test_axis_resolves_via_overlay_validator _ =
  assert_that
    [
      _fields (_after [ "((cash_yield (Constant 4.5)))" ]);
      _fields
        (_after
           [
             "((cash_yield (Constant 4.5)))";
             "((cash_yield (Series macro/tbill_3m_dtb3.csv)) \
              (cash_yield_fee_bp 35))";
           ]);
    ]
    (elements_are
       [
         equal_to (Cash_yield.Constant 4.5, Cash_yield.default_fee_bp);
         equal_to (Cash_yield.Series "macro/tbill_3m_dtb3.csv", 35.0);
       ])

(* The committed series, read the way the runner resolves it (relative to
   [TRADING_DATA_DIR], which tests point at [trading/test_data/]). *)
(* #3137 part 2: [dividend_crediting] defaults on (the rebaseline-v12 flip) and
   is an axis via the real [Overlay_validator] (R2): [false] restores the
   pre-#3137 basis, and a later override turns it back on. *)
let test_dividend_crediting_default_on_and_axis _ =
  let flag (c : Weinstein_strategy.config) = c.dividend_crediting in
  assert_that
    [
      flag (_default_config ());
      flag (_after [ "((dividend_crediting false))" ]);
      flag
        (_after
           [ "((dividend_crediting false))"; "((dividend_crediting true))" ]);
    ]
    (elements_are [ equal_to true; equal_to false; equal_to true ])

(* #3173: [split_dividend_guard] defaults on (the rebaseline-v12 flip), is an
   axis via the real [Overlay_validator] (R2), and arms
   [Panel_corporate_actions.split_guard] only when on. *)
let test_split_dividend_guard_default_on_and_axis _ =
  let flag (c : Weinstein_strategy.config) = c.split_dividend_guard in
  let armed config =
    Option.is_some
      (Backtest.Panel_corporate_actions.split_guard ~config
         ~data_dir:(Fpath.v "/nonexistent"))
  in
  let off = _after [ "((split_dividend_guard false))" ] in
  let back_on =
    _after [ "((split_dividend_guard false))"; "((split_dividend_guard true))" ]
  in
  assert_that
    [
      (flag (_default_config ()), armed (_default_config ()));
      (flag off, armed off);
      (flag back_on, armed back_on);
    ]
    (elements_are
       [ equal_to (true, true); equal_to (false, false); equal_to (true, true) ])

(* The default (guard on) with no corporate-action files under the data dir
   keeps a detected split and counts the symbol in [no_files] — never a
   failure, so a fixture without vendor files applies splits as before. *)
let test_split_guard_default_no_files_keeps_split _ =
  let ca =
    Backtest.Panel_corporate_actions.create ~config:(_default_config ())
      ~data_dir:(Fpath.v "/nonexistent")
  in
  let kept =
    Option.map ca.split_guard ~f:(fun g ->
        (* [let] fixes the order: tuple components evaluate right to left. *)
        let factor =
          Split_dividend_guard.filter g ~symbol:"GOOG"
            ~date:(Date.of_string "2022-07-18")
            ~prev_close:2_255.34 (Some 20.0)
        in
        (factor, Split_dividend_guard.counts g))
  in
  assert_that kept
    (is_some_and
       (pair
          (is_some_and (float_equal 20.0))
          (all_of
             [
               field
                 (fun (c : Split_dividend_guard.counts) -> c.rejected)
                 (equal_to 0);
               field
                 (fun (c : Split_dividend_guard.counts) -> c.no_files)
                 (equal_to 1);
             ])))

(* Unarmed, the strategy's bar reader is handed back physically unchanged;
   armed, it carries the guard. The end-of-run line names both counts. *)
let test_split_guard_reader_and_summary _ =
  let reader = Weinstein_strategy.Bar_reader.empty () in
  let guard = Split_dividend_guard.of_data_dir ~data_dir:(Fpath.v "/x") () in
  let module P = Backtest.Panel_corporate_actions in
  assert_that
    ( phys_equal (P.guard_bar_reader None reader) reader,
      Option.is_some
        (Weinstein_strategy.Bar_reader.split_guard
           (P.guard_bar_reader (Some guard) reader)),
      P.split_guard_summary guard )
    (equal_to
       (true, true, "Panel_runner: split_dividend_guard rejected=0 no_files=0"))

(* #3174: [ex_dividend_stop_adjust] defaults off (R1), is an axis via the real
   [Overlay_validator] (R2), and arms [Panel_corporate_actions.create]'s
   reducer only when on. *)
let test_ex_dividend_stop_adjust_default_off_and_axis _ =
  let flag (c : Weinstein_strategy.config) = c.ex_dividend_stop_adjust in
  let armed config =
    Option.is_some
      (Backtest.Panel_corporate_actions.create ~config
         ~data_dir:(Fpath.v "/nonexistent"))
        .ex_dividend_stops
  in
  let on = _after [ "((ex_dividend_stop_adjust true))" ] in
  let off =
    _after
      [
        "((ex_dividend_stop_adjust true))"; "((ex_dividend_stop_adjust false))";
      ]
  in
  assert_that
    [
      (flag (_default_config ()), armed (_default_config ()));
      (flag on, armed on);
      (flag off, armed off);
    ]
    (elements_are
       [
         equal_to (false, false); equal_to (true, true); equal_to (false, false);
       ])

(* Both flags off: the bar reader is handed back physically unchanged. The
   reducer alone attaches only the reducer. The end-of-run line names all
   three counts. *)
let test_arm_bar_reader_and_summary _ =
  let reader = Weinstein_strategy.Bar_reader.empty () in
  let eds = Ex_dividend_stop.of_data_dir ~data_dir:(Fpath.v "/x") in
  let module P = Backtest.Panel_corporate_actions in
  let armed =
    P.arm_bar_reader
      { split_guard = None; ex_dividend_stops = Some eds; split_divisor = None }
      reader
  in
  assert_that
    ( phys_equal
        (P.arm_bar_reader
           {
             split_guard = None;
             ex_dividend_stops = None;
             split_divisor = None;
           }
           reader)
        reader,
      Option.is_some (Weinstein_strategy.Bar_reader.ex_dividend_stops armed),
      Option.is_some (Weinstein_strategy.Bar_reader.split_guard armed),
      P.ex_dividend_stops_summary eds )
    (equal_to
       ( true,
         true,
         false,
         "Panel_runner: ex_dividend_stop_adjust reduced=0 skipped_no_amount=0 \
          no_files=0" ))

(* #3790: [dividend_max_price_fraction] defaults to 0.5, reads as 0.5 when the
   field is absent from a saved config, and is an axis via the real
   [Overlay_validator] (R2): [0.0] restores the pre-#3790 basis, and a later
   override sets it again. *)
let test_dividend_max_price_fraction_default_and_axis _ =
  let cap (c : Weinstein_strategy.config) = c.dividend_max_price_fraction in
  let legacy =
    match Weinstein_strategy.sexp_of_config (_default_config ()) with
    | Sexp.List fields ->
        Sexp.List
          (List.filter fields ~f:(function
            | Sexp.List (Sexp.Atom "dividend_max_price_fraction" :: _) -> false
            | _ -> true))
    | Sexp.Atom _ -> failwith "expected config record"
  in
  assert_that
    [
      cap (_default_config ());
      cap (Weinstein_strategy.config_of_sexp legacy);
      cap (_after [ "((dividend_max_price_fraction 0.0))" ]);
      cap
        (_after
           [
             "((dividend_max_price_fraction 0.0))";
             "((dividend_max_price_fraction 0.3))";
           ]);
    ]
    (elements_are
       [ float_equal 0.5; float_equal 0.5; float_equal 0.0; float_equal 0.3 ])

let test_committed_tbill_series_covers_window _ =
  let data_dir = Fpath.to_string (Data_path.default_data_dir ()) in
  let resolved =
    Cash_yield.resolve Cash_yield.default_source ~fee_bp:10.0 ~data_dir
  in
  assert_that
    (Result.map resolved ~f:(fun r ->
         let s = Option.value_exn r in
         ( Cash_yield.net_annual_pct s (Date.of_string "2000-01-03"),
           Cash_yield.net_annual_pct s (Date.of_string "2026-06-30") )))
    (is_ok_and_holds
       (pair
          (is_ok_and_holds (gt (module Float_ord) 4.0))
          (is_ok_and_holds (gt (module Float_ord) 0.0))))

let suite =
  "cash_yield_overlays"
  >::: [
         "omitted income flags deserialize as enabled"
         >:: test_omitted_income_flags_default_on;
         "default is the T-bill series; No_yield override restores price-only"
         >:: test_default_is_tbill_series;
         "axis resolves via overlay validator"
         >:: test_axis_resolves_via_overlay_validator;
         "dividend crediting default on and an axis"
         >:: test_dividend_crediting_default_on_and_axis;
         "split dividend guard default on and an axis"
         >:: test_split_dividend_guard_default_on_and_axis;
         "split guard default with no files keeps split"
         >:: test_split_guard_default_no_files_keeps_split;
         "split guard reader and summary"
         >:: test_split_guard_reader_and_summary;
         "ex-dividend stop adjust default off and an axis"
         >:: test_ex_dividend_stop_adjust_default_off_and_axis;
         "arm bar reader and summary" >:: test_arm_bar_reader_and_summary;
         "dividend max price fraction default and an axis"
         >:: test_dividend_max_price_fraction_default_and_axis;
         "committed T-bill series covers the window"
         >:: test_committed_tbill_series_covers_window;
       ]

let () = run_test_tt_main suite
