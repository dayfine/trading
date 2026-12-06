(** The bundle of recorder collectors threaded through one panel backtest run
    (extracted from [Panel_runner] to keep that coordinator under its length
    cap). *)

type t = {
  stop_log : Stop_log.t;
  trade_audit : Trade_audit.t;
  force_liquidation_log : Force_liquidation_log.t;
  stale_hold_log : Trading_simulation.Stale_hold.Log.t;
  audit_recorder : Weinstein_strategy.Audit_recorder.t;
      (** The strategy-side recorder draining into the collectors above, built
          by {!Trade_audit_recorder.of_collector}. *)
}

val create :
  ?candidate_log:Candidate_log.collector ->
  ?restored:Backtest_checkpoint.state ->
  screening_config:Screener.config ->
  unit ->
  t
(** [create ?candidate_log ?restored ~screening_config ()] builds the run's
    recorders: fresh collectors, or the ones in [restored] when resuming a
    checkpoint, plus a fresh stale-hold log. [screening_config] is the run's
    screener config, handed to the audit recorder so it can log each candidate's
    score parts (logging only). *)
