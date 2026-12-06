(** Recorder bundle for one panel run. See [panel_recorders.mli]. *)

type t = {
  stop_log : Stop_log.t;
  trade_audit : Trade_audit.t;
  force_liquidation_log : Force_liquidation_log.t;
  stale_hold_log : Trading_simulation.Stale_hold.Log.t;
  audit_recorder : Weinstein_strategy.Audit_recorder.t;
}

let _collectors (restored : Backtest_checkpoint.state option) =
  match restored with
  | None ->
      ( Stop_log.create (),
        Trade_audit.create (),
        Force_liquidation_log.create () )
  | Some s ->
      ( Stop_log.restore s.stop_log,
        Trade_audit.restore s.trade_audit,
        Force_liquidation_log.restore s.force_liquidation_log )

let create ?candidate_log ?restored ~screening_config () =
  let stop_log, trade_audit, force_liquidation_log = _collectors restored in
  {
    stop_log;
    trade_audit;
    force_liquidation_log;
    stale_hold_log = Trading_simulation.Stale_hold.Log.create ();
    audit_recorder =
      Trade_audit_recorder.of_collector ?candidate_log ~stop_log
        ~screening_config ~trade_audit ~force_liquidation_log ();
  }
