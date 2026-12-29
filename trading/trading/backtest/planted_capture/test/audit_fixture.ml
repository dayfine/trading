(** A minimal audit row for the counter tests: only the symbol, side and
    lifecycle matter. *)

open Core
module TA = Backtest.Trade_audit

let audit_record ?(side = Trading_base.Types.Long) symbol ticket_lifecycle :
    TA.audit_record =
  let entry : TA.entry_decision =
    {
      symbol;
      entry_date = Date.of_string "2015-01-02";
      position_id = symbol ^ "-1";
      macro_trend = Bullish;
      macro_confidence = 0.7;
      macro_indicators = [];
      stage = Stage2 { weeks_advancing = 4; late = false };
      ma_direction = Rising;
      ma_slope_pct = 0.01;
      rs_trend = None;
      rs_value = None;
      volume_quality = None;
      volume_ratio = None;
      resistance_quality = None;
      support_quality = None;
      sector_name = "";
      sector_rating = Neutral;
      cascade_score = 0;
      cascade_grade = C;
      cascade_score_components = [];
      cascade_rationale = [];
      side;
      suggested_entry = 100.0;
      close_at_decision = None;
      adjusted_close_at_decision = None;
      ma_value = None;
      local_range_top = None;
      screener_proxy_stop = 0.0;
      installed_stop = 0.0;
      stop_floor_kind = Buffer_fallback;
      split_safe_basis = Flag_off;
      risk_pct = 0.0;
      initial_position_value = 0.0;
      initial_risk_dollars = 0.0;
      ticket_lifecycle;
      alternatives_considered = [];
    }
  in
  {
    entry;
    exit_ = None;
    external_exit = None;
    execution = None;
    stop_decisions = [];
  }
