(** Tests for the splice-rescale option of {!Weinstein_strategy.Ad_bars} (issue
    #3834): off leaves the composed bars untouched; on scales only the Synthetic
    bars the composition keeps, by a factor fitted over the last
    [calibration_days] overlapping days before the join. *)

open OUnit2
open Core
open Matchers
module Ad_bars = Weinstein_strategy.Ad_bars

let _bar date advancing declining : Macro.ad_bar =
  { Macro.date = Date.of_string date; advancing; declining }

(* Write [bars] as the [<prefix>_advn.csv] / [<prefix>_decln.csv] pair. *)
let _write_pair ~breadth ~prefix (bars : Macro.ad_bar list) =
  let line (b : Macro.ad_bar) n =
    sprintf "%s, %d\n" (Date.to_string_iso8601_basic b.date) n
  in
  let write suffix f =
    Out_channel.write_all
      (Filename.concat breadth (prefix ^ suffix))
      ~data:(String.concat (List.map bars ~f:(fun b -> line b (f b))))
  in
  write "_advn.csv" (fun b -> b.advancing);
  write "_decln.csv" (fun b -> b.declining)

let _with_breadth ~unicorn ~synthetic f =
  let data_dir = Core_unix.mkdtemp "/tmp/test_ad_bars_splice_rescale" in
  Fun.protect
    ~finally:(fun () ->
      ignore (Core_unix.system (sprintf "rm -rf %s" data_dir) : _))
    (fun () ->
      let breadth = Filename.concat data_dir "breadth" in
      Core_unix.mkdir breadth;
      _write_pair ~breadth ~prefix:"nyse" unicorn;
      _write_pair ~breadth ~prefix:"synthetic" synthetic;
      f data_dir)

(* Absolute daily nets (|advancing - declining|), Unicorn vs Synthetic: 100 vs
   25 on 2019-01-02 and 2019-01-03, then 100 vs 40 on 2019-01-14 and 50 vs 10
   on 2019-01-15, the last Unicorn day. Unicorn has an 11-day hole (2019-01-03
   -> 2019-01-14); Synthetic also has one day inside it and one tail day after
   the join. *)
let _unicorn =
  [
    _bar "2019-01-02" 250 150;
    _bar "2019-01-03" 200 100;
    _bar "2019-01-14" 100 200;
    _bar "2019-01-15" 175 125;
  ]

let _synthetic =
  [
    _bar "2019-01-02" 60 35;
    _bar "2019-01-03" 70 45;
    _bar "2019-01-08" 11 9;
    _bar "2019-01-14" 30 70;
    _bar "2019-01-15" 55 45;
    _bar "2019-01-16" 10 20;
  ]

let _load ~rescale data_dir =
  Ad_bars.load_with ~rescale
    ~max_interior_gap_days:Ad_bars.default_max_interior_gap_days ~data_dir

let _on calibration_days : Ad_bars.rescale =
  { enabled = true; calibration_days }

let test_off_is_identical _ =
  _with_breadth ~unicorn:_unicorn ~synthetic:_synthetic (fun data_dir ->
      let off = _load ~rescale:Ad_bars.no_rescale data_dir in
      assert_that off
        (all_of
           [
             equal_to (Ad_bars.load ~data_dir);
             elements_are
               [
                 equal_to (_bar "2019-01-02" 250 150);
                 equal_to (_bar "2019-01-03" 200 100);
                 equal_to (_bar "2019-01-08" 11 9);
                 equal_to (_bar "2019-01-14" 100 200);
                 equal_to (_bar "2019-01-15" 175 125);
                 equal_to (_bar "2019-01-16" 10 20);
               ];
           ]))

(* Window 2 covers 2019-01-14 and 2019-01-15: k = (100 + 50) / (40 + 10) = 3. The hole fill and the tail bar are scaled; Unicorn bars are not. *)
let test_on_scales_only_synthetic_fills _ =
  _with_breadth ~unicorn:_unicorn ~synthetic:_synthetic (fun data_dir ->
      assert_that
        (_load ~rescale:(_on 2) data_dir)
        (elements_are
           [
             equal_to (_bar "2019-01-02" 250 150);
             equal_to (_bar "2019-01-03" 200 100);
             equal_to (_bar "2019-01-08" 33 27);
             equal_to (_bar "2019-01-14" 100 200);
             equal_to (_bar "2019-01-15" 175 125);
             equal_to (_bar "2019-01-16" 30 60);
           ]))

let test_factor_window_shorter_than_overlap _ =
  assert_that
    (Ad_bars.splice_rescale_factor ~calibration_days:2 ~unicorn:_unicorn
       ~synthetic:_synthetic)
    (is_some_and (float_equal 3.0))

(* A window wider than the 4-day overlap uses all of it:
   (100 + 100 + 100 + 50) / (25 + 25 + 40 + 10) = 3.5. The Synthetic
   2019-01-08 and 2019-01-16 rows have no Unicorn twin and are not counted. *)
let test_factor_window_longer_than_overlap _ =
  assert_that
    (Ad_bars.splice_rescale_factor
       ~calibration_days:Ad_bars.default_splice_rescale_calibration_days
       ~unicorn:_unicorn ~synthetic:_synthetic)
    (is_some_and (float_equal 3.5))

let test_factor_none_without_fit _ =
  assert_that
    ( Ad_bars.splice_rescale_factor ~calibration_days:0 ~unicorn:_unicorn
        ~synthetic:_synthetic,
      Ad_bars.splice_rescale_factor ~calibration_days:2 ~unicorn:[]
        ~synthetic:_synthetic,
      Ad_bars.splice_rescale_factor ~calibration_days:2 ~unicorn:_unicorn
        ~synthetic:[ _bar "2019-01-16" 10 20 ],
      Ad_bars.splice_rescale_factor ~calibration_days:2 ~unicorn:_unicorn
        ~synthetic:[ _bar "2019-01-15" 50 50 ] )
    (equal_to (None, None, None, None))

(* Enabled but no overlap to fit on: the tail stays unscaled. *)
let test_on_without_overlap_is_unscaled _ =
  let unicorn = [ _bar "2019-01-14" 100 200 ] in
  let synthetic = [ _bar "2019-01-16" 10 20 ] in
  _with_breadth ~unicorn ~synthetic (fun data_dir ->
      assert_that
        (_load ~rescale:(_on 2) data_dir)
        (equal_to [ _bar "2019-01-14" 100 200; _bar "2019-01-16" 10 20 ]))

let test_rescale_sexp_defaults _ =
  assert_that
    ( Ad_bars.rescale_of_sexp (Sexp.of_string "((enabled true))"),
      Ad_bars.rescale_of_sexp (Sexp.of_string "()") )
    (equal_to
       ( ({
            enabled = true;
            calibration_days = Ad_bars.default_splice_rescale_calibration_days;
          }
           : Ad_bars.rescale),
         Ad_bars.no_rescale ))

let test_default_config_is_off _ =
  let config =
    Weinstein_strategy.default_config ~universe:[] ~index_symbol:"GSPC.INDX"
  in
  assert_that config.ad_splice_rescale
    (all_of
       [
         equal_to Ad_bars.no_rescale;
         field (fun (r : Ad_bars.rescale) -> r.enabled) (equal_to false);
       ])

(* The shared loader of the runner and the weekly-picks macro honours the config:
   armed, it returns the scaled bars; the default config returns [Ad_bars.load]. *)
let test_config_loader_honours_rescale _ =
  let default =
    Weinstein_strategy.default_config ~universe:[] ~index_symbol:"GSPC.INDX"
  in
  let armed = { default with ad_splice_rescale = _on 2 } in
  _with_breadth ~unicorn:_unicorn ~synthetic:_synthetic (fun data_dir ->
      assert_that
        ( Weinstein_strategy.load_ad_bars ~config:armed ~data_dir,
          Weinstein_strategy.load_ad_bars ~config:default ~data_dir )
        (all_of
           [
             field fst
               (equal_to
                  [
                    _bar "2019-01-02" 250 150;
                    _bar "2019-01-03" 200 100;
                    _bar "2019-01-08" 33 27;
                    _bar "2019-01-14" 100 200;
                    _bar "2019-01-15" 175 125;
                    _bar "2019-01-16" 30 60;
                  ]);
             field snd (equal_to (Ad_bars.load ~data_dir));
           ]))

let suite =
  "ad_bars_splice_rescale"
  >::: [
         "off: bars identical to load" >:: test_off_is_identical;
         "on: only Synthetic fills scaled, by the window k"
         >:: test_on_scales_only_synthetic_fills;
         "factor: window shorter than the overlap"
         >:: test_factor_window_shorter_than_overlap;
         "factor: window longer than the overlap uses all of it"
         >:: test_factor_window_longer_than_overlap;
         "factor: None for calibration_days < 1, no Unicorn, no overlap, flat \
          nets" >:: test_factor_none_without_fit;
         "on: no overlap leaves the tail unscaled"
         >:: test_on_without_overlap_is_unscaled;
         "rescale sexp: calibration_days defaults to 504"
         >:: test_rescale_sexp_defaults;
         "default config: splice rescale off" >:: test_default_config_is_off;
         "load_ad_bars: armed config scales, default equals load"
         >:: test_config_loader_honours_rescale;
       ]

let () = run_test_tt_main suite
