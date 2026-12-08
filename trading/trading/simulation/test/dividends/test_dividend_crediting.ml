(** Tests for {!Trading_simulation_dividends.Dividend_crediting} (issue #3137
    part 2): longs receive and shorts pay [quantity * unadjusted_amount] on the
    ex-date; only positions held when the ex-date step starts are paid; an
    ex-date between two steps is credited on the next step; a [None] amount is
    skipped and counted (never filled from [adjusted_amount]); a missing file is
    counted once; nothing before [start_date]; an amount above the
    [max_price_fraction] cap of the mark is skipped and counted (#3790) while
    real large specials are credited; a malformed file fails the step; and
    [of_data_dir] reads the real on-disk [dividends.csv]. *)

open OUnit2
open Core
open Matchers
open Status_matchers
module Dividend_crediting = Trading_simulation_dividends.Dividend_crediting
module Portfolio = Trading_portfolio.Portfolio

let _date = Date.of_string
let _cash = 1_000_000.0
let _ok_exn = function Ok v -> v | Error e -> failwith (Status.show e)

let _trade ~side ~symbol ~quantity : Trading_base.Types.trade =
  {
    id = "t-" ^ symbol;
    order_id = "o-" ^ symbol;
    symbol;
    side;
    quantity;
    price = 50.0;
    commission = 0.0;
    timestamp = Time_ns_unix.now ();
  }

(* A portfolio holding [qty] shares of each listed symbol (negative = short),
   all bought / sold at $50. *)
let _holding positions =
  List.fold positions ~init:(Portfolio.create ~initial_cash:_cash ())
    ~f:(fun p (symbol, qty) ->
      let side = if Float.(qty > 0.0) then Trading_base.Types.Buy else Sell in
      _ok_exn
        (Portfolio.apply_single_trade p
           (_trade ~side ~symbol ~quantity:(Float.abs qty))))

let _div ?(adjusted = 0.0) ex_date amount : Corporate_actions.dividend =
  {
    ex_date = _date ex_date;
    unadjusted_amount = amount;
    adjusted_amount = adjusted;
  }

(* An in-memory loader: [table] maps a symbol to its dividends; any other
   symbol has no file. [calls] counts loads per symbol. *)
let _loader ?(calls = String.Table.create ()) table symbol =
  Hashtbl.incr calls symbol;
  match List.Assoc.find table symbol ~equal:String.equal with
  | Some divs -> Ok divs
  | None -> Status.error_not_found (symbol ^ ": not fetched")

let _crediting ?calls ?(start_date = "2024-01-01") ?max_price_fraction table =
  Dividend_crediting.create ?max_price_fraction ~load:(_loader ?calls table)
    ~start_date:(_date start_date) ()

(* Run [steps] (date, portfolio-at-step-start) through one crediting state and
   return the cash change each step applied. [marks] maps a symbol to its
   current mark ([price]); absent symbols have none. *)
let _cash_changes ?(marks = []) t steps =
  let price symbol = List.Assoc.find marks symbol ~equal:String.equal in
  List.map steps ~f:(fun (date, p) ->
      let%map.Result p' =
        Dividend_crediting.step (Some t) ~date:(_date date) ~price p
      in
      p'.Portfolio.current_cash -. p.Portfolio.current_cash)
  |> Result.all

(* The step results, then the totals they left. Sequenced with [let]: a tuple
   evaluates right to left, so the totals would be read before any step ran. *)
let _changes_and_totals ?marks t steps =
  let changes = _cash_changes ?marks t steps in
  (changes, Dividend_crediting.totals t)

let _aapl_quarterly = [ ("AAPL", [ _div "2024-01-03" (Some 0.25) ]) ]

let test_long_credited_on_ex_date _ =
  let t = _crediting _aapl_quarterly in
  let p = _holding [ ("AAPL", 100.0) ] in
  assert_that
    (_changes_and_totals t
       [ ("2024-01-02", p); ("2024-01-03", p); ("2024-01-04", p) ])
    (pair
       (is_ok_and_holds
          (elements_are [ float_equal 0.0; float_equal 25.0; float_equal 0.0 ]))
       (equal_to
          ({
             long_income = 25.0;
             short_paid = 0.0;
             skipped_no_amount = 0;
             skipped_implausible = 0;
             missing_files = 0;
           }
            : Dividend_crediting.totals)))

let test_short_charged_on_ex_date _ =
  let t = _crediting [ ("XYZ", [ _div "2024-01-03" (Some 0.5) ]) ] in
  let p = _holding [ ("XYZ", -40.0) ] in
  assert_that
    (_changes_and_totals t [ ("2024-01-03", p) ])
    (pair
       (is_ok_and_holds (elements_are [ float_equal (-20.0) ]))
       (all_of
          [
            field
              (fun (x : Dividend_crediting.totals) -> x.short_paid)
              (float_equal 20.0);
            field
              (fun (x : Dividend_crediting.totals) -> x.long_income)
              (float_equal 0.0);
          ]))

(* Bought after the ex-date step: not held when that step started. *)
let test_opened_after_ex_date_gets_nothing _ =
  let t = _crediting _aapl_quarterly in
  let flat = _holding [] and held = _holding [ ("AAPL", 100.0) ] in
  assert_that
    (_cash_changes t [ ("2024-01-03", flat); ("2024-01-04", held) ])
    (is_ok_and_holds (elements_are [ float_equal 0.0; float_equal 0.0 ]))

(* Sold before the ex-date step: no longer held when that step started. *)
let test_closed_before_ex_date_gets_nothing _ =
  let t = _crediting _aapl_quarterly in
  let held = _holding [ ("AAPL", 100.0) ] and flat = _holding [] in
  assert_that
    (_cash_changes t [ ("2024-01-02", held); ("2024-01-03", flat) ])
    (is_ok_and_holds (elements_are [ float_equal 0.0; float_equal 0.0 ]))

(* Ex-date Saturday 2024-01-06 with steps on Friday and Monday only: credited
   on Monday, once. *)
let test_non_trading_ex_date_credited_next_step _ =
  let t = _crediting [ ("AAPL", [ _div "2024-01-06" (Some 0.25) ]) ] in
  let p = _holding [ ("AAPL", 100.0) ] in
  assert_that
    (_cash_changes t
       [ ("2024-01-05", p); ("2024-01-08", p); ("2024-01-09", p) ])
    (is_ok_and_holds
       (elements_are [ float_equal 0.0; float_equal 25.0; float_equal 0.0 ]))

(* [unadjusted_amount = None] credits nothing even though [adjusted_amount] is
   set, and is counted; the special in the same file is credited normally. *)
let test_none_amount_skipped_not_adjusted _ =
  let t =
    _crediting
      [
        ( "AAPL",
          [ _div ~adjusted:0.3 "2024-01-03" None; _div "2024-01-04" (Some 2.0) ]
        );
      ]
  in
  let p = _holding [ ("AAPL", 100.0) ] in
  assert_that
    (_changes_and_totals t [ ("2024-01-03", p); ("2024-01-04", p) ])
    (pair
       (is_ok_and_holds (elements_are [ float_equal 0.0; float_equal 200.0 ]))
       (all_of
          [
            field
              (fun (x : Dividend_crediting.totals) -> x.skipped_no_amount)
              (equal_to 1);
            field
              (fun (x : Dividend_crediting.totals) -> x.long_income)
              (float_equal 200.0);
          ]))

(* A held symbol with no file credits nothing, is counted once and is loaded
   once across steps. *)
let test_missing_file_counted_once _ =
  let calls = String.Table.create () in
  let t = _crediting ~calls [] in
  let p = _holding [ ("NOFILE", 10.0) ] in
  assert_that
    (let changes, totals =
       _changes_and_totals t [ ("2024-01-02", p); ("2024-01-03", p) ]
     in
     (changes, totals.missing_files, Hashtbl.find calls "NOFILE"))
    (all_of
       [
         field
           (fun (c, _, _) -> c)
           (is_ok_and_holds (elements_are [ float_equal 0.0; float_equal 0.0 ]));
         field (fun (_, m, _) -> m) (equal_to 1);
         field (fun (_, _, n) -> n) (is_some_and (equal_to 1));
       ])

(* Ex-dates before [start_date] (warmup) are never credited. *)
let test_before_start_date_not_credited _ =
  let t = _crediting ~start_date:"2024-01-04" _aapl_quarterly in
  let p = _holding [ ("AAPL", 100.0) ] in
  assert_that
    (_cash_changes t [ ("2024-01-03", p); ("2024-01-04", p) ])
    (is_ok_and_holds (elements_are [ float_equal 0.0; float_equal 0.0 ]))

(* #3790: the two corrupt vendor rows from the EODHD store, verbatim
   ([data/A/R/AKR/dividends.csv], [data/H/Z/HNZ/dividends.csv]), against each
   symbol's raw close the day before the ex-date (18.36 / 38.18). *)
let _corrupt_rows =
  [
    ("AKR", [ _div ~adjusted:0.173 "2005-06-28" (Some 12700.23529) ]);
    ("HNZ", [ _div ~adjusted:0.3 "2006-03-22" (Some 30.0) ]);
  ]

let _corrupt_marks = [ ("AKR", 18.36); ("HNZ", 38.18) ]
let _corrupt_steps p = [ ("2005-06-28", p); ("2006-03-22", p) ]

let test_implausible_rows_skipped_and_counted _ =
  let t = _crediting ~start_date:"2005-01-01" _corrupt_rows in
  let p = _holding [ ("AKR", 545.0); ("HNZ", 100.0) ] in
  assert_that
    (_changes_and_totals ~marks:_corrupt_marks t (_corrupt_steps p))
    (pair
       (is_ok_and_holds (elements_are [ float_equal 0.0; float_equal 0.0 ]))
       (all_of
          [
            field
              (fun (x : Dividend_crediting.totals) -> x.skipped_implausible)
              (equal_to 2);
            field
              (fun (x : Dividend_crediting.totals) -> x.long_income)
              (float_equal 0.0);
          ]))

(* Real specials from the same store, credited in full: AD 2025-08-20 $23 on a
   $76.00 prior close, CHH 2012-08-24 $10.41 on $43.22. *)
let test_real_large_specials_credited _ =
  let t =
    _crediting ~start_date:"2012-01-01"
      [
        ("AD", [ _div ~adjusted:23.0 "2025-08-20" (Some 23.0) ]);
        ("CHH", [ _div ~adjusted:10.41 "2012-08-24" (Some 10.41) ]);
      ]
  in
  let p = _holding [ ("AD", 100.0); ("CHH", 100.0) ] in
  assert_that
    (_changes_and_totals
       ~marks:[ ("AD", 76.0); ("CHH", 43.22) ]
       t
       [ ("2012-08-24", p); ("2025-08-20", p) ])
    (pair
       (is_ok_and_holds
          (elements_are [ float_equal 1041.0; float_equal 2300.0 ]))
       (field
          (fun (x : Dividend_crediting.totals) -> x.skipped_implausible)
          (equal_to 0)))

(* No mark (AKR), or the cap off ([max_price_fraction = 0.0]), credits the row
   as the pre-#3790 basis did. *)
let test_no_mark_or_cap_off_credits _ =
  let p = _holding [ ("AKR", 1.0); ("HNZ", 1.0) ] in
  let no_mark = _crediting ~start_date:"2005-01-01" _corrupt_rows in
  let cap_off =
    _crediting ~start_date:"2005-01-01" ~max_price_fraction:0.0 _corrupt_rows
  in
  assert_that
    ( _cash_changes ~marks:[ ("HNZ", 38.18) ] no_mark (_corrupt_steps p),
      _cash_changes ~marks:_corrupt_marks cap_off (_corrupt_steps p) )
    (pair
       (is_ok_and_holds
          (elements_are [ float_equal 12700.23529; float_equal 0.0 ]))
       (is_ok_and_holds
          (elements_are [ float_equal 12700.23529; float_equal 30.0 ])))

let test_unreadable_file_fails_step _ =
  let t =
    Dividend_crediting.create
      ~load:(fun _ -> Status.error_invalid_argument "bad row")
      ~start_date:(_date "2024-01-01") ()
  in
  assert_that
    (Dividend_crediting.step (Some t) ~date:(_date "2024-01-02")
       (_holding [ ("AAPL", 1.0) ]))
    (is_error_with Status.Invalid_argument)

let test_none_is_identity _ =
  let p = _holding [ ("AAPL", 100.0) ] in
  assert_that
    (Dividend_crediting.step None ~date:(_date "2024-01-03") p)
    (is_ok_and_holds (equal_to ~cmp:Portfolio.equal p))

(* [of_data_dir] reads the file the corporate-actions writer produced. *)
let test_of_data_dir_reads_store _ =
  let dir = Filename_unix.temp_dir "dividend_crediting" "" in
  let data_dir = Fpath.v dir in
  _ok_exn
    (Corporate_actions.write_dividends ~data_dir "AAPL"
       [ _div ~adjusted:0.25 "2024-01-03" (Some 0.25) ]);
  let t =
    Dividend_crediting.of_data_dir ~data_dir ~start_date:(_date "2024-01-01") ()
  in
  let p = _holding [ ("AAPL", 100.0); ("MSFT", 10.0) ] in
  let changes = _cash_changes t [ ("2024-01-03", p) ] in
  ignore (Core_unix.system (sprintf "rm -rf %s" (Filename.quote dir)));
  assert_that
    (changes, Dividend_crediting.totals t)
    (pair
       (is_ok_and_holds (elements_are [ float_equal 25.0 ]))
       (field
          (fun (x : Dividend_crediting.totals) -> x.missing_files)
          (equal_to 1)))

(* A checkpoint written before #3790 has no [skipped_implausible] field: it
   reads as 0 and every other total is kept. *)
let test_totals_without_skipped_implausible_read_as_zero _ =
  assert_that
    (Dividend_crediting.totals_of_sexp
       (Sexp.of_string
          "((long_income 25) (short_paid 2) (skipped_no_amount 3) \
           (missing_files 1))"))
    (equal_to
       ({
          long_income = 25.0;
          short_paid = 2.0;
          skipped_no_amount = 3;
          skipped_implausible = 0;
          missing_files = 1;
        }
         : Dividend_crediting.totals))

let suite =
  "dividend_crediting"
  >::: [
         "totals without skipped_implausible read as zero"
         >:: test_totals_without_skipped_implausible_read_as_zero;
         "long credited on ex-date" >:: test_long_credited_on_ex_date;
         "short charged on ex-date" >:: test_short_charged_on_ex_date;
         "opened after ex-date gets nothing"
         >:: test_opened_after_ex_date_gets_nothing;
         "closed before ex-date gets nothing"
         >:: test_closed_before_ex_date_gets_nothing;
         "non-trading ex-date credited next step"
         >:: test_non_trading_ex_date_credited_next_step;
         "None amount skipped, not adjusted"
         >:: test_none_amount_skipped_not_adjusted;
         "missing file counted once" >:: test_missing_file_counted_once;
         "before start date not credited"
         >:: test_before_start_date_not_credited;
         "implausible vendor rows skipped and counted"
         >:: test_implausible_rows_skipped_and_counted;
         "real large specials credited" >:: test_real_large_specials_credited;
         "no mark or cap off credits" >:: test_no_mark_or_cap_off_credits;
         "unreadable file fails the step" >:: test_unreadable_file_fails_step;
         "None crediting is identity" >:: test_none_is_identity;
         "of_data_dir reads the store" >:: test_of_data_dir_reads_store;
       ]

let () = run_test_tt_main suite
