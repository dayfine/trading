(** Unit tests for [Profile_compute] and [Profile_deployment] on synthetic
    trades and equity curves (no market data). *)

open OUnit2
open Core
open Matchers
module T = Strategy_profile.Profile_types
module C = Strategy_profile.Profile_compute
module D = Strategy_profile.Profile_deployment

let _d = Date.of_string

let _trade ?(symbol = "AAA") ?(entry = "2024-01-02") ?(exit = "2024-01-10")
    ?(days = 8) ?(price = 10.0) ?(qty = 100.0) ?stop ~pnl ~pct () : T.trade =
  {
    symbol;
    entry_date = _d entry;
    exit_date = _d exit;
    days_held = days;
    entry_price = price;
    quantity = qty;
    pnl_dollars = pnl;
    pnl_percent = pct;
    entry_stop = stop;
  }

let test_r_multiple _ =
  (* Risk = 100 * |10 - 9| = 100; pnl 250 -> 2.5 R. *)
  assert_that
    (C.r_multiple (_trade ~stop:9.0 ~pnl:250.0 ~pct:25.0 ()))
    (is_some_and (float_equal 2.5));
  assert_that (C.r_multiple (_trade ~stop:10.0 ~pnl:1.0 ~pct:0.1 ())) is_none;
  assert_that (C.r_multiple (_trade ~pnl:1.0 ~pct:0.1 ())) is_none

let test_payoff _ =
  let trades =
    [
      _trade ~stop:9.0 ~days:100 ~pnl:300.0 ~pct:30.0 ();
      _trade ~stop:9.0 ~days:10 ~pnl:(-100.0) ~pct:(-10.0) ();
      _trade ~stop:9.0 ~days:20 ~pnl:(-50.0) ~pct:(-5.0) ();
      _trade ~days:40 ~pnl:(-10.0) ~pct:(-1.0) ();
    ]
  in
  assert_that (C.payoff trades)
    (all_of
       [
         field (fun (p : T.payoff) -> p.n_trades) (equal_to 4);
         field (fun (p : T.payoff) -> p.n_zero_risk) (equal_to 1);
         field
           (fun (p : T.payoff) -> p.win_rate_pct)
           (is_some_and (float_equal 25.0));
         field
           (fun (p : T.payoff) -> p.avg_win_pct)
           (is_some_and (float_equal 30.0));
         field
           (fun (p : T.payoff) -> p.avg_loss_pct)
           (is_some_and (float_equal (-16.0 /. 3.0)));
         field
           (fun (p : T.payoff) -> p.win_loss_ratio)
           (is_some_and (float_equal (30.0 /. (16.0 /. 3.0))));
         field
           (fun (p : T.payoff) -> p.worst_r)
           (is_some_and (float_equal (-1.0)));
         field
           (fun (p : T.payoff) -> p.r_skew)
           (is_some_and (gt (module Float_ord) 0.0));
         field
           (fun (p : T.payoff) -> p.mean_days_winners)
           (is_some_and (float_equal 100.0));
         field
           (fun (p : T.payoff) -> p.mean_days_losers)
           (is_some_and (float_equal (70.0 /. 3.0)));
       ])

let test_payoff_empty _ =
  assert_that (C.payoff [])
    (all_of
       [
         field (fun (p : T.payoff) -> p.n_trades) (equal_to 0);
         field (fun (p : T.payoff) -> p.win_rate_pct) is_none;
         field (fun (p : T.payoff) -> p.win_loss_ratio) is_none;
       ])

let test_tail _ =
  let trades =
    [
      _trade ~symbol:"BIG" ~pnl:600.0 ~pct:450.0 ();
      _trade ~symbol:"MID" ~pnl:300.0 ~pct:120.0 ();
      _trade ~symbol:"LOSS" ~pnl:(-100.0) ~pct:(-10.0) ();
    ]
  in
  let config =
    { C.default_config with remove_top_k = [ 1; 3 ]; n_top_trades = 2 }
  in
  assert_that
    (C.tail config ~end_value:1000.0 trades)
    (all_of
       [
         field (fun (t : T.tail) -> t.total_pnl) (float_equal 800.0);
         field
           (fun (t : T.tail) -> t.top1_share)
           (is_some_and (float_equal 0.75));
         (* Top 5 of 3 trades is every trade: share 1. *)
         field
           (fun (t : T.tail) -> t.top5_share)
           (is_some_and (float_equal 1.0));
         field
           (fun (t : T.tail) -> t.log_end_without_top)
           (elements_are
              [
                pair (equal_to 1) (is_some_and (float_equal (Float.log 0.4)));
                pair (equal_to 3) (is_some_and (float_equal (Float.log 0.2)));
              ]);
         field (fun (t : T.tail) -> t.n_ge_100pct) (equal_to 2);
         field (fun (t : T.tail) -> t.n_ge_400pct) (equal_to 1);
         field
           (fun (t : T.tail) -> List.map t.top_trades ~f:(fun x -> x.symbol))
           (equal_to [ "BIG"; "MID" ]);
       ])

let test_tail_removal_exceeds_end _ =
  let trades = [ _trade ~pnl:2000.0 ~pct:200.0 () ] in
  assert_that
    (C.tail C.default_config ~end_value:1000.0 trades)
    (field
       (fun (t : T.tail) ->
         List.Assoc.find t.log_end_without_top 1 ~equal:Int.equal)
       (is_some_and is_none))

(* Strategy doubles the index's weekly move, so beta and both captures are 2.
   The 2022 episode is clipped to the window. *)
let test_convexity _ =
  let fridays =
    List.init 12 ~f:(fun i -> Date.add_days (_d "2022-01-07") (7 * i))
  in
  let moves = [ 1.0; -2.0; 3.0; -1.0; 2.0; -3.0; 1.5; -0.5; 2.5; -1.5; 0.5 ] in
  let path scale =
    List.folding_map (0.0 :: moves) ~init:100.0 ~f:(fun v m ->
        let v = v *. (1.0 +. (scale *. m /. 100.0)) in
        (v, v))
  in
  let index = List.zip_exn fridays (path 1.0) in
  let equity = List.zip_exn fridays (path 2.0) in
  assert_that
    (C.convexity C.default_config ~equity ~index)
    (all_of
       [
         field (fun (c : T.convexity) -> c.n_weeks) (equal_to 11);
         field
           (fun (c : T.convexity) -> c.beta)
           (is_some_and (float_equal ~epsilon:1e-9 2.0));
         field
           (fun (c : T.convexity) -> c.up_capture)
           (is_some_and (float_equal ~epsilon:1e-9 2.0));
         field
           (fun (c : T.convexity) -> c.down_capture)
           (is_some_and (float_equal ~epsilon:1e-9 2.0));
         field
           (fun (c : T.convexity) -> c.gamma)
           (is_some_and (float_equal ~epsilon:1e-9 0.0));
         field
           (fun (c : T.convexity) -> c.episodes)
           (elements_are
              [
                all_of
                  [
                    field (fun (e : T.episode) -> e.name) (equal_to "2022 bear");
                    field (fun (e : T.episode) -> e.clipped) (equal_to true);
                    field
                      (fun (e : T.episode) -> e.start_date)
                      (equal_to (_d "2022-01-07"));
                    (* Clipped to 2022-01-07..2022-03-25, the whole path:
                       index prod(1 + m/100) - 1 = +2.3309616595 %, strategy
                       prod(1 + 2m/100) - 1 = +4.3084195323 %. *)
                    field
                      (fun (e : T.episode) -> e.index_return_pct)
                      (float_equal ~epsilon:1e-8 2.3309616595);
                    field
                      (fun (e : T.episode) -> e.strategy_return_pct)
                      (float_equal ~epsilon:1e-8 4.3084195323);
                  ];
              ]);
       ])

let test_invested_pct _ =
  let equity =
    [
      (_d "2024-01-01", 1000.0);
      (_d "2024-01-02", 1000.0);
      (_d "2024-01-03", 500.0);
    ]
  in
  (* Cost 100 * 2 = 200, open on 01-02 only (closed on 01-03). *)
  let trades =
    [
      _trade ~entry:"2024-01-02" ~exit:"2024-01-03" ~price:2.0 ~pnl:0.0 ~pct:0.0
        ();
    ]
  in
  assert_that
    (D.invested_pct ~equity trades)
    (elements_are
       [
         pair (equal_to (_d "2024-01-01")) (float_equal 0.0);
         pair (equal_to (_d "2024-01-02")) (float_equal 20.0);
         pair (equal_to (_d "2024-01-03")) (float_equal 0.0);
       ])

(* Three Fridays: the week into 01-12 is Bullish (state at 01-05), the week
   into 01-19 is Bearish (state at 01-12). *)
let test_deployment_by_state _ =
  let equity =
    [
      (_d "2024-01-05", 100.0); (_d "2024-01-12", 120.0); (_d "2024-01-19", 90.0);
    ]
  in
  let macro : T.macro_week list =
    [
      { date = _d "2024-01-05"; trend = Bullish };
      { date = _d "2024-01-12"; trend = Bearish };
    ]
  in
  let by trend (d : T.deployment) =
    List.find_exn d.by_state ~f:(fun s -> T.equal_trend s.trend trend)
  in
  assert_that
    (D.deployment ~equity ~macro [])
    (all_of
       [
         field (by Bullish)
           (field
              (fun (s : T.state_deployment) -> s.log_return)
              (float_equal (Float.log 1.2)));
         field (by Bearish)
           (field
              (fun (s : T.state_deployment) -> s.log_return)
              (float_equal (Float.log 0.75)));
         field (by Neutral)
           (field (fun (s : T.state_deployment) -> s.n_weeks) (equal_to 0));
         field
           (fun (d : T.deployment) -> d.mean_invested_pct)
           (is_some_and (float_equal 0.0));
       ])

(* Flat 1000 equity. Invested at cost per day: 01-03 = 70 % (pre-macro: costs
   500 + 200 open), 01-05 and 01-08 = 20 % (Bullish: 200 open), 01-12 and 01-15
   = 10 % (Bearish: 100 open). Overall mean (70 + 20 + 20 + 10 + 10) / 5 = 26;
   the pre-macro day would lift Bullish to 36.7 if it were counted there. *)
let test_deployment_invested_by_state _ =
  let equity =
    List.map
      [ "2024-01-03"; "2024-01-05"; "2024-01-08"; "2024-01-12"; "2024-01-15" ]
      ~f:(fun d -> (_d d, 1000.0))
  in
  let macro : T.macro_week list =
    [
      { date = _d "2024-01-05"; trend = Bullish };
      { date = _d "2024-01-12"; trend = Bearish };
    ]
  in
  let trades =
    [
      _trade ~entry:"2024-01-02" ~exit:"2024-01-04" ~price:5.0 ~pnl:0.0 ~pct:0.0
        ();
      _trade ~entry:"2024-01-03" ~exit:"2024-01-12" ~price:2.0 ~pnl:0.0 ~pct:0.0
        ();
      _trade ~entry:"2024-01-12" ~exit:"2024-01-16" ~price:1.0 ~pnl:0.0 ~pct:0.0
        ();
    ]
  in
  let invested trend (d : T.deployment) =
    (List.find_exn d.by_state ~f:(fun s -> T.equal_trend s.trend trend))
      .mean_invested_pct
  in
  assert_that
    (D.deployment ~equity ~macro trades)
    (all_of
       [
         field (invested Bullish) (is_some_and (float_equal 20.0));
         field (invested Bearish) (is_some_and (float_equal 10.0));
         field (invested Neutral) is_none;
         field
           (fun (d : T.deployment) -> d.mean_invested_pct)
           (is_some_and (float_equal 26.0));
       ])

let test_tail_shares_none_when_total_not_positive _ =
  let trades =
    [ _trade ~pnl:100.0 ~pct:10.0 (); _trade ~pnl:(-300.0) ~pct:(-30.0) () ]
  in
  assert_that
    (C.tail C.default_config ~end_value:1000.0 trades)
    (all_of
       [
         field (fun (t : T.tail) -> t.top1_share) is_none;
         field (fun (t : T.tail) -> t.top5_share) is_none;
       ])

let test_cell_profile_empty_equity_raises _ =
  assert_raises (Failure "cell a/k0: empty equity curve") (fun () ->
      C.cell_profile C.default_config ~index:[]
        {
          arm = "a";
          seed = "k0";
          equity = [];
          trades = [];
          macro = [];
          pain =
            Strategy_profile.Profile_loader.parse_summary_sexp (Sexp.List []);
        })

let _cell_profile ~arm ~seed ~growth : T.cell_profile =
  let base =
    C.cell_profile C.default_config ~index:[]
      {
        arm;
        seed;
        equity =
          [
            (_d "2024-01-02", 100.0);
            (_d "2024-01-03", 100.0 *. Float.exp growth);
          ];
        trades = [];
        macro = [];
        pain = Strategy_profile.Profile_loader.parse_summary_sexp (Sexp.List []);
      }
  in
  base

let test_fragility _ =
  let cells =
    [
      _cell_profile ~arm:"base" ~seed:"k0" ~growth:1.0;
      _cell_profile ~arm:"base" ~seed:"k1" ~growth:2.0;
      _cell_profile ~arm:"alt" ~seed:"k0" ~growth:0.5;
      _cell_profile ~arm:"alt" ~seed:"k1" ~growth:2.5;
    ]
  in
  assert_that
    (C.fragility ~reference:(Some "base") cells)
    (elements_are
       [
         all_of
           [
             field (fun (f : T.fragility) -> f.arm) (equal_to "base");
             field (fun (f : T.fragility) -> f.reference) is_none;
             field
               (fun (f : T.fragility) -> f.sd_log_growth)
               (is_some_and (float_equal ~epsilon:1e-9 (Float.sqrt 0.5)));
           ];
         all_of
           [
             field (fun (f : T.fragility) -> f.arm) (equal_to "alt");
             field (fun (f : T.fragility) -> f.n_pairs) (equal_to 2);
             (* Diffs -0.5 and +0.5. *)
             field
               (fun (f : T.fragility) -> f.mean_log_diff)
               (is_some_and (float_equal ~epsilon:1e-9 0.0));
             field
               (fun (f : T.fragility) -> f.sd_log_diff)
               (is_some_and (float_equal ~epsilon:1e-9 (Float.sqrt 0.5)));
           ];
       ])

let suite =
  "profile_compute"
  >::: [
         "r multiple" >:: test_r_multiple;
         "payoff" >:: test_payoff;
         "payoff empty" >:: test_payoff_empty;
         "tail" >:: test_tail;
         "tail removal exceeds end" >:: test_tail_removal_exceeds_end;
         "convexity" >:: test_convexity;
         "invested pct" >:: test_invested_pct;
         "deployment by state" >:: test_deployment_by_state;
         "deployment invested by state" >:: test_deployment_invested_by_state;
         "tail shares none when total not positive"
         >:: test_tail_shares_none_when_total_not_positive;
         "cell profile empty equity raises"
         >:: test_cell_profile_empty_equity_raises;
         "fragility" >:: test_fragility;
       ]

let () = run_test_tt_main suite
