(** The prior-week stage of one ticker, rebuilt from its weekly bars, split out
    of {!Weekly_snapshot_generator}. *)

val of_weekly_bars :
  stage_config:Stage.config ->
  Types.Daily_price.t list ->
  Weinstein_types.stage option
(** [of_weekly_bars ~stage_config bars] reconstructs the chained prior-week
    stage the way the backtest does: it rolls the stage classifier over the
    weekly prefix (oldest first), threading each week's stage into the next, and
    returns the stage after the second-to-last week. [None] for one bar or
    fewer.

    The generator is a one-shot with no cross-week state. Passing no prior stage
    resets the classifier's [weeks_advancing] to about 1 for every Stage-2
    stock, which labels extended advancers "Early Stage2" and admits names the
    four-week gate should reject. See
    [dev/notes/live-generator-prior-stage-bug-2026-07-01.md]. *)
